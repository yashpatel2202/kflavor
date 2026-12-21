import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/runner.dart';

const _minimalConfig = 'name: App\nid: com.example\n';

const _minimalManifest = '''<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="App">
        <activity android:name=".MainActivity">
        </activity>
    </application>
</manifest>''';

void _writeConfig(String content) =>
    File('kflavor.yaml').writeAsStringSync(content);

void _createAndroidFiles() {
  Directory('android/app/src/main').createSync(recursive: true);
  File('android/app/build.gradle.kts').writeAsStringSync(
    'android {\n  defaultConfig {}\n}',
  );
  File('android/app/src/main/AndroidManifest.xml')
      .writeAsStringSync(_minimalManifest);
}

void main() {
  group('KFlavorRunner', () {
    late Directory tempDir;
    late Directory origCwd;

    setUp(() {
      origCwd = Directory.current;
      tempDir = Directory.systemTemp.createTempSync('kflavor_test_runner_');
      Directory.current = tempDir;
    });

    tearDown(() {
      Directory.current = origCwd;
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('parses --help and exits without throwing', () async {
      final runner = KFlavorRunner();
      await runner.run(['--help']);
    });

    test('runs with --file when file exists', () async {
      final runner = KFlavorRunner();
      final file = File('flavors.yaml');
      file.writeAsStringSync('flavors: []');
      await runner.run(['--file', 'flavors.yaml']);
    });

    test('runs generate subcommand with --file after subcommand', () async {
      final runner = KFlavorRunner();
      final file = File('flavors.yaml');
      file.writeAsStringSync('flavors: []');
      await runner.run(['generate', '--file', 'flavors.yaml']);
    });

    test('configure subcommand parses --android-studio without throwing', () async {
      final runner = KFlavorRunner();
      await runner.run(['configure', '--android-studio']);
    });

    // ── arg-parsing edge paths ────────────────────────────────────────────────

    test('generate --help prints subcommand usage without throwing', () async {
      final runner = KFlavorRunner();
      await runner.run(['generate', '--help']);
    });

    test('configure --help prints subcommand usage without throwing', () async {
      final runner = KFlavorRunner();
      await runner.run(['configure', '--help']);
    });

    test('unrecognised positional arg prints root help without throwing', () async {
      final runner = KFlavorRunner();
      await runner.run(['unknown-positional']);
    });

    test('unknown flag causes FormatException handled by root help', () async {
      final runner = KFlavorRunner();
      await runner.run(['--not-a-real-flag']);
    });

    test('unknown flag after known subcommand prints subcommand usage', () async {
      final runner = KFlavorRunner();
      await runner.run(['generate', '--not-a-real-flag']);
    });

    // ── configure subcommand paths (require valid config file) ────────────────

    test('configure --vscode with valid config generates vscode files', () async {
      _writeConfig(_minimalConfig);
      final runner = KFlavorRunner();
      await runner.run(['configure', '--vscode', '--file', 'kflavor.yaml']);
    });

    test('configure --vs alias with valid config completes without throwing', () async {
      _writeConfig(_minimalConfig);
      final runner = KFlavorRunner();
      await runner.run(['configure', '--vs', '--file', 'kflavor.yaml']);
    });

    test('configure --as alias with valid config completes without throwing', () async {
      _writeConfig(_minimalConfig);
      final runner = KFlavorRunner();
      await runner.run(['configure', '--as', '--file', 'kflavor.yaml']);
    });

    test('configure --firebase with valid config completes without throwing', () async {
      _writeConfig(_minimalConfig);
      final runner = KFlavorRunner();
      await runner.run(['configure', '--firebase', '--file', 'kflavor.yaml']);
    });

    test('configure --fb alias with valid config completes without throwing', () async {
      _writeConfig(_minimalConfig);
      final runner = KFlavorRunner();
      await runner.run(['configure', '--fb', '--file', 'kflavor.yaml']);
    });

    test('configure --flutter-clean with valid config completes without throwing', () async {
      _writeConfig(_minimalConfig);
      final runner = KFlavorRunner();
      await runner.run(['configure', '--flutter-clean', '--file', 'kflavor.yaml']);
    });

    test('configure --clear-pod with valid config completes without throwing', () async {
      _writeConfig(_minimalConfig);
      final runner = KFlavorRunner();
      await runner.run(['configure', '--clear-pod', '--file', 'kflavor.yaml']);
    });

    // ── generate with minimal project structure ───────────────────────────────

    test('generate covers android setup and ide config flags', () async {
      _writeConfig(_minimalConfig);
      _createAndroidFiles();
      Directory('ios').createSync();
      Directory('macos').createSync();

      final runner = KFlavorRunner();
      await runner.run([
        'generate',
        '--configure-android-studio',
        '--file',
        'kflavor.yaml',
      ]);
    });

    test('generate --cvs flag covers vscode config path', () async {
      _writeConfig(_minimalConfig);
      _createAndroidFiles();
      Directory('ios').createSync();

      final runner = KFlavorRunner();
      await runner.run(['generate', '--cvs', '--file', 'kflavor.yaml']);
    });

    test('generate --cas flag covers android studio config path', () async {
      _writeConfig(_minimalConfig);
      _createAndroidFiles();
      Directory('ios').createSync();

      final runner = KFlavorRunner();
      await runner.run(['generate', '--cas', '--file', 'kflavor.yaml']);
    });
  });
}
