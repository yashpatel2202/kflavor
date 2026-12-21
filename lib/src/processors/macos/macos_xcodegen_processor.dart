import 'dart:io';

import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/processors/macos/macos_entitlement_processor.dart';
import 'package:kflavor/src/processors/macos/macos_info_plist_processor.dart';
import 'package:kflavor/src/processors/macos/macos_podfile_processor.dart';
import 'package:kflavor/src/utils/spm_utils.dart';
import 'package:kflavor/src/utils/string_utils.dart';
import 'package:kflavor/src/utils/terminal_utils.dart';

/// Create or update the macOS Xcode project using `xcodegen` based on [config].
///
/// Generates `macos/project.yml`, runs `xcodegen generate`, and updates the
/// Podfile, entitlements, and Info.plist. No-op when `macos/` doesn't exist or
/// when not running on macOS.
Future<void> createMacOSXCodeProject(KConfig config) async {
  if (!Directory('macos').existsSync()) return;

  await _verifyXCodeGen();

  final useSPM = macosUsesSPM();
  final debugEntitlement = _readFile('macos/Runner/DebugProfile.entitlements');
  final releaseEntitlement = _readFile('macos/Runner/Release.entitlements');

  final file = File('macos/project.yml');
  file.writeAsStringSync(_getContent(config, useSPM));

  await runInTerminal('cd macos && xcodegen generate');

  if (debugEntitlement != null) {
    File('macos/Runner/DebugProfile.entitlements').writeAsStringSync(debugEntitlement);
  }
  if (releaseEntitlement != null) {
    File('macos/Runner/Release.entitlements').writeAsStringSync(releaseEntitlement);
  }

  file.deleteSync();

  if (!useSPM) updateMacOSPodFile(config);
  updateMacOSEntitlements(config);
  updateMacOSInfoPlist(config);
}

String? _readFile(String path) {
  final f = File(path);
  return f.existsSync() ? f.readAsStringSync() : null;
}

Future<void> _verifyXCodeGen() async {
  if (await commandExists('xcodegen')) return;
  await runInTerminal('brew install xcodegen');
}

// ── config / configFiles lines ────────────────────────────────────────────────

String _debugConfigLine(FlavorConfig c) {
  final f = c.flavor;
  return '  Debug${f.hasValue ? '-$f' : ''}: debug';
}

String _profileConfigLine(FlavorConfig c) {
  final f = c.flavor;
  return '  Profile${f.hasValue ? '-$f' : ''}: release';
}

String _releaseConfigLine(FlavorConfig c) {
  final f = c.flavor;
  return '  Release${f.hasValue ? '-$f' : ''}: release';
}

String _getConfigLines(KConfig config) => '''
${config.mapper(map: _debugConfigLine, join: '\n')}

${config.mapper(map: _profileConfigLine, join: '\n')}

${config.mapper(map: _releaseConfigLine, join: '\n')}''';

String _debugConfigFileLine(FlavorConfig c) {
  final f = c.flavor;
  return '  Debug${f.hasValue ? '-$f' : ''}: Flutter/Flutter-Debug.xcconfig';
}

String _profileConfigFileLine(FlavorConfig c) {
  final f = c.flavor;
  return '  Profile${f.hasValue ? '-$f' : ''}: Flutter/Flutter-Release.xcconfig';
}

String _releaseConfigFileLine(FlavorConfig c) {
  final f = c.flavor;
  return '  Release${f.hasValue ? '-$f' : ''}: Flutter/Flutter-Release.xcconfig';
}

String _getConfigFileLines(KConfig config) => '''
${config.mapper(map: _debugConfigFileLine, join: '\n')}

${config.mapper(map: _profileConfigFileLine, join: '\n')}

${config.mapper(map: _releaseConfigFileLine, join: '\n')}''';

// ── per-flavor target build-setting lines ─────────────────────────────────────

String _deepLinkLine(String scheme) =>
    scheme.hasValue ? '\n          APP_URL_SCHEME: $scheme' : '';

String _appLinkLine(String appLink) =>
    appLink.hasValue ? '\n          APP_ASSOCIATED_DOMAIN: $appLink' : '';

String _devTeamLine(String devTeam) => devTeam.hasValue
    ? '\n          DEVELOPMENT_TEAM: $devTeam\n          CODE_SIGN_STYLE: Automatic'
    : '';

