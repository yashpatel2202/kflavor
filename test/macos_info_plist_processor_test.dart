import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/macos/macos_info_plist_processor.dart';

PlatformConfig _platformConfig({String macosScheme = ''}) => PlatformConfig(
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
    scheme: macosScheme,
    appLink: '',
    developmentTeam: '',
    icon: null,
  ),
  firebase: null,
);

void main() {
  group('macOS Info.plist processor', () {
    late Directory tmpDir;
    late Directory origCwd;

    setUp(() {
      origCwd = Directory.current;
      tmpDir = Directory.systemTemp.createTempSync('kflavor_macos_plist_test_');
      Directory.current = tmpDir;
      Directory('macos/Runner').createSync(recursive: true);
    });

    tearDown(() {
      Directory.current = origCwd;
      tmpDir.deleteSync(recursive: true);
    });

    test('no-op when macos/Runner/Info.plist does not exist', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig()),
        buildRunner: false,
      );
      // should not throw
      updateMacOSInfoPlist(cfg);
    });

    test('sets CFBundleName to \$(APP_NAME) when key absent', () {
      File('macos/Runner/Info.plist').writeAsStringSync('''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
</dict>
</plist>
''');

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig()),
        buildRunner: false,
      );

      updateMacOSInfoPlist(cfg);

      final updated = File('macos/Runner/Info.plist').readAsStringSync();
      expect(updated.contains('<key>CFBundleName</key>'), isTrue);
      expect(updated.contains(r'$(APP_NAME)'), isTrue);
    });

    test('replaces existing CFBundleName value', () {
      File('macos/Runner/Info.plist').writeAsStringSync('''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>OldName</string>
</dict>
</plist>
''');

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig()),
        buildRunner: false,
      );

      updateMacOSInfoPlist(cfg);

      final updated = File('macos/Runner/Info.plist').readAsStringSync();
      expect(updated.contains('<string>OldName</string>'), isFalse);
      expect(updated.contains(r'$(APP_NAME)'), isTrue);
    });

    test('does not emit CFBundleDisplayName (macOS uses CFBundleName only)', () {
      File('macos/Runner/Info.plist').writeAsStringSync('''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
</dict>
</plist>
''');

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig()),
        buildRunner: false,
      );

      updateMacOSInfoPlist(cfg);

      final updated = File('macos/Runner/Info.plist').readAsStringSync();
      expect(updated.contains('CFBundleDisplayName'), isFalse);
    });

    test('sets CFBundleIdentifier to \$(PRODUCT_BUNDLE_IDENTIFIER)', () {
      File('macos/Runner/Info.plist').writeAsStringSync('''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key>
  <string>com.old.bundle</string>
</dict>
</plist>
''');

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig()),
        buildRunner: false,
      );

      updateMacOSInfoPlist(cfg);

      final updated = File('macos/Runner/Info.plist').readAsStringSync();
      expect(updated.contains('<string>com.old.bundle</string>'), isFalse);
      expect(updated.contains(r'$(PRODUCT_BUNDLE_IDENTIFIER)'), isTrue);
    });

    test('adds CFBundleURLTypes with scheme when hasMacOSScheme is true', () {
      File('macos/Runner/Info.plist').writeAsStringSync('''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
</dict>
</plist>
''');

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig(macosScheme: 'kflavor')),
        buildRunner: false,
      );

      updateMacOSInfoPlist(cfg);

      final updated = File('macos/Runner/Info.plist').readAsStringSync();
      expect(updated.contains('CFBundleURLTypes'), isTrue);
      expect(updated.contains('CFBundleURLSchemes'), isTrue);
      expect(updated.contains(r'$(APP_URL_SCHEME)'), isTrue);
    });

    test('removes CFBundleURLTypes when scheme not provided', () {
      File('macos/Runner/Info.plist').writeAsStringSync('''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLSchemes</key>
      <array>
        <string>old-scheme</string>
      </array>
    </dict>
  </array>
</dict>
</plist>
''');

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig()),
        buildRunner: false,
      );

      updateMacOSInfoPlist(cfg);

      final updated = File('macos/Runner/Info.plist').readAsStringSync();
      expect(updated.contains('CFBundleURLTypes'), isFalse);
      expect(updated.contains('old-scheme'), isFalse);
    });

    test('replaces existing CFBundleURLSchemes string when scheme present', () {
      File('macos/Runner/Info.plist').writeAsStringSync('''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLSchemes</key>
      <array>
        <string>oldscheme</string>
      </array>
    </dict>
  </array>
</dict>
</plist>
''');

      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platformConfig(macosScheme: 'kflavor')),
        buildRunner: false,
      );

      updateMacOSInfoPlist(cfg);

      final updated = File('macos/Runner/Info.plist').readAsStringSync();
      expect(updated.contains('<string>oldscheme</string>'), isFalse);
      expect(updated.contains(r'$(APP_URL_SCHEME)'), isTrue);
    });
  });
}
