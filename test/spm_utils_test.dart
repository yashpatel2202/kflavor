import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kflavor/src/utils/spm_utils.dart';

void main() {
  group('SPM detection', () {
    late Directory tmpDir;
    late Directory origCwd;

    setUp(() {
      origCwd = Directory.current;
      tmpDir = Directory.systemTemp.createTempSync('kflavor_spm_test_');
      Directory.current = tmpDir;
    });

    tearDown(() {
      Directory.current = origCwd;
      tmpDir.deleteSync(recursive: true);
    });

    group('iosUsesSPM', () {
      test('returns false when ios/Package.swift is absent', () {
        Directory('ios').createSync();
        expect(iosUsesSPM(), isFalse);
      });

      test('returns true when ios/Package.swift exists', () {
        Directory('ios').createSync(recursive: true);
        File('ios/Package.swift').writeAsStringSync('// swift-tools-version: 5.9');
        expect(iosUsesSPM(), isTrue);
      });

      test('returns false when ios/ directory is absent entirely', () {
        expect(iosUsesSPM(), isFalse);
      });
    });

    group('macosUsesSPM', () {
      test('returns false when macos/Package.swift is absent', () {
        Directory('macos').createSync();
        expect(macosUsesSPM(), isFalse);
      });

      test('returns true when macos/Package.swift exists', () {
        Directory('macos').createSync(recursive: true);
        File('macos/Package.swift').writeAsStringSync('// swift-tools-version: 5.9');
        expect(macosUsesSPM(), isTrue);
      });

      test('returns false when macos/ directory is absent entirely', () {
        expect(macosUsesSPM(), isFalse);
      });
    });

    test('ios and macos detection are independent', () {
      Directory('ios').createSync(recursive: true);
      Directory('macos').createSync(recursive: true);
      File('ios/Package.swift').writeAsStringSync('// swift-tools-version: 5.9');
      // macos/Package.swift intentionally absent

      expect(iosUsesSPM(), isTrue);
      expect(macosUsesSPM(), isFalse);
    });
  });
}
