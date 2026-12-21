import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/config/loader.dart';
import 'package:kflavor/src/logging/logger.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/flavor_generator.dart';
import 'package:kflavor/src/processors/ide/android_studio/android_studio_config.dart';
import 'package:kflavor/src/processors/ide/vscode/visual_studio_config.dart';
import 'package:kflavor/src/processors/web/web_processor.dart';
import 'package:logging/logging.dart';

const _index = '''<!DOCTYPE html>
<html>
<head>
  <meta name="description" content="A new Flutter project.">
  <meta name="apple-mobile-web-app-title" content="example">
  <title>example</title>
</head>
<body></body>
</html>
''';

Config _config(String name) => Config(
  name: name,
  bundleId: 'com.example',
  scheme: '',
  appLink: '',
  developmentTeam: '',
  icon: null,
);

FlavorConfig _flavor(String flavor, String name) => FlavorConfig(
  flavor: flavor,
  config: PlatformConfig(
    android: _config(name),
    ios: _config(name),
    web: WebConfig(name: name),
  ),
);

FlavoredConfig get _flavored => FlavoredConfig(
  flavors: [_flavor('dev', 'App Dev'), _flavor('prod', 'App')],
  buildRunner: false,
);

void main() {
  group('parser web config', () {
    test('defaults web name to the flavor name and icon to android', () {
      final cfg = kConfigFromJson({
        'icon': {'android': 'assets/android.png'},
        'flavors': {
          'dev': {'name': 'Dev App', 'id': 'com.example.dev'},
        },
      });

      final web = (cfg as DefaultConfig).config.config.web!;
      expect(web.name, 'Dev App');
      expect(web.effectiveShortName, 'Dev App');
      expect(web.icon?.path, 'assets/android.png');
    });

    test('flavor web values override global ones', () {
      final cfg = kConfigFromJson({
        'web': {'description': 'Global description', 'theme_color': '#000000'},
        'icon': {'web': 'assets/web.png'},
        'flavors': {
          'dev': {
            'name': 'Dev',
            'id': 'com.example.dev',
            'web': {
              'name': 'Dev Web',
              'short_name': 'Dev',
              'theme_color': '#ff0000',
            },
          },
          'prod': {'name': 'Prod', 'id': 'com.example.prod'},
        },
      });

      final flavors = (cfg as FlavoredConfig).flavors;
      final dev = flavors.firstWhere((e) => e.flavor == 'dev').config.web!;
      final prod = flavors.firstWhere((e) => e.flavor == 'prod').config.web!;

      expect(dev.name, 'Dev Web');
      expect(dev.shortName, 'Dev');
      expect(dev.themeColor, '#ff0000');
      expect(dev.description, 'Global description');
      expect(dev.icon?.path, 'assets/web.png');
      expect(prod.name, 'Prod');
      expect(prod.themeColor, '#000000');
    });
  });

  group('web file content', () {
    test('updateWebIndex sets title, description and apple title', () {
      final html = updateWebIndex(
        _index,
        const WebConfig(name: 'My <App>', description: 'Hello "web"'),
      );

      expect(html, contains('<title>My &lt;App&gt;</title>'));
      expect(
        html,
        contains('name="apple-mobile-web-app-title" content="My &lt;App&gt;"'),
      );
      expect(
        html,
        contains('name="description" content="Hello &quot;web&quot;"'),
      );
    });

    test('updateWebManifest keeps other keys and sets values', () {
      final source = json.encode({
        'name': 'example',
        'short_name': 'example',
        'display': 'standalone',
        'icons': [],
      });

      final manifest =
          json.decode(
                updateWebManifest(
                  source,
                  const WebConfig(
                    name: 'App Dev',
                    shortName: 'Dev',
                    themeColor: '#123456',
                  ),
                ),
              )
              as Map<String, dynamic>;

      expect(manifest['name'], 'App Dev');
      expect(manifest['short_name'], 'Dev');
      expect(manifest['theme_color'], '#123456');
      expect(manifest['display'], 'standalone');
      expect(manifest['icons'], isEmpty);
    });

    test('webIconConfig only enables web', () {
      final yaml = webIconConfig(
        const WebConfig(
          name: 'App',
          themeColor: '#111111',
          icon: IconConfig(path: 'assets/icon.png', background: '#ffffff'),
        ),
      );

      expect(yaml, contains('android: false'));
      expect(yaml, contains('ios: false'));
      expect(yaml, contains('image_path: "assets/icon.png"'));
      expect(yaml, contains('background_color: "#ffffff"'));
      expect(yaml, contains('theme_color: "#111111"'));
      expect(webIconConfig(const WebConfig(name: 'App')), isEmpty);
    });

    test('webSplashConfig only enables web', () {
      final yaml = webSplashConfig(
        const SplashConfig(
          iconPath: 'assets/splash.png',
          iconBackground: '#000000',
          background: '#ffffff',
        ),
      );

      expect(yaml, contains('android: false'));
      expect(yaml, contains('ios: false'));
      expect(yaml, contains('web: true'));
      expect(yaml, contains('image: "assets/splash.png"'));
      expect(webSplashConfig(null), isEmpty);
    });
  });

  group('web flavor files', () {
    late Directory tmpDir;
    late Directory origCwd;

    setUp(() {
      origCwd = Directory.current;
      tmpDir = Directory.systemTemp.createTempSync('kflavor_web_test_');
      Directory.current = tmpDir;
    });

    tearDown(() {
      Directory.current = origCwd;
      if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
    });

    void writeFlavor(String flavor, String title, List<String> icons) {
      final dir = '$flavorWebDir/$flavor';
      Directory('$dir/icons').createSync(recursive: true);
      File('$dir/index.html').writeAsStringSync(title);
      for (final icon in icons) {
        File('$dir/icons/$icon').writeAsStringSync(flavor);
      }
    }

    test('applyWebFlavor copies files and replaces flavor folders', () {
      Directory('$webDir/icons').createSync(recursive: true);
      File('$webDir/index.html').writeAsStringSync(_index);
      File('$webDir/flutter_bootstrap.js').writeAsStringSync('keep');
      File('$webDir/icons/stale.png').writeAsStringSync('old');
      writeFlavor('dev', 'dev page', ['Icon-192.png']);
      writeFlavor('prod', 'prod page', ['Icon-512.png']);

      applyWebFlavor(_flavored, 'dev');

      expect(File('$webDir/index.html').readAsStringSync(), 'dev page');
      expect(File('$webDir/icons/Icon-192.png').existsSync(), isTrue);
      expect(File('$webDir/icons/stale.png').existsSync(), isFalse);
      expect(File('$webDir/flutter_bootstrap.js').existsSync(), isTrue);

      applyWebFlavor(_flavored, 'prod');

      expect(File('$webDir/index.html').readAsStringSync(), 'prod page');
      expect(File('$webDir/icons/Icon-512.png').existsSync(), isTrue);
      expect(File('$webDir/icons/Icon-192.png').existsSync(), isFalse);
    });

    test('applyWebFlavor rejects unknown or missing flavors', () {
      Directory(webDir).createSync();
      expect(
        () => applyWebFlavor(_flavored, 'staging'),
        throwsA(isA<StateError>()),
      );
      expect(
        () => applyWebFlavor(_flavored, 'dev'),
        throwsA(isA<StateError>()),
      );
    });

    test('generateWeb is a no-op without a web platform', () async {
      await generateWeb(_flavored);
      expect(Directory(flavorWebDir).existsSync(), isFalse);
    });

    test('generateWeb saves and applies per-flavor files', () async {
      Directory(webDir).createSync();
      File('$webDir/index.html').writeAsStringSync(_index);
      File('$webDir/manifest.json').writeAsStringSync('{"name": "example"}');

      await generateWeb(_flavored);

      expect(
        File('$flavorWebDir/dev/index.html').readAsStringSync(),
        contains('<title>App Dev</title>'),
      );
      expect(
        File('$flavorWebDir/prod/manifest.json').readAsStringSync(),
        contains('"name": "App"'),
      );
      expect(
        File('$webDir/index.html').readAsStringSync(),
        contains('<title>App Dev</title>'),
      );
      expect(
        File('$baseWebDir/index.html').readAsStringSync(),
        contains('<title>example</title>'),
      );
    });

    test('generateWeb does not leak values between flavors', () async {
      Directory(webDir).createSync();
      File('$webDir/index.html').writeAsStringSync(_index);
      File('$webDir/manifest.json').writeAsStringSync('{"name": "example"}');

      final config = FlavoredConfig(
        flavors: [
          FlavorConfig(
            flavor: 'dev',
            config: PlatformConfig(
              android: _config('Dev'),
              ios: _config('Dev'),
              web: const WebConfig(
                name: 'Dev',
                description: 'Dev build',
                themeColor: '#ff0000',
              ),
            ),
          ),
          _flavor('prod', 'Prod'),
        ],
        buildRunner: false,
      );

      await generateWeb(config);
      await generateWeb(config);

      final prodManifest = File(
        '$flavorWebDir/prod/manifest.json',
      ).readAsStringSync();
      final prodIndex = File(
        '$flavorWebDir/prod/index.html',
      ).readAsStringSync();

      expect(prodManifest, isNot(contains('#ff0000')));
      expect(prodIndex, isNot(contains('Dev build')));
      expect(prodIndex, contains('A new Flutter project.'));
    });

    test('warns only when edits in web/ are overwritten', () async {
      Directory(webDir).createSync();
      File('$webDir/index.html').writeAsStringSync(_index);

      final warnings = <String>[];
      final infos = <String>[];
      final subscription = log.onRecord.listen((record) {
        if (record.level == Level.WARNING) warnings.add(record.message);
        if (record.level == Level.INFO) infos.add(record.message);
      });
      addTearDown(subscription.cancel);

      await generateWeb(_flavored);
      expect(infos.single, contains('Saved web/ to $baseWebDir/'));
      await generateWeb(_flavored);
      expect(infos.last, contains('from $baseWebDir/, not web/'));
      applyWebFlavor(_flavored, 'prod');
      expect(warnings, isEmpty);

      File('$webDir/index.html').writeAsStringSync('edited');
      applyWebFlavor(_flavored, 'dev');
      expect(warnings.single, contains('index.html'));

      File('$webDir/index.html').writeAsStringSync('edited');
      await generateWeb(_flavored);
      expect(warnings, hasLength(2));
    });

    test('vscode adds chrome configs and flavor tasks', () {
      Directory('.vscode').createSync();
      File('.vscode/tasks.json').writeAsStringSync(
        json.encode({
          'version': '2.0.0',
          'tasks': [
            {'label': 'build', 'type': 'shell', 'command': 'make'},
            {'label': '${webTaskPrefix}old', 'type': 'shell', 'command': 'x'},
          ],
        }),
      );

      generateVSCodeRunConfig(_flavored, web: true);

      final launch =
          json.decode(File('.vscode/launch.json').readAsStringSync())
              as Map<String, dynamic>;
      final configs = (launch['configurations'] as List)
          .cast<Map<String, dynamic>>();
      final webDev = configs.firstWhere((c) => c['name'] == 'Run dev (web)');

      expect(webDev['deviceId'], 'chrome');
      expect(webDev['args'], ['--dart-define=$flavorDefine=dev']);
      expect(webDev['preLaunchTask'], '${webTaskPrefix}dev');
      expect(configs.any((c) => c['name'] == 'Debug prod (web)'), isTrue);

      final tasks =
          (json.decode(File('.vscode/tasks.json').readAsStringSync())
                  as Map<String, dynamic>)['tasks']
              as List;
      final labels = tasks.map((t) => t['label']).toList();

      expect(labels, contains('build'));
      expect(labels, isNot(contains('${webTaskPrefix}old')));
      expect(tasks.last['args'], ['run', 'kflavor', 'web', '--flavor', 'prod']);
      expect(
        labels,
        containsAll(['${webTaskPrefix}dev', '${webTaskPrefix}prod']),
      );
    });

    test('android studio adds web configs with the flavor define', () {
      Directory('.idea').createSync();
      File(
        '.idea/workspace.xml',
      ).writeAsStringSync('<project version="4"></project>');

      generateAndroidStudioRunConfig(_flavored, web: true);

      final xml = File('.idea/workspace.xml').readAsStringSync();
      expect(xml, contains('name="dev (web)"'));
      expect(xml, contains('value="--dart-define=$flavorDefine=prod"'));
      expect(xml, contains('value="--flavor dev"'));
    });
  });
}
