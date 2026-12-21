import 'dart:io';

import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/utils/string_utils.dart';

void updateMacOSPodFile(KConfig config) {
  final podfile = File('macos/Podfile');
  if (!podfile.existsSync()) return;

  final content = podfile.readAsStringSync();

  final projectRegex = RegExp(
    r"project\s+'Runner'\s*,\s*\{[\s\S]*?\}",
    multiLine: true,
  );

  if (!projectRegex.hasMatch(content)) return;

  final updated = content.replaceFirst(projectRegex, _buildProjectBlock(config));
  podfile.writeAsStringSync(updated);
}

String _buildProjectBlock(KConfig config) {
  return '''project 'Runner', {
${config.mapper(map: _typeLine, join: '\n\n')}
}''';
}

String _typeLine(FlavorConfig config) {
  final flavor = config.flavor;
  return '''
  'Debug${flavor.hasValue ? '-$flavor' : ''}' => :debug,
  'Profile${flavor.hasValue ? '-$flavor' : ''}' => :release,
  'Release${flavor.hasValue ? '-$flavor' : ''}' => :release,''';
}
