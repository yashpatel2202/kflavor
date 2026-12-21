import 'dart:convert';
import 'dart:io';

import 'package:kflavor/src/logging/logger.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/utils/string_utils.dart';
import 'package:kflavor/src/utils/terminal_utils.dart';

/// Flutter web folder of the project.
const webDir = 'web';

/// Folder holding each flavor's web files, one sub-folder per flavor. Kept
/// outside `web/` so one flavor's files are never shipped with another.
const flavorWebDir = 'kflavor/web';

/// Flavor-neutral copy of the web files every flavor is generated from.
/// Captured from `web/` on the first run; edit it to change `index.html` or
/// `manifest.json` for all flavors.
const baseWebDir = '$flavorWebDir/base';

/// Files and folders in `web/` that differ per flavor.
const webFlavorFiles = ['index.html', 'manifest.json', 'favicon.png'];
const webFlavorFolders = ['icons', 'splash'];

const _iconFile = 'kflavor_web_icons.yaml';
const _splashFile = 'kflavor_web_splash.yaml';

/// True when the project has the Flutter web platform.
bool get hasWebPlatform => File('$webDir/index.html').existsSync();

/// Generate web files (favicon, PWA icons, splash, page title and manifest)
/// for every flavor.
///
/// With one flavor, `web/` is updated in place. With several flavors, each
/// flavor is generated from [baseWebDir], saved to `kflavor/web/<flavor>/`,
/// and the first flavor is applied to `web/`; switch with
/// `kflavor web --flavor <flavor>`.
/// No-op when the project has no web platform.
Future<void> generateWeb(KConfig config) async {
  if (!hasWebPlatform) {
    log.fine('web platform not found, skipping web setup');
    return;
  }

  switch (config) {
    case DefaultConfig():
      await _generateFlavorWeb(config.config.config);
    case FlavoredConfig():
      if (config.flavors.any((e) => e.flavor == 'base')) {
        throw StateError('"base" is reserved for $baseWebDir; rename it.');
      }
      if (!Directory(baseWebDir).existsSync()) {
        copyWebFlavorFiles(from: webDir, to: baseWebDir);
        log.info(
          'Saved $webDir/ to $baseWebDir/. Edit shared web files there from '
          'now on; changes made in $webDir/ are overwritten.',
        );
      } else {
        log.info(
          'Generating web files from $baseWebDir/, not $webDir/. Edit shared '
          'web files there.',
        );
        _warnEditedWebFiles();
      }
      for (final flavor in config.flavors) {
        copyWebFlavorFiles(from: baseWebDir, to: webDir, replace: false);
        await _generateFlavorWeb(flavor.config);
        copyWebFlavorFiles(from: webDir, to: '$flavorWebDir/${flavor.flavor}');
      }
      applyWebFlavor(config, config.flavors.first.flavor);
  }

  log.fine('web project updated successfully');
}

/// Copy the saved web files of [flavor] into `web/`.
///
/// Throws a [StateError] when the flavor is unknown or its files were not
/// generated yet.
void applyWebFlavor(KConfig config, String flavor) {
  switch (config) {
    case DefaultConfig():
      log.info('No flavors configured; web/ is already up to date.');
      return;
    case FlavoredConfig():
      final names = config.flavors.map((e) => e.flavor).toList();
      if (!names.contains(flavor)) {
        throw StateError(
          'Unknown flavor "$flavor". Available flavors: ${names.join(', ')}',
        );
      }
  }

  final source = Directory('$flavorWebDir/$flavor');
  if (!source.existsSync()) {
    throw StateError(
      'Web files for "$flavor" not found in ${source.path}. '
      'Run `dart run kflavor` first.',
    );
  }

  _warnEditedWebFiles();
  copyWebFlavorFiles(from: source.path, to: webDir, replace: false);
  log.fine('web switched to "$flavor" flavor');
}

/// Warn about files in `web/` that are about to be overwritten.
void _warnEditedWebFiles() {
  final edited = editedWebFiles();
  if (edited.isEmpty) return;

  log.warning(
    'Overwriting changes made in $webDir/: ${edited.join(', ')}. '
    'To keep such changes, make them in $baseWebDir/ and run '
    '`dart run kflavor generate`.',
  );
}

/// Files in `web/` that match no saved copy in `kflavor/web/`, meaning they
/// were edited after kflavor wrote them.
List<String> editedWebFiles() {
  final root = Directory(flavorWebDir);
  if (!root.existsSync()) return [];
  final saved = root.listSync().whereType<Directory>().toList();

  return webFlavorFiles.where((name) {
    final file = File('$webDir/$name');
    if (!file.existsSync()) return false;

    final content = base64.encode(file.readAsBytesSync());
    return !saved.any((dir) {
      final copy = File('${dir.path}/$name');
      return copy.existsSync() &&
          base64.encode(copy.readAsBytesSync()) == content;
    });
  }).toList();
}

