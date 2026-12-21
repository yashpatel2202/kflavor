# Changelog

All notable changes to this project will be documented in this file.

## 1.2.0

- Web support:
  - Per-flavor page title, description, PWA manifest (`name`, `short_name`, `description`, `theme_color`,
    `background_color`), favicon, PWA icons and splash, set with an optional `web` block and `icon.web`.
  - Each flavor's web files are saved to `kflavor/web/<flavor>/`; switch with `dart run kflavor web --flavor <flavor>`.
  - Generated `KFlavor` reads the flavor from `--dart-define=FLAVOR=<flavor>` on web (where `--flavor` is not
    supported) and exposes `KFlavor.web` values.
  - VS Code (Chrome launch configs plus `kflavor: web <flavor>` tasks) and Android Studio `<flavor> (web)` run
    configurations.
  - Android/iOS splash generation no longer touches `web/`.
  - Logs when web files are generated from `kflavor/web/base/`, and warns when edits in `web/` are overwritten.
- Names and other values containing quotes, `$` or `\` no longer break the generated `flavors.dart` or Android
  Gradle files, and values containing `: ` or ` #` no longer break the iOS project spec.
- `--file` passed after a subcommand (`kflavor configure --file x.yaml`) is now honoured.
- Updated dependencies to their latest versions: `xml` 7, `yaml` 3.1.4 and `flutter_native_splash` 2.4.8.
  `build_runner` keeps a wide range (`^2.10.5`) so apps using `injectable_generator` 3 still resolve.
- Requires Dart 3.11 or newer (needed by `xml` 7).
- Projects using kflavor can now depend on packages that need `xml` 7, such as `pdf` 3.13+.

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
