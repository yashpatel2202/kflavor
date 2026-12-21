import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/macos/macos_entitlement_processor.dart';

PlatformConfig _platformConfig({String macosAppLink = ''}) => PlatformConfig(
  android: const Config(
    name: 'app',
    bundleId: 'com.example',
    scheme: '',
    appLink: '',
    developmentTeam: '',
    icon: null,
  ),
  ios: const Config(
    name: 'app',
    bundleId: 'com.example',
    scheme: '',
    appLink: '',
    developmentTeam: '',
    icon: null,
  ),
  macos: Config(
    name: 'app',
    bundleId: 'com.example',
    scheme: '',
    appLink: macosAppLink,
    developmentTeam: '',
    icon: null,
  ),
  firebase: null,
);

const _baseEntitlements = '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <true/>
</dict>
</plist>
''';

void main() {
  group('macOS entitlement processor', () {
    late Directory tmpDir;
    late Directory origCwd;

    setUp(() {
      origCwd = Directory.current;
      tmpDir = Directory.systemTemp.createTempSync('kflavor_macos_ent_test_');
      Directory.current = tmpDir;
      Directory('macos/Runner').createSync(recursive: true);
    });

    tearDown(() {
      Directory.current = origCwd;
      tmpDir.deleteSync(recursive: true);
    });

    test('no-op when both entitlement files are absent', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig(macosAppLink: 'example.com')),
        buildRunner: false,
      );
      // should not throw
      updateMacOSEntitlements(cfg);
    });

    test('inserts associated-domains into DebugProfile.entitlements when appLink present', () {
      File('macos/Runner/DebugProfile.entitlements').writeAsStringSync(_baseEntitlements);

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig(macosAppLink: 'example.com')),
        buildRunner: false,
      );

      updateMacOSEntitlements(cfg);

      final updated = File('macos/Runner/DebugProfile.entitlements').readAsStringSync();
      expect(updated.contains('com.apple.developer.associated-domains'), isTrue);
      expect(updated.contains(r'applinks:$(APP_ASSOCIATED_DOMAIN)'), isTrue);
    });

    test('inserts associated-domains into Release.entitlements when appLink present', () {
      File('macos/Runner/Release.entitlements').writeAsStringSync(_baseEntitlements);

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig(macosAppLink: 'example.com')),
        buildRunner: false,
      );

      updateMacOSEntitlements(cfg);

      final updated = File('macos/Runner/Release.entitlements').readAsStringSync();
      expect(updated.contains('com.apple.developer.associated-domains'), isTrue);
      expect(updated.contains(r'applinks:$(APP_ASSOCIATED_DOMAIN)'), isTrue);
    });

    test('updates both files independently when both exist', () {
      File('macos/Runner/DebugProfile.entitlements').writeAsStringSync(_baseEntitlements);
      File('macos/Runner/Release.entitlements').writeAsStringSync(_baseEntitlements);

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig(macosAppLink: 'example.com')),
        buildRunner: false,
      );

      updateMacOSEntitlements(cfg);

      for (final path in [
        'macos/Runner/DebugProfile.entitlements',
        'macos/Runner/Release.entitlements',
      ]) {
        final content = File(path).readAsStringSync();
        expect(content.contains('com.apple.developer.associated-domains'), isTrue,
            reason: '$path should contain associated-domains');
      }
    });

    test('removes associated-domains when appLink not present', () {
      const withDomain = '''<?xml version="1.0"?>
<plist>
<dict>
<key>com.apple.developer.associated-domains</key>
<array>
    <string>applinks:example.com</string>
</array>
</dict>
</plist>
''';
      File('macos/Runner/DebugProfile.entitlements').writeAsStringSync(withDomain);
      File('macos/Runner/Release.entitlements').writeAsStringSync(withDomain);

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig()),
        buildRunner: false,
      );

      updateMacOSEntitlements(cfg);

      for (final path in [
        'macos/Runner/DebugProfile.entitlements',
        'macos/Runner/Release.entitlements',
      ]) {
        final content = File(path).readAsStringSync();
        expect(content.contains('com.apple.developer.associated-domains'), isFalse,
            reason: '$path should not contain associated-domains');
        expect(content.contains('applinks:'), isFalse);
      }
    });

    test('replaces existing associated-domains value in both files', () {
      const withOldDomain = '''<?xml version="1.0"?>
<plist>
<dict>
<key>com.apple.developer.associated-domains</key>
<array>
    <string>applinks:oldvalue.com</string>
</array>
</dict>
</plist>
''';
      File('macos/Runner/DebugProfile.entitlements').writeAsStringSync(withOldDomain);
      File('macos/Runner/Release.entitlements').writeAsStringSync(withOldDomain);

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig(macosAppLink: 'newvalue.com')),
        buildRunner: false,
      );

      updateMacOSEntitlements(cfg);

      for (final path in [
        'macos/Runner/DebugProfile.entitlements',
        'macos/Runner/Release.entitlements',
      ]) {
        final content = File(path).readAsStringSync();
        expect(content.contains('oldvalue.com'), isFalse);
        expect(content.contains(r'$(APP_ASSOCIATED_DOMAIN)'), isTrue);
      }
    });

    test('handles FlavoredConfig — any flavor with appLink triggers update', () {
      File('macos/Runner/DebugProfile.entitlements').writeAsStringSync(_baseEntitlements);

      final cfg = FlavoredConfig(
        flavors: [
          FlavorConfig(
            flavor: 'dev',
            config: _platformConfig(macosAppLink: 'dev.example.com'),
          ),
          FlavorConfig(
            flavor: 'prod',
            config: _platformConfig(macosAppLink: 'example.com'),
          ),
        ],
        buildRunner: false,
      );

      updateMacOSEntitlements(cfg);

      final updated = File('macos/Runner/DebugProfile.entitlements').readAsStringSync();
      expect(updated.contains('com.apple.developer.associated-domains'), isTrue);
    });
  });
}