/// Copy the per-flavor web files from [from] to [to].
///
/// When [replace] is true the [to] folder is emptied first. Per-flavor
/// folders (`icons/`, `splash/`) are always replaced so stale files from
/// another flavor do not remain.
void copyWebFlavorFiles({
  required String from,
  required String to,
  bool replace = true,
}) {
  final target = Directory(to);
  if (replace && target.existsSync()) target.deleteSync(recursive: true);
  target.createSync(recursive: true);

  for (final name in webFlavorFiles) {
    final file = File('$from/$name');
    if (file.existsSync()) file.copySync('$to/$name');
  }

  for (final name in webFlavorFolders) {
    final destination = Directory('$to/$name');
    if (destination.existsSync()) destination.deleteSync(recursive: true);

    final folder = Directory('$from/$name');
    if (folder.existsSync()) _copyFolder(folder, destination);
  }
}

void _copyFolder(Directory source, Directory destination) {
  destination.createSync(recursive: true);
  for (final entity in source.listSync()) {
    final name = entity.uri.pathSegments.lastWhere((e) => e.isNotEmpty);
    if (entity is Directory) {
      _copyFolder(entity, Directory('${destination.path}/$name'));
    } else if (entity is File) {
      entity.copySync('${destination.path}/$name');
    }
  }
}

Future<void> _generateFlavorWeb(PlatformConfig config) async {
  final web = config.web;
  if (web == null) return;

  await _generateWebIcon(web);
  await _generateWebSplash(config.splash);

  final index = File('$webDir/index.html');
  index.writeAsStringSync(updateWebIndex(index.readAsStringSync(), web));

  final manifest = File('$webDir/manifest.json');
  if (manifest.existsSync()) {
    manifest.writeAsStringSync(
      updateWebManifest(manifest.readAsStringSync(), web),
    );
  }
}

Future<void> _generateWebIcon(WebConfig web) async {
  final content = webIconConfig(web);
  if (content.isEmpty) return;

  final file = File(_iconFile)..writeAsStringSync(content);
  await runInTerminal('dart run flutter_launcher_icons -f $_iconFile');
  file.deleteSync();
}

Future<void> _generateWebSplash(SplashConfig? splash) async {
  final content = webSplashConfig(splash);
  if (content.isEmpty) return;

  final file = File(_splashFile)..writeAsStringSync(content);
  await runInTerminal(
    'dart run flutter_native_splash:create --path=$_splashFile',
  );
  file.deleteSync();
}

/// `flutter_launcher_icons` config that only generates web icons.
String webIconConfig(WebConfig web) {
  final icon = web.icon;
  if (icon == null || !icon.path.hasValue) return '';

  final background = web.backgroundColor.hasValue
      ? web.backgroundColor
      : icon.background;

  return '''flutter_launcher_icons:
  android: false
  ios: false
  web:
    generate: true
    image_path: "${icon.path}"
${background.hasValue ? '    background_color: "$background"' : ''}
${web.themeColor.hasValue ? '    theme_color: "${web.themeColor}"' : ''}'''
      .newLineSterilize;
}

/// `flutter_native_splash` config that only generates the web splash.
String webSplashConfig(SplashConfig? splash) {
  if (splash == null) return '';

  return '''flutter_native_splash:
  color: "${splash.background}"
${splash.iconPath.hasValue ? '  image: "${splash.iconPath}"' : ''}
  android: false
  ios: false
  web: true
'''
      .newLineSterilize;
}

/// Set the page title, description and iOS home-screen title in `index.html`.
String updateWebIndex(String html, WebConfig web) {
  final name = _escapeHtml(web.name);
  var result = html.replaceFirst(
    RegExp(r'<title>[\s\S]*?</title>'),
    '<title>$name</title>',
  );

  result = _setMetaContent(result, 'apple-mobile-web-app-title', name);
  if (web.description.hasValue) {
    result = _setMetaContent(
      result,
      'description',
      _escapeHtml(web.description),
    );
  }

  return result;
}

/// Set name, short name, description and colours in `manifest.json`.
String updateWebManifest(String source, WebConfig web) {
  final decoded = json.decode(source);
  final manifest = decoded is Map<String, dynamic>
      ? decoded
      : <String, dynamic>{};

  manifest['name'] = web.name;
  manifest['short_name'] = web.effectiveShortName;
  if (web.description.hasValue) manifest['description'] = web.description;
  if (web.themeColor.hasValue) manifest['theme_color'] = web.themeColor;
  if (web.backgroundColor.hasValue) {
    manifest['background_color'] = web.backgroundColor;
  }

  return '${const JsonEncoder.withIndent('    ').convert(manifest)}\n';
}

String _setMetaContent(String html, String name, String content) {
  final pattern = RegExp(
    '(<meta\\s+name="${RegExp.escape(name)}"\\s+content=")[^"]*(")',
  );

  return html.replaceFirstMapped(
    pattern,
    (match) => '${match[1]}$content${match[2]}',
  );
}

String _escapeHtml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
