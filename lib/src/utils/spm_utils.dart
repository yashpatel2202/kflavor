import 'dart:io';

/// Returns true when `ios/Package.swift` exists, indicating the project uses
/// Swift Package Manager for iOS dependencies instead of CocoaPods.
///
/// Flutter generates this file automatically when the flutter-config option
/// `enable-swift-package-manager` is set.
bool iosUsesSPM() => File('ios/Package.swift').existsSync();

/// Returns true when `macos/Package.swift` exists, indicating the project uses
/// Swift Package Manager for macOS dependencies instead of CocoaPods.
bool macosUsesSPM() => File('macos/Package.swift').existsSync();
