import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/windows/windows_processor.dart';

// ── helpers ───────────────────────────────────────────────────────────────────

Config _winConfig({String name = 'My App', String bundleId = 'com.example'}) =>
    Config(
      name: name,
      bundleId: bundleId,
      scheme: '',
      appLink: '',
      developmentTeam: '',
      icon: null,
    );

const _emptyConfig = Config(
  name: '',
  bundleId: '',
  scheme: '',
  appLink: '',
  developmentTeam: '',
  icon: null,
);

PlatformConfig _platform({Config? windows}) => PlatformConfig(
  android: _emptyConfig,
  ios: _emptyConfig,
  windows: windows,
  firebase: null,
);

const _mainCppTemplate = '''#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"example", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);
  return EXIT_SUCCESS;
}
''';

const _rootCMakeTemplate = '''cmake_minimum_required(VERSION 3.14)
project(example LANGUAGES CXX)

set(BINARY_NAME "example")

cmake_policy(VERSION 3.14...3.25)
''';

const _runnerCMakeTemplate = '''cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES CXX)

add_executable(\${BINARY_NAME} WIN32
  "main.cpp"
)

target_compile_definitions(\${BINARY_NAME} PRIVATE "NOMINMAX")
''';

const _runnerRcTemplate = r'''
VS_VERSION_INFO VERSIONINFO
BEGIN
    BLOCK "StringFileInfo"
    BEGIN
        BLOCK "040904e4"
        BEGIN
            VALUE "CompanyName", "flutter.flavor.app" "\0"
            VALUE "FileDescription", "example" "\0"
            VALUE "FileVersion", VERSION_AS_STRING "\0"
            VALUE "InternalName", "example" "\0"
            VALUE "ProductName", "example" "\0"
            VALUE "ProductVersion", VERSION_AS_STRING "\0"
        END
    END
END
''';

// ── test setup ────────────────────────────────────────────────────────────────

void _createWindowsFiles() {
  Directory('windows/runner').createSync(recursive: true);
  File('windows/CMakeLists.txt').writeAsStringSync(_rootCMakeTemplate);
  File('windows/runner/CMakeLists.txt').writeAsStringSync(_runnerCMakeTemplate);
  File('windows/runner/main.cpp').writeAsStringSync(_mainCppTemplate);
  File('windows/runner/Runner.rc').writeAsStringSync(_runnerRcTemplate);
}

// ── tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('setupWindows', () {
    late Directory tmpDir;
    late Directory origCwd;

    setUp(() {
      origCwd = Directory.current;
      tmpDir = Directory.systemTemp.createTempSync('kflavor_win_test_');
      Directory.current = tmpDir;
    });

    tearDown(() {
      Directory.current = origCwd;
      tmpDir.deleteSync(recursive: true);
    });

    test('no-op when windows/ directory is absent', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(
          flavor: '',
          config: _platform(windows: _winConfig()),
        ),
        buildRunner: false,
      );
      // should not throw and should not create any files
      setupWindows(cfg);
      expect(File('windows/runner/AppInfo.h').existsSync(), isFalse);
    });

    group('AppInfo.h generation', () {
      setUp(_createWindowsFiles);

      test('DefaultConfig emits single APP_NAME and APP_BUNDLE_ID', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(
            flavor: '',
            config: _platform(windows: _winConfig(name: 'My App', bundleId: 'com.example')),
          ),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/AppInfo.h').readAsStringSync();
        expect(content.contains('#define APP_NAME L"My App"'), isTrue);
        expect(content.contains('#define APP_BUNDLE_ID "com.example"'), isTrue);
        expect(content.contains('#if defined('), isFalse);
      });

      test('FlavoredConfig emits conditional defines for each flavor', () {
        final cfg = FlavoredConfig(
          flavors: [
            FlavorConfig(
              flavor: 'dev',
              config: _platform(windows: _winConfig(name: 'App Dev', bundleId: 'com.example.dev')),
            ),
            FlavorConfig(
              flavor: 'prod',
              config: _platform(windows: _winConfig(name: 'App', bundleId: 'com.example')),
            ),
          ],
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/AppInfo.h').readAsStringSync();
        expect(content.contains('FLUTTER_FLAVOR_DEV'), isTrue);
        expect(content.contains('FLUTTER_FLAVOR_PROD'), isTrue);
        expect(content.contains('L"App Dev"'), isTrue);
        expect(content.contains('L"App"'), isTrue);
        expect(content.contains('"com.example.dev"'), isTrue);
        expect(content.contains('"com.example"'), isTrue);
      });

      test('FlavoredConfig header includes a default #else branch', () {
        final cfg = FlavoredConfig(
          flavors: [
            FlavorConfig(
              flavor: 'dev',
              config: _platform(windows: _winConfig(name: 'App Dev')),
            ),
          ],
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/AppInfo.h').readAsStringSync();
        expect(content.contains('#else'), isTrue);
      });

      test('header always includes the pragma once guard', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(flavor: '', config: _platform(windows: _winConfig())),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/AppInfo.h').readAsStringSync();
        expect(content.startsWith('#pragma once'), isTrue);
      });
    });

    group('main.cpp patching', () {
      setUp(_createWindowsFiles);

      test('injects AppInfo.h include', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(flavor: '', config: _platform(windows: _winConfig())),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/main.cpp').readAsStringSync();
        expect(content.contains('#include "AppInfo.h"'), isTrue);
      });

      test('replaces hardcoded window title with APP_NAME', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(flavor: '', config: _platform(windows: _winConfig())),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/main.cpp').readAsStringSync();
        expect(content.contains('window.Create(APP_NAME'), isTrue);
        expect(content.contains('window.Create(L"example"'), isFalse);
      });

      test('does not duplicate AppInfo.h include on second call', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(flavor: '', config: _platform(windows: _winConfig())),
          buildRunner: false,
        );

        setupWindows(cfg);
        setupWindows(cfg);

        final content = File('windows/runner/main.cpp').readAsStringSync();
        final count = '#include "AppInfo.h"'.allMatches(content).length;
        expect(count, equals(1));
      });
    });

    group('windows/CMakeLists.txt patching', () {
      setUp(_createWindowsFiles);

      test('injects FLUTTER_FLAVOR option after BINARY_NAME line', () {
        final cfg = FlavoredConfig(
          flavors: [
            FlavorConfig(flavor: 'dev', config: _platform(windows: _winConfig())),
            FlavorConfig(flavor: 'prod', config: _platform(windows: _winConfig())),
          ],
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/CMakeLists.txt').readAsStringSync();
        expect(content.contains('FLUTTER_FLAVOR'), isTrue);
        expect(content.contains('set(BINARY_NAME "example")'), isTrue);
      });

      test('does not inject FLUTTER_FLAVOR for DefaultConfig with no flavor', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(flavor: '', config: _platform(windows: _winConfig())),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/CMakeLists.txt').readAsStringSync();
        // DefaultConfig yields empty flavor string, so no FLUTTER_FLAVOR block
        expect(content.contains('FLUTTER_FLAVOR'), isFalse);
      });

      test('does not duplicate FLUTTER_FLAVOR block on second call', () {
        final cfg = FlavoredConfig(
          flavors: [
            FlavorConfig(flavor: 'dev', config: _platform(windows: _winConfig())),
          ],
          buildRunner: false,
        );

        setupWindows(cfg);
        setupWindows(cfg);

        final content = File('windows/CMakeLists.txt').readAsStringSync();
        final count = 'FLUTTER_FLAVOR'.allMatches(content).length;
        // At most a few references but not duplicated blocks
        expect(count, lessThan(5));
      });
    });

    group('windows/runner/CMakeLists.txt patching', () {
      setUp(_createWindowsFiles);

      test('appends FLUTTER_FLAVOR compile definition block', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(flavor: '', config: _platform(windows: _winConfig())),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/CMakeLists.txt').readAsStringSync();
        expect(content.contains('FLUTTER_FLAVOR'), isTrue);
        expect(content.contains('target_compile_definitions'), isTrue);
        expect(content.contains('FLUTTER_FLAVOR_'), isTrue);
      });

      test('does not duplicate compile definition block on second call', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(flavor: '', config: _platform(windows: _winConfig())),
          buildRunner: false,
        );

        setupWindows(cfg);
        setupWindows(cfg);

        final content = File('windows/runner/CMakeLists.txt').readAsStringSync();
        // The guard `if (!content.contains('FLUTTER_FLAVOR'))` prevents duplication
        final count = 'kflavor: pass the selected flavor'.allMatches(content).length;
        expect(count, equals(1));
      });
    });

    group('Runner.rc patching', () {
      setUp(_createWindowsFiles);

      test('updates FileDescription with app name from first flavor', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(
            flavor: '',
            config: _platform(windows: _winConfig(name: 'Awesome App')),
          ),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/Runner.rc').readAsStringSync();
        expect(content.contains('VALUE "FileDescription", "Awesome App"'), isTrue);
      });

      test('updates ProductName with app name', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(
            flavor: '',
            config: _platform(windows: _winConfig(name: 'Awesome App')),
          ),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/Runner.rc').readAsStringSync();
        expect(content.contains('VALUE "ProductName", "Awesome App"'), isTrue);
      });

      test('updates InternalName with app name', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(
            flavor: '',
            config: _platform(windows: _winConfig(name: 'Awesome App')),
          ),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/Runner.rc').readAsStringSync();
        expect(content.contains('VALUE "InternalName", "Awesome App"'), isTrue);
      });

      test('FlavoredConfig uses first flavor name for rc values', () {
        final cfg = FlavoredConfig(
          flavors: [
            FlavorConfig(
              flavor: 'dev',
              config: _platform(windows: _winConfig(name: 'App Dev')),
            ),
            FlavorConfig(
              flavor: 'prod',
              config: _platform(windows: _winConfig(name: 'App')),
            ),
          ],
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/Runner.rc').readAsStringSync();
        // First flavor is dev
        expect(content.contains('VALUE "ProductName", "App Dev"'), isTrue);
      });

      test('no-op for rc when windows name is empty', () {
        final cfg = DefaultConfig(
          config: FlavorConfig(flavor: '', config: _platform()),
          buildRunner: false,
        );

        setupWindows(cfg);

        final content = File('windows/runner/Runner.rc').readAsStringSync();
        // Original values remain unchanged
        expect(content.contains('VALUE "ProductName", "example"'), isTrue);
      });
    });
  });
}
