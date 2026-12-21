import 'dart:convert';
import 'dart:io';

import 'package:kflavor/src/logging/logger.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/flavor_generator.dart';
import 'package:kflavor/src/processors/web/web_processor.dart';
import 'package:kflavor/src/utils/string_utils.dart';

/// Label prefix of the `.vscode/tasks.json` tasks that switch web flavors.
const webTaskPrefix = 'kflavor: web ';

/// Generate or update VSCode `.vscode/launch.json` with run/debug
/// configurations per flavor.
///
/// Existing non-Dart configurations are preserved. If flavors are present,
/// separate Run/Debug entries are created for each flavor; otherwise a
/// default main.dart configuration is written.
///
/// When [web] is true (default: the project has `web/index.html`) and flavors
/// are present, Chrome Run/Debug entries are added per flavor. Each one runs
/// a `kflavor: web <flavor>` task from `.vscode/tasks.json` first to copy
/// that flavor's web files into `web/`. [filePath] is the custom config file
/// (`--file`), passed on to those tasks.
void generateVSCodeRunConfig(KConfig config, {bool? web, String? filePath}) {
  final includeWeb = web ?? hasWebPlatform;
  final dir = Directory('.vscode');
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }
  final file = File('.vscode/launch.json');
  Map<String, dynamic> launchConfig = {
    'version': '0.2.0',
    'configurations': [],
  };

  if (file.existsSync()) {
    try {
      final content = file.readAsStringSync();
      final jsonContent = json.decode(content);
      if (jsonContent is Map<String, dynamic> &&
          jsonContent['configurations'] is List) {
        launchConfig = jsonContent;
      }
    } catch (_) {}
  }

  launchConfig['configurations'] = (launchConfig['configurations'] as List)
      .where((c) => c['type'] != 'dart')
      .toList();

  List<String> flavors = [];
  switch (config) {
    case DefaultConfig():
      break;
    case FlavoredConfig():
      flavors.addAll(config.flavors.map((e) => e.flavor));
  }

  if (flavors.isEmpty) {
    launchConfig['configurations'].addAll([
      {
        'name': 'Run main.dart',
        'request': 'launch',
        'type': 'dart',
        'program': 'lib/main.dart',
        'args': [],
      },
      {
        'name': 'Debug main.dart',
        'request': 'launch',
        'type': 'dart',
        'program': 'lib/main.dart',
        'args': [],
        'noDebug': false,
      },
    ]);
  } else {
    for (final flavor in flavors) {
      launchConfig['configurations'].addAll([
        {
          'name': 'Run $flavor',
          'request': 'launch',
          'type': 'dart',
          'program': 'lib/main.dart',
          'args': ['--flavor', flavor],
        },
        {
          'name': 'Debug $flavor',
          'request': 'launch',
          'type': 'dart',
          'program': 'lib/main.dart',
          'args': ['--flavor', flavor],
          'noDebug': false,
        },
      ]);
    }

    if (includeWeb) {
      for (final flavor in flavors) {
        launchConfig['configurations'].addAll([
          _webLaunch('Run $flavor (web)', flavor),
          {..._webLaunch('Debug $flavor (web)', flavor), 'noDebug': false},
        ]);
      }
      _writeWebTasks(flavors, filePath);
    }
  }

  const encoder = JsonEncoder.withIndent('  ');
  file.writeAsStringSync(encoder.convert(launchConfig));
  log.fine('VSCode run/debug configuration generated successfully');
}

Map<String, dynamic> _webLaunch(String name, String flavor) => {
  'name': name,
  'request': 'launch',
  'type': 'dart',
  'program': 'lib/main.dart',
  'deviceId': 'chrome',
  'args': ['--dart-define=$flavorDefine=$flavor'],
  'preLaunchTask': '$webTaskPrefix$flavor',
};

/// Write one `kflavor: web <flavor>` task per flavor into
/// `.vscode/tasks.json`, keeping every other task.
void _writeWebTasks(List<String> flavors, String? filePath) {
  final file = File('.vscode/tasks.json');
  Map<String, dynamic> tasksConfig = {'version': '2.0.0', 'tasks': []};

  if (file.existsSync()) {
    try {
      final jsonContent = json.decode(file.readAsStringSync());
      if (jsonContent is Map<String, dynamic> && jsonContent['tasks'] is List) {
        tasksConfig = jsonContent;
      }
    } catch (_) {}
  }

  final tasks = (tasksConfig['tasks'] as List).where((task) {
    final label = task is Map ? task['label'] : null;
    return label is! String || !label.startsWith(webTaskPrefix);
  }).toList();

  for (final flavor in flavors) {
    tasks.add({
      'label': '$webTaskPrefix$flavor',
      'type': 'shell',
      'command': 'dart',
      'args': [
        ...['run', 'kflavor', 'web', '--flavor', flavor],
        if (filePath.hasValue) ...[
          '--file',
          // Quoted by VS Code for the user's shell, so spaces are safe.
          {'value': filePath, 'quoting': 'strong'},
        ],
      ],
      'problemMatcher': [],
    });
  }

  tasksConfig['tasks'] = tasks;
  const encoder = JsonEncoder.withIndent('  ');
  file.writeAsStringSync(encoder.convert(tasksConfig));
}