String _targetLine(
  String type,
  String bundleId,
  String appName,
  String flavor,
  String scheme,
  String appLink,
  String devTeam,
) {
  final entitlements = type == 'Release'
      ? 'Runner/Release.entitlements'
      : 'Runner/DebugProfile.entitlements';
  return '''        $type${flavor.hasValue ? '-$flavor' : ''}:
          PRODUCT_BUNDLE_IDENTIFIER: $bundleId
          APP_NAME: $appName
          CODE_SIGN_ENTITLEMENTS: $entitlements${_deepLinkLine(scheme)}${_appLinkLine(appLink)}${_devTeamLine(devTeam)}''';
}

String _flavorTargetLines(FlavorConfig c) {
  final flavor = c.flavor;
  final bundle = c.config.macos.bundleId;
  final name = c.config.macos.name;
  final scheme = c.config.macos.scheme;
  final appLink = c.config.macos.appLink;
  final devTeam = c.config.macos.developmentTeam;

  return '''
${_targetLine('Debug', bundle, name, flavor, scheme, appLink, devTeam)}

${_targetLine('Profile', bundle, name, flavor, scheme, appLink, devTeam)}

${_targetLine('Release', bundle, name, flavor, scheme, appLink, devTeam)}
''';
}

String _getTargetLines(KConfig config) =>
    config.mapper(map: _flavorTargetLines, join: '\n');

// ── scheme lines ──────────────────────────────────────────────────────────────

String _flavorSchemeLines(FlavorConfig c) {
  final f = c.flavor;
  return '''  ${f.hasValue ? f : 'Runner'}:
    build:
      targets:
        Runner: all
    run:
      config: Debug${f.hasValue ? '-$f' : ''}
    profile:
      config: Profile${f.hasValue ? '-$f' : ''}
    archive:
      config: Release${f.hasValue ? '-$f' : ''}''';
}

String _getSchemeLines(KConfig config) =>
    config.mapper(map: _flavorSchemeLines, join: '\n\n');

// ── SPM helpers ───────────────────────────────────────────────────────────────

const _flutterSPMPackage = 'FlutterGeneratedPluginSwiftPackage';

String _getSPMPackagesSection() => '''
packages:
  $_flutterSPMPackage:
    path: "."
''';

String _getSPMDependency() => '''
    dependencies:
      - package: $_flutterSPMPackage
''';

// ── full project.yml ──────────────────────────────────────────────────────────

String _getContent(KConfig config, bool useSPM) => '''name: Runner

options:
  createIntermediateGroups: true
  groupSortPosition: top
  generateEmptyDirectories: true

configs:
${_getConfigLines(config)}

configFiles:
${_getConfigFileLines(config)}
${useSPM ? _getSPMPackagesSection() : ''}
targets:
  Runner:
    type: application
    platform: macOS
${useSPM ? _getSPMDependency() : ''}    sources:
      - path: Runner
      - path: Flutter/Flutter-Debug.xcconfig
        buildPhase: none
      - path: Flutter/Flutter-Release.xcconfig
        buildPhase: none
    settings:
      base:
        INFOPLIST_FILE: Runner/Info.plist
        FRAMEWORK_SEARCH_PATHS: \$(inherited) \$(PROJECT_DIR)/Flutter/ephemeral
        LIBRARY_SEARCH_PATHS: \$(inherited) \$(PROJECT_DIR)/Flutter/ephemeral

      configs:
${_getTargetLines(config)}
    preBuildScripts:
      - name: "Run Script"
        script: |
          /bin/sh "\$FLUTTER_ROOT/packages/flutter_tools/bin/xcode_backend.sh" build
      - name: Firebase config switch
        script: |
          set -e

          DEST="Runner/GoogleService-Info.plist"
          CONFIG_DIR="Configs"

          FLAVOR=\$(echo "\$CONFIGURATION" | tr '[:upper:]' '[:lower:]' | sed 's/.*-//')

          SRC=""

          if [ -f "\$CONFIG_DIR/\$FLAVOR/GoogleService-Info.plist" ]; then
            SRC="\$CONFIG_DIR/\$FLAVOR/GoogleService-Info.plist"
          elif [ -f "\$CONFIG_DIR/GoogleService-Info.plist" ]; then
            SRC="\$CONFIG_DIR/GoogleService-Info.plist"
          fi

          if [ -n "\$SRC" ]; then
            cp "\$SRC" "\$DEST"
          fi
    postBuildScripts:
      - name: "Thin Binary"
        script: |
          /bin/sh "\$FLUTTER_ROOT/packages/flutter_tools/bin/xcode_backend.sh" embed_and_thin

  RunnerTests:
    type: bundle.unit-test
    platform: macOS
    sources:
      - path: RunnerTests
    dependencies:
      - target: Runner

schemes:
${_getSchemeLines(config)}''';
