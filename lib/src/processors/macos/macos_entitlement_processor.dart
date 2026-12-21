import 'dart:io';

import 'package:kflavor/src/model/config.dart';
import 'package:kflavor/src/utils/string_utils.dart';
import 'package:xml/xml.dart';

/// Updates both macOS entitlement files with associated-domain entries when
/// [config] has macOS app links configured.
void updateMacOSEntitlements(KConfig config) {
  _updateFile(
    'macos/Runner/DebugProfile.entitlements',
    config.hasMacOSAppLink ? '\$(APP_ASSOCIATED_DOMAIN)' : '',
  );
  _updateFile(
    'macos/Runner/Release.entitlements',
    config.hasMacOSAppLink ? '\$(APP_ASSOCIATED_DOMAIN)' : '',
  );
}

void _updateFile(String path, String appLink) {
  final file = File(path);
  if (!file.existsSync()) return;

  String content = file.readAsStringSync();
  content = _setAppLink(content, appLink);

  try {
    final document = XmlDocument.parse(content);
    content = document.toXmlString(pretty: true, indent: '\t');
  } catch (_) {}

  file.writeAsStringSync(content);
}

String _setAppLink(String content, String appLink) {
  final keyRegex = RegExp(
    r'<key>com\.apple\.developer\.associated-domains</key>\s*<array>.*?</array>\s*',
    dotAll: true,
  );

  if (!appLink.hasValue) {
    return content.replaceFirst(keyRegex, '');
  }

  final block = '''
<key>com.apple.developer.associated-domains</key>
<array>
    <string>applinks:$appLink</string>
    <string>webcredentials:$appLink</string>
</array>''';

  if (keyRegex.hasMatch(content)) {
    return content.replaceFirst(keyRegex, block);
  } else {
    return content.contains('</dict>')
        ? content.replaceFirst('</dict>', '$block\n</dict>')
        : content.contains('<dict/>')
            ? content.replaceFirst('<dict/>', '<dict>\n$block\n</dict>')
            : content;
  }
}
