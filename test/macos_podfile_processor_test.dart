import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/macos/macos_podfile_processor.dart';

PlatformConfig _platformConfig(String id) => PlatformConfig(
  android: Config(
    name: id,
    bundleId: id,
    scheme: '',
    appLink: '',
    developmentTeam: '',
    icon: null,
  ),
  ios: Config(
    name: id,
    bundleId: id,
    scheme: '',
    appLink: '',
    developmentTeam: '',
    icon: null,
  ),
  firebase: null,
);

void main() {
  group('updateMacOSPodFile', () {
    late Directory tmpDir;
    late Directory origCwd;

    setUp(() {
      origCwd = Directory.current;
      tmpDir = Directory.systemTemp.createTempSync('kflavor_macos_podfile_test_');
      Directory.current = tmpDir;
      Directory('macos').createSync(recursive: true);
    });

    tearDown(() {
      Directory.current = origCwd;
      tmpDir.deleteSync(recursive: true);
    });

    test('no-op when macos/Podfile does not exist', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig('com.example')),
        buildRunner: false,
      );
      // should not throw
      updateMacOSPodFile(cfg);
    });

    test('no-op when project Runner block is missing', () {
      final podfile = File('macos/Podfile');
      const orig = "# Podfile with no project block\nuse_frameworks!\n";
      podfile.writeAsStringSync(orig);

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig('com.example')),
        buildRunner: false,
      );

      updateMacOSPodFile(cfg);

      expect(podfile.readAsStringSync(), equals(orig));
    });

    test('replaces project Runner block for DefaultConfig with no flavor suffix', () {
      final podfile = File('macos/Podfile');
      podfile.writeAsStringSync('''platform :osx, '10.15'
project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}
target 'Runner' do
end
''');

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig('com.example')),
        buildRunner: false,
      );

      updateMacOSPodFile(cfg);

      final updated = podfile.readAsStringSync();
      expect(updated.contains("'Debug' => :debug"), isTrue);
      expect(updated.contains("'Profile' => :release"), isTrue);
      expect(updated.contains("'Release' => :release"), isTrue);
    });

    test('generates flavor-specific entries for FlavoredConfig', () {
      final podfile = File('macos/Podfile');
      podfile.writeAsStringSync('''project 'Runner', {
  'Debug' => :debug,
}
''');

      final cfg = FlavoredConfig(
        flavors: [
          FlavorConfig(flavor: 'dev', config: _platformConfig('com.example.dev')),
          FlavorConfig(flavor: 'qa', config: _platformConfig('com.example.qa')),
        ],
        buildRunner: false,
      );

      updateMacOSPodFile(cfg);

      final updated = podfile.readAsStringSync();
      expect(updated.contains("'Debug-dev' => :debug"), isTrue);
      expect(updated.contains("'Debug-qa' => :debug"), isTrue);
      expect(updated.contains("'Profile-dev' => :release"), isTrue);
      expect(updated.contains("'Profile-qa' => :release"), isTrue);
      expect(updated.contains("'Release-dev' => :release"), isTrue);
      expect(updated.contains("'Release-qa' => :release"), isTrue);
      // No plain 'Debug' entry should remain
      expect(updated.contains("'Debug' => :debug"), isFalse);
    });

    test('preserves content outside the project block', () {
      final podfile = File('macos/Podfile');
      podfile.writeAsStringSync('''platform :osx, '10.15'
project 'Runner', {
  'Debug' => :debug,
}
target 'Runner' do
  flutter_install_all_macos_pods File.dirname(File.realpath(__FILE__))
end
''');

      final cfg = FlavoredConfig(
        flavors: [
          FlavorConfig(flavor: 'dev', config: _platformConfig('com.example.dev')),
        ],
        buildRunner: false,
      );

      updateMacOSPodFile(cfg);

      final updated = podfile.readAsStringSync();
      expect(updated.contains("platform :osx"), isTrue);
      expect(updated.contains("flutter_install_all_macos_pods"), isTrue);
    });
  });
}
