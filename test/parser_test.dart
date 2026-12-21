import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/config/loader.dart';
import 'package:kflavor/src/model/config.dart';

void main() {
  group('parser.kConfigFromJson', () {
    test('no flavors returns DefaultConfig with buildRunner false', () {
      final json = <String, dynamic>{};
      final cfg = kConfigFromJson(json);
      expect(cfg, isA<DefaultConfig>());
      expect(cfg.buildRunner, isFalse);
    });

    test('build_runner string "yes" is parsed as true', () {
      final json = <String, dynamic>{'build_runner': 'yes'};
      final cfg = kConfigFromJson(json);
      expect(cfg.buildRunner, isTrue);
    });

    test('single flavor yields DefaultConfig with bundleId set', () {
      final json = {
        'flavors': {
          'dev': {'name': 'Dev App', 'id': 'com.example.dev'},
        },
      };

      final cfg = kConfigFromJson(json);
      expect(cfg, isA<DefaultConfig>());
      final c = cfg as DefaultConfig;
      expect(c.config.config.android.bundleId, equals('com.example.dev'));
      expect(c.config.config.ios.bundleId, equals('com.example.dev'));
    });

    test('multiple flavors yields FlavoredConfig with correct entries', () {
      final json = {
        'flavors': {
          'dev': {'name': 'Dev', 'id': 'com.example.dev'},
          'prod': {'name': 'Prod', 'id': 'com.example.prod'},
        },
      };

      final cfg = kConfigFromJson(json);
      expect(cfg, isA<FlavoredConfig>());
      final f = cfg as FlavoredConfig;
      expect(f.flavors.length, equals(2));
      expect(
        f.flavors.map((e) => e.flavor).toList(),
        containsAll(['dev', 'prod']),
      );
    });

    test('missing name throws StateError', () {
      final json = {
        'flavors': {
          'dev': {'id': 'com.example.dev'},
        },
      };

      expect(() => kConfigFromJson(json), throwsA(isA<StateError>()));
    });

    test('missing id throws StateError', () {
      final json = {
        'flavors': {
          'dev': {'name': 'Dev App'},
        },
      };

      expect(() => kConfigFromJson(json), throwsA(isA<StateError>()));
    });
  });

  group('parser.kConfigFromJson — macOS config resolution', () {
    test('plain string id is used for macOS bundleId', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
      }) as DefaultConfig;
      expect(cfg.config.config.macos.bundleId, equals('com.example'));
    });

    test('macos key in id map takes priority', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': {'android': 'com.a', 'ios': 'com.i', 'macos': 'com.m'},
      }) as DefaultConfig;
      expect(cfg.config.config.macos.bundleId, equals('com.m'));
    });

    test('macOS bundleId falls back to ios when macos key absent', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': {'android': 'com.android', 'ios': 'com.ios'},
      }) as DefaultConfig;
      expect(cfg.config.config.macos.bundleId, equals('com.ios'));
    });

    test('macOS bundleId falls back to android when ios key also absent', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': {'android': 'com.android'},
      }) as DefaultConfig;
      expect(cfg.config.config.macos.bundleId, equals('com.android'));
    });

    test('macos_development_team is used for macOS developmentTeam', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'macos_development_team': 'MACTEAM1',
        'ios_development_team': 'IOSTEAM1',
      }) as DefaultConfig;
      expect(cfg.config.config.macos.developmentTeam, equals('MACTEAM1'));
    });

    test('macOS developmentTeam falls back to ios_development_team', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'ios_development_team': 'IOSTEAM1',
      }) as DefaultConfig;
      expect(cfg.config.config.macos.developmentTeam, equals('IOSTEAM1'));
    });

    test('macOS inherits name and scheme from global', () {
      final cfg = kConfigFromJson({
        'name': 'My App',
        'id': 'com.example',
        'scheme': 'myapp',
        'app_link': 'myapp.com',
      }) as DefaultConfig;
      expect(cfg.config.config.macos.name, equals('My App'));
      expect(cfg.config.config.macos.scheme, equals('myapp'));
      expect(cfg.config.config.macos.appLink, equals('myapp.com'));
    });

    test('flavor-level macOS values override global', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'flavors': {
          'dev': {'name': 'App Dev', 'id': 'com.example.dev'},
          'prod': {'name': 'App Prod', 'id': 'com.example.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.macos.name, equals('App Dev'));
      expect(dev.config.macos.bundleId, equals('com.example.dev'));
    });

    test('hasMacOSScheme is true when scheme is set', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'scheme': 'myapp',
      });
      expect(cfg.hasMacOSScheme, isTrue);
    });

    test('hasMacOSAppLink is true when app_link is set', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'app_link': 'myapp.com',
      });
      expect(cfg.hasMacOSAppLink, isTrue);
    });
  });

  group('parser.kConfigFromJson — Windows config resolution', () {
    test('plain string id is used for Windows bundleId', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
      }) as DefaultConfig;
      expect(cfg.config.config.windows.bundleId, equals('com.example'));
    });

    test('windows key in id map takes priority', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': {'android': 'com.a', 'ios': 'com.i', 'windows': 'com.w'},
      }) as DefaultConfig;
      expect(cfg.config.config.windows.bundleId, equals('com.w'));
    });

    test('Windows bundleId falls back to android when windows key absent', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': {'android': 'com.android', 'ios': 'com.ios'},
      }) as DefaultConfig;
      expect(cfg.config.config.windows.bundleId, equals('com.android'));
    });

    test('Windows bundleId falls back to ios when android also absent', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': {'ios': 'com.ios'},
      }) as DefaultConfig;
      expect(cfg.config.config.windows.bundleId, equals('com.ios'));
    });

    test('Windows config inherits name from global', () {
      final cfg = kConfigFromJson({
        'name': 'My App',
        'id': 'com.example',
      }) as DefaultConfig;
      expect(cfg.config.config.windows.name, equals('My App'));
    });

    test('Windows scheme and appLink are always empty', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'scheme': 'myapp',
        'app_link': 'myapp.com',
      }) as DefaultConfig;
      expect(cfg.config.config.windows.scheme, isEmpty);
      expect(cfg.config.config.windows.appLink, isEmpty);
    });
  });

  group('parser._hasId — macos/windows id map keys', () {
    test('macos-only id map is accepted as valid', () {
      final json = {
        'flavors': {
          'dev': {'name': 'Dev App', 'id': <String, dynamic>{'macos': 'com.m'}},
        },
      };
      expect(() => kConfigFromJson(json), returnsNormally);
    });

    test('windows-only id map is accepted as valid', () {
      final json = {
        'flavors': {
          'dev': {'name': 'Dev App', 'id': <String, dynamic>{'windows': 'com.w'}},
        },
      };
      expect(() => kConfigFromJson(json), returnsNormally);
    });
  });

  group('parser — icon parsing via platform icon map', () {
    test('string platform icon is resolved to IconConfig with empty background', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'icon': {'android': 'assets/icon.png'},
      }) as DefaultConfig;
      expect(cfg.config.config.android.icon?.path, equals('assets/icon.png'));
      expect(cfg.config.config.android.icon?.background, equals(''));
    });

    test('map icon with path and background is resolved correctly', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'icon': {
          'android': {'path': 'assets/icon.png', 'background': '#FFFFFF'},
        },
      }) as DefaultConfig;
      expect(cfg.config.config.android.icon?.path, equals('assets/icon.png'));
      expect(cfg.config.config.android.icon?.background, equals('#FFFFFF'));
    });

    test('map icon with empty path returns null icon', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'icon': {
          'android': {'path': '', 'background': '#FFFFFF'},
        },
      }) as DefaultConfig;
      expect(cfg.config.config.android.icon, isNull);
    });

    test('flavor-level icon overrides global icon', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'icon': {'android': 'assets/global.png'},
        'flavors': {
          'dev': {
            'name': 'Dev',
            'id': 'com.dev',
            'icon': {'android': 'assets/dev.png'},
          },
          'prod': {'name': 'Prod', 'id': 'com.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      final prod = cfg.flavors.firstWhere((f) => f.flavor == 'prod');
      expect(dev.config.android.icon?.path, equals('assets/dev.png'));
      expect(prod.config.android.icon?.path, equals('assets/global.png'));
    });
  });

  group('parser — _parseSplash icon resolution', () {
    test('no splash node returns null SplashConfig', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
      }) as DefaultConfig;
      expect(cfg.config.config.splash, isNull);
    });

    test('splash with explicit string icon uses it directly', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'splash': {'background': '#FFFFFF', 'icon': 'assets/splash.png'},
      }) as DefaultConfig;
      expect(cfg.config.config.splash?.iconPath, equals('assets/splash.png'));
      expect(cfg.config.config.splash?.iconBackground, equals(''));
    });

    test('splash with explicit map icon uses path and background', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'splash': {
          'background': '#FFFFFF',
          'icon': {'path': 'assets/splash.png', 'background': '#000000'},
        },
      }) as DefaultConfig;
      expect(cfg.config.config.splash?.iconPath, equals('assets/splash.png'));
      expect(cfg.config.config.splash?.iconBackground, equals('#000000'));
    });

    test('splash falls back to string global icon when no explicit splash icon', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'splash': {'background': '#FFFFFF'},
        'icon': 'assets/icon.png',
      }) as DefaultConfig;
      expect(cfg.config.config.splash?.iconPath, equals('assets/icon.png'));
      expect(cfg.config.config.splash?.background, equals('#FFFFFF'));
    });

    test('splash falls back to android-keyed global icon', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'splash': {'background': '#FFFFFF'},
        'icon': {'android': 'assets/android_icon.png'},
      }) as DefaultConfig;
      expect(cfg.config.config.splash?.iconPath, equals('assets/android_icon.png'));
    });

    test('splash falls back to ios-keyed global icon when no android key', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'splash': {'background': '#FFFFFF'},
        'icon': {'ios': 'assets/ios_icon.png'},
      }) as DefaultConfig;
      expect(cfg.config.config.splash?.iconPath, equals('assets/ios_icon.png'));
    });

    test('splash falls back to path/background map global icon', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'splash': {'background': '#FFFFFF'},
        'icon': {'path': 'assets/icon.png', 'background': '#000000'},
      }) as DefaultConfig;
      expect(cfg.config.config.splash?.iconPath, equals('assets/icon.png'));
    });

    test('splash with no icon and no fallback gets empty iconPath', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'splash': {'background': '#FFFFFF'},
      }) as DefaultConfig;
      expect(cfg.config.config.splash?.background, equals('#FFFFFF'));
      expect(cfg.config.config.splash?.iconPath, equals(''));
    });
  });

  group('parser — flavor-level overrides for scheme, appLink, devTeam', () {
    test('flavor scheme overrides global scheme', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'scheme': 'global-scheme',
        'flavors': {
          'dev': {'name': 'Dev', 'id': 'com.dev', 'scheme': 'dev-scheme'},
          'prod': {'name': 'Prod', 'id': 'com.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.android.scheme, equals('dev-scheme'));
    });

    test('flavor app_link overrides global app_link', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'app_link': 'global.example.com',
        'flavors': {
          'dev': {'name': 'Dev', 'id': 'com.dev', 'app_link': 'dev.example.com'},
          'prod': {'name': 'Prod', 'id': 'com.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.android.appLink, equals('dev.example.com'));
    });

    test('flavor ios_development_team overrides global', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'ios_development_team': 'GLOBALTEAM',
        'flavors': {
          'dev': {
            'name': 'Dev',
            'id': 'com.dev',
            'ios_development_team': 'DEVTEAM',
          },
          'prod': {'name': 'Prod', 'id': 'com.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.ios.developmentTeam, equals('DEVTEAM'));
    });
  });

  group('parser — macOS flavor-level devTeam and scheme resolution', () {
    test('flavor-level macos_development_team is used for macOS', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'flavors': {
          'dev': {
            'name': 'Dev',
            'id': 'com.dev',
            'macos_development_team': 'MACDEVTEAM',
          },
          'prod': {'name': 'Prod', 'id': 'com.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.macos.developmentTeam, equals('MACDEVTEAM'));
    });

    test('flavor ios_development_team is used for macOS when no macos_development_team', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'flavors': {
          'dev': {
            'name': 'Dev',
            'id': 'com.dev',
            'ios_development_team': 'IOSDEVTEAM',
          },
          'prod': {'name': 'Prod', 'id': 'com.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.macos.developmentTeam, equals('IOSDEVTEAM'));
    });

    test('flavor scheme is used for macOS scheme', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'scheme': 'global-scheme',
        'flavors': {
          'dev': {'name': 'Dev', 'id': 'com.dev', 'scheme': 'dev-scheme'},
          'prod': {'name': 'Prod', 'id': 'com.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.macos.scheme, equals('dev-scheme'));
    });

    test('flavor app_link is used for macOS appLink', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'app_link': 'global.example.com',
        'flavors': {
          'dev': {'name': 'Dev', 'id': 'com.dev', 'app_link': 'dev.example.com'},
          'prod': {'name': 'Prod', 'id': 'com.prod'},
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.macos.appLink, equals('dev.example.com'));
    });
  });

  group('parser — _parseFirebase', () {
    test('firebase as string creates FirebaseConfig with project id', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': 'my-project-id',
      }) as DefaultConfig;
      expect(cfg.config.config.firebase?.project, equals('my-project-id'));
      expect(cfg.config.config.firebase?.account, equals(''));
      expect(cfg.config.config.firebase?.webId, equals(''));
    });

    test('firebase as empty string returns null', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': '',
      }) as DefaultConfig;
      expect(cfg.config.config.firebase, isNull);
    });

    test('firebase as map with project field', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': {'project': 'my-project'},
      }) as DefaultConfig;
      expect(cfg.config.config.firebase?.project, equals('my-project'));
    });

    test('firebase as map falls back to project_id when project absent', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': {'project_id': 'my-project'},
      }) as DefaultConfig;
      expect(cfg.config.config.firebase?.project, equals('my-project'));
    });

    test('firebase map with empty project returns null', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': {'project': ''},
      }) as DefaultConfig;
      expect(cfg.config.config.firebase, isNull);
    });

    test('firebase map with account field sets account', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': {'project': 'my-project', 'account': 'user@example.com'},
      }) as DefaultConfig;
      expect(cfg.config.config.firebase?.account, equals('user@example.com'));
    });

    test('firebase map with web_id field sets webId', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': {'project': 'my-project', 'web_id': 'web-1234'},
      }) as DefaultConfig;
      expect(cfg.config.config.firebase?.webId, equals('web-1234'));
    });

    test('firebase map falls back to webId (camelCase) when web_id absent', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': {'project': 'my-project', 'webId': 'web-5678'},
      }) as DefaultConfig;
      expect(cfg.config.config.firebase?.webId, equals('web-5678'));
    });

    test('firebase_account at global level is used as account fallback', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase': 'my-project',
        'firebase_account': 'global@example.com',
      }) as DefaultConfig;
      expect(cfg.config.config.firebase?.account, equals('global@example.com'));
    });

    test('firebase_account at flavor level takes priority over global', () {
      final cfg = kConfigFromJson({
        'name': 'App',
        'id': 'com.example',
        'firebase_account': 'global@example.com',
        'flavors': {
          'dev': {
            'name': 'Dev',
            'id': 'com.dev',
            'firebase': 'dev-project',
            'firebase_account': 'dev@example.com',
          },
          'prod': {
            'name': 'Prod',
            'id': 'com.prod',
            'firebase': 'prod-project',
          },
        },
      }) as FlavoredConfig;
      final dev = cfg.flavors.firstWhere((f) => f.flavor == 'dev');
      expect(dev.config.firebase?.account, equals('dev@example.com'));
    });

    test('build_runner boolean true is parsed correctly', () {
      final cfg = kConfigFromJson({'build_runner': true});
      expect(cfg.buildRunner, isTrue);
    });
  });
}
