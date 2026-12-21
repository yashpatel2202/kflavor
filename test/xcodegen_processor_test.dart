import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/ios/xcodegen_processor.dart';
import 'package:yaml/yaml.dart';

void main() {
  for (final name in [
    "Bob's App",
    '"Best" App',
    'App: Dev',
    'App #1',
    r'C:\App $1',
    '123',
    'Yes',
  ]) {
    test('xcodeProjectContent keeps config values as text: $name', () {
      final platform = Config(
        name: name,
        bundleId: 'com.example',
        scheme: 'my-app',
        appLink: 'example.com',
        developmentTeam: '123456E789',
        icon: null,
      );
      final content = xcodeProjectContent(
        DefaultConfig(
          config: FlavorConfig(
            flavor: '',
            config: PlatformConfig(android: platform, ios: platform),
          ),
          buildRunner: false,
        ),
        false,
      );

      final configs =
          loadYaml(content)['targets']['Runner']['settings']['configs'] as Map;
      expect(configs, hasLength(3));
      for (final settings in configs.values) {
        expect(settings['APP_NAME'], name);
        expect(settings['PRODUCT_BUNDLE_IDENTIFIER'], 'com.example');
        expect(settings['APP_URL_SCHEME'], 'my-app');
        expect(settings['APP_ASSOCIATED_DOMAIN'], 'example.com');
        expect(settings['DEVELOPMENT_TEAM'], '123456E789');
      }
    });
  }
}
