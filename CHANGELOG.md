# Changelog

All notable changes to this project will be documented in this file.

## 1.2.0

- Added macOS support: xcodegen-based project generation with per-flavor bundle IDs, app names, URL schemes, associated domains, development team, and icons.
- Added Windows support: generates `AppInfo.h`, patches `main.cpp`, `CMakeLists.txt`, and `Runner.rc` with per-flavor app names.
- Added Swift Package Manager (SPM) support for iOS and macOS: detected automatically via `ios/Package.swift` / `macos/Package.swift`. When SPM is active, Podfile updates and `pod install` are skipped, and the generated xcodegen `project.yml` includes the `FlutterGeneratedPluginSwiftPackage` local package reference.
- Generated `flavors.dart` now exposes `macos` and `windows` `PlatformFlavor` getters.
- Icon generation now supports `macos` and `windows` entries via `flutter_launcher_icons`.
- New `macos_development_team` YAML key (falls back to `ios_development_team`).
- Bundle ID resolution for macOS and Windows falls back through platform keys (macos → ios → android).

## 1.1.4

- Deep link scheme fix for iOS.

## 1.1.3

- Single flavor issue fixed.
- Documentation updated.

## 1.1.0

- Added `file` and `firebase` flags to `configure` command.

## 1.0.9

- Add native splash support.
- Added support for web-id (firebase)
- Accept flexible `firebase` configuration (string or map) with legacy `firebase_account` fallback.

## 1.0.8

- Multiple firebase account support added.

## 1.0.7

- Add explicit `generate` and `configure` subcommands. `generate` remains the default workflow when no subcommand is provided.
- Update `README.md` to document the new subcommands, flags, usage examples, and platform notes.

## 1.0.6

- Android groovy support added.

## 1.0.5

- Updated documentation.

## 1.0.3

- Initial release.
