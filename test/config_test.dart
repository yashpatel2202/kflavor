import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/model/config.dart';

Config _config({
  String scheme = '',
  String appLink = '',
  String devTeam = '',
}) => Config(
  name: 'App',
  bundleId: 'com.example',
  scheme: scheme,
  appLink: appLink,
  developmentTeam: devTeam,
  icon: null,
);

PlatformConfig _platform({
  Config? android,
  Config? ios,
  Config? macos,
  FirebaseConfig? firebase,
}) => PlatformConfig(
  android: android ?? _config(),
  ios: ios ?? _config(),
  macos: macos,
  firebase: firebase,
);

void main() {
  group('Config computed properties', () {
    test('hasScheme is true when scheme is non-empty', () {
      expect(_config(scheme: 'myapp').hasScheme, isTrue);
    });

    test('hasScheme is false when scheme is empty', () {
      expect(_config().hasScheme, isFalse);
    });

    test('hasAppLink is true when appLink is non-empty', () {
      expect(_config(appLink: 'example.com').hasAppLink, isTrue);
    });

    test('hasAppLink is false when appLink is empty', () {
      expect(_config().hasAppLink, isFalse);
    });

    test('hasDevTeam is true when developmentTeam is non-empty', () {
      expect(_config(devTeam: 'TEAM123').hasDevTeam, isTrue);
    });

    test('hasDevTeam is false when developmentTeam is empty', () {
      expect(_config().hasDevTeam, isFalse);
    });
  });

  group('SplashConfig', () {
    test('can be constructed and fields are accessible', () {
      const s = SplashConfig(
        iconPath: 'assets/splash.png',
        iconBackground: '#FFFFFF',
        background: '#000000',
      );
      expect(s.iconPath, equals('assets/splash.png'));
      expect(s.iconBackground, equals('#FFFFFF'));
      expect(s.background, equals('#000000'));
    });
  });

  group('DefaultConfig getters', () {
    test('hasIOSDevTeam is true when ios devTeam is set', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(
          flavor: '',
          config: _platform(ios: _config(devTeam: 'TEAM1')),
        ),
        buildRunner: false,
      );
      expect(cfg.hasIOSDevTeam, isTrue);
    });

    test('hasIOSDevTeam is false when ios devTeam is empty', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platform()),
        buildRunner: false,
      );
      expect(cfg.hasIOSDevTeam, isFalse);
    });

    test('hasMacOSScheme is true when macos scheme is set', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(
          flavor: '',
          config: _platform(macos: _config(scheme: 'myapp')),
        ),
        buildRunner: false,
      );
      expect(cfg.hasMacOSScheme, isTrue);
    });

    test('hasMacOSAppLink is true when macos appLink is set', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(
          flavor: '',
          config: _platform(macos: _config(appLink: 'example.com')),
        ),
        buildRunner: false,
      );
      expect(cfg.hasMacOSAppLink, isTrue);
    });

    test('hasMacOSAppLink is false when macos appLink is empty', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platform()),
        buildRunner: false,
      );
      expect(cfg.hasMacOSAppLink, isFalse);
    });

    test('hasMacOSDevTeam is true when macos devTeam is set', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(
          flavor: '',
          config: _platform(macos: _config(devTeam: 'MACTEAM')),
        ),
        buildRunner: false,
      );
      expect(cfg.hasMacOSDevTeam, isTrue);
    });

    test('hasMacOSDevTeam is false when macos devTeam is empty', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(flavor: '', config: _platform()),
        buildRunner: false,
      );
      expect(cfg.hasMacOSDevTeam, isFalse);
    });
  });

  group('FlavoredConfig getters', () {
    FlavoredConfig makeFlavored(List<FlavorConfig> flavors) =>
        FlavoredConfig(flavors: flavors, buildRunner: false);

    test('hasAndroidScheme is true when any flavor has android scheme', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform(android: _config(scheme: 'dev'))),
        FlavorConfig(flavor: 'prod', config: _platform()),
      ]);
      expect(cfg.hasAndroidScheme, isTrue);
    });

    test('hasAndroidScheme is false when no flavor has android scheme', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasAndroidScheme, isFalse);
    });

    test('hasAndroidAppLink is true when any flavor has android appLink', () {
      final cfg = makeFlavored([
        FlavorConfig(
          flavor: 'dev',
          config: _platform(android: _config(appLink: 'example.com')),
        ),
      ]);
      expect(cfg.hasAndroidAppLink, isTrue);
    });

    test('hasAndroidAppLink is false when no flavor has android appLink', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasAndroidAppLink, isFalse);
    });

    test('hasIOSScheme is true when any flavor has ios scheme', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform(ios: _config(scheme: 'dev'))),
      ]);
      expect(cfg.hasIOSScheme, isTrue);
    });

    test('hasIOSScheme is false when no flavor has ios scheme', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasIOSScheme, isFalse);
    });

    test('hasIOSAppLink is true when any flavor has ios appLink', () {
      final cfg = makeFlavored([
        FlavorConfig(
          flavor: 'dev',
          config: _platform(ios: _config(appLink: 'example.com')),
        ),
      ]);
      expect(cfg.hasIOSAppLink, isTrue);
    });

    test('hasIOSAppLink is false when no flavor has ios appLink', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasIOSAppLink, isFalse);
    });

    test('hasIOSDevTeam is true when any flavor has ios devTeam', () {
      final cfg = makeFlavored([
        FlavorConfig(
          flavor: 'dev',
          config: _platform(ios: _config(devTeam: 'TEAM1')),
        ),
      ]);
      expect(cfg.hasIOSDevTeam, isTrue);
    });

    test('hasIOSDevTeam is false when no flavor has ios devTeam', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasIOSDevTeam, isFalse);
    });

    test('hasMacOSScheme is true when any flavor has macos scheme', () {
      final cfg = makeFlavored([
        FlavorConfig(
          flavor: 'dev',
          config: _platform(macos: _config(scheme: 'dev')),
        ),
      ]);
      expect(cfg.hasMacOSScheme, isTrue);
    });

    test('hasMacOSScheme is false when no flavor has macos scheme', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasMacOSScheme, isFalse);
    });

    test('hasMacOSAppLink is true when any flavor has macos appLink', () {
      final cfg = makeFlavored([
        FlavorConfig(
          flavor: 'dev',
          config: _platform(macos: _config(appLink: 'example.com')),
        ),
      ]);
      expect(cfg.hasMacOSAppLink, isTrue);
    });

    test('hasMacOSAppLink is false when no flavor has macos appLink', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasMacOSAppLink, isFalse);
    });

    test('hasMacOSDevTeam is true when any flavor has macos devTeam', () {
      final cfg = makeFlavored([
        FlavorConfig(
          flavor: 'dev',
          config: _platform(macos: _config(devTeam: 'MACTEAM')),
        ),
      ]);
      expect(cfg.hasMacOSDevTeam, isTrue);
    });

    test('hasMacOSDevTeam is false when no flavor has macos devTeam', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasMacOSDevTeam, isFalse);
    });

    test('hasFirebase is true when any flavor has a firebase project', () {
      final cfg = makeFlavored([
        FlavorConfig(
          flavor: 'dev',
          config: _platform(
            firebase: const FirebaseConfig(project: 'my-project'),
          ),
        ),
      ]);
      expect(cfg.hasFirebase, isTrue);
    });

    test('hasFirebase is false when no flavor has firebase', () {
      final cfg = makeFlavored([
        FlavorConfig(flavor: 'dev', config: _platform()),
      ]);
      expect(cfg.hasFirebase, isFalse);
    });
  });

  group('KConfigExtra.mapper', () {
    test('DefaultConfig maps the single config and returns result', () {
      final cfg = DefaultConfig(
        config: FlavorConfig(
          flavor: 'main',
          config: _platform(android: _config(scheme: 'app')),
        ),
        buildRunner: false,
      );
      final result = cfg.mapper(map: (c) => c.config.android.scheme);
      expect(result, equals('app'));
    });

    test('FlavoredConfig maps all flavors and joins with separator', () {
      final cfg = FlavoredConfig(
        flavors: [
          FlavorConfig(
            flavor: 'dev',
            config: _platform(android: _config(scheme: 'dev')),
          ),
          FlavorConfig(
            flavor: 'prod',
            config: _platform(android: _config(scheme: 'prod')),
          ),
        ],
        buildRunner: false,
      );
      final result = cfg.mapper(
        map: (c) => c.config.android.scheme,
        join: ',',
      );
      expect(result, equals('dev,prod'));
    });
  });
}
