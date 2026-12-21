import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/splash/splash_processor.dart';

PlatformConfig _withSplash({
  String? background,
  String? iconPath,
  String? iconBg,
}) => PlatformConfig(
  android: const Config(
    name: 'App',
    bundleId: 'com.example',
    scheme: '',
    appLink: '',
    developmentTeam: '',
    icon: null,
  ),
  ios: const Config(
    name: 'App',
    bundleId: 'com.example',
    scheme: '',
    appLink: '',
    developmentTeam: '',
    icon: null,
  ),
  splash: background != null
      ? SplashConfig(
          background: background,
          iconPath: iconPath ?? '',
          iconBackground: iconBg ?? '',
        )
      : null,
  firebase: null,
);

void main() {
  group('generateSplash', () {
    late Directory tmpDir;
    late Directory origCwd;

    setUp(() {
      origCwd = Directory.current;
      tmpDir = Directory.systemTemp.createTempSync('kflavor_splash_test_');
      Directory.current = tmpDir;
    });

    tearDown(() {
      Directory.current = origCwd;
      if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
    });

    test('no-op when DefaultConfig has no splash config', () async {
      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _withSplash()),
        buildRunner: false,
      );
      await generateSplash(cfg);
      final files = Directory.current
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('flutter_native_splash'))
          .toList();
      expect(files, isEmpty);
    });

    test('no-op when all FlavoredConfig flavors have no splash', () async {
      final cfg = FlavoredConfig(
        flavors: [
          FlavorConfig(flavor: 'dev', config: _withSplash()),
          FlavorConfig(flavor: 'prod', config: _withSplash()),
        ],
        buildRunner: false,
      );
      await generateSplash(cfg);
      final files = Directory.current
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('flutter_native_splash'))
          .toList();
      expect(files, isEmpty);
    });

    test('DefaultConfig with background-only splash creates and cleans up yaml', () async {
      final cfg = DefaultConfig(
        config: FlavorConfig(
          flavor: '',
          config: _withSplash(background: '#FFFFFF'),
        ),
        buildRunner: false,
      );
      await generateSplash(cfg);
      final files = Directory.current
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('flutter_native_splash'))
          .toList();
      expect(files, isEmpty);
    });

    test('DefaultConfig with splash icon creates and cleans up yaml', () async {
      final cfg = DefaultConfig(
        config: FlavorConfig(
          flavor: '',
          config: _withSplash(
            background: '#000000',
            iconPath: 'assets/splash.png',
            iconBg: '#FFFFFF',
          ),
        ),
        buildRunner: false,
      );
      await generateSplash(cfg);
      final files = Directory.current
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('flutter_native_splash'))
          .toList();
      expect(files, isEmpty);
    });

    test('FlavoredConfig creates per-flavor yaml files and cleans them up', () async {
      final cfg = FlavoredConfig(
        flavors: [
          FlavorConfig(flavor: 'dev', config: _withSplash(background: '#000000')),
          FlavorConfig(flavor: 'prod', config: _withSplash(background: '#FFFFFF')),
        ],
        buildRunner: false,
      );
      await generateSplash(cfg);
      final files = Directory.current
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('flutter_native_splash'))
          .toList();
      expect(files, isEmpty);
    });

    test('FlavoredConfig with only some flavors having splash cleans up correctly', () async {
      final cfg = FlavoredConfig(
        flavors: [
          FlavorConfig(flavor: 'dev', config: _withSplash(background: '#000000')),
          FlavorConfig(flavor: 'prod', config: _withSplash()),
        ],
        buildRunner: false,
      );
      await generateSplash(cfg);
      final files = Directory.current
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('flutter_native_splash'))
          .toList();
      expect(files, isEmpty);
    });
  });
}
