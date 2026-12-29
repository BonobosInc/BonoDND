# BonoDND

A comprehensive D&D (Dungeons & Dragons) companion application built with Flutter. This multi-platform app helps manage characters, campaigns, spells, weapons, and more for your tabletop gaming sessions.

## Features

- **Character Management**: Create and manage D&D characters with detailed profiles
- **Wiki Integration**: Built-in wiki parser for D&D content and reference materials
- **Spell Management**: Browse, search, and manage spells with a dedicated spell editing view
- **Inventory System**: Track character equipment, weapons, and items
- **Session Tracking**: Manage game sessions and campaign notes
- **Cross-Platform**: Supports Android, iOS, Windows, Linux, macOS, and Web
- **Localization**: Multi-language support (including German)
- **Dark/Light Mode**: Theme switching with persistent preferences
- **Auto-Updates**: Automatic update checking and installation
- **PDF Export**: Generate and share character sheets in PDF format

## Supported Platforms

- ✅ Android
- ✅ iOS
- ✅ Windows (MSIX package available)
- ✅ Linux
- ✅ macOS
- ✅ Web

## Getting Started

### Prerequisites

- Flutter SDK ^3.50.3
- For desktop platforms: Platform-specific build tools
- For Android: Android Studio and SDK
- For iOS/macOS: Xcode

### Installation

1. Clone the repository:
```bash
git clone https://github.com/BonobosInc/BonoDND.git
cd BonoDND
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
# For desktop
flutter run -d windows
flutter run -d linux
flutter run -d macos

# For mobile
flutter run -d android --flavor sideload
flutter run -d ios

# For web
flutter run -d chrome
```

### Building for Production

#### Android
The Android project has two flavors: `play` (AAB for Google Play; in-app update checks disabled)
and `sideload` (APK with the built-in APK updater and `REQUEST_INSTALL_PACKAGES` permission).

```bash
# Sideloaded APK with in-app updater
flutter build apk --release --flavor sideload

# Google Play app bundle (in-app updates disabled)
flutter build appbundle --release --flavor play --dart-define=CHECK_UPDATES=false
```

#### Windows
```bash
flutter build windows --release
# or create MSIX package
flutter pub run msix:create
```

#### iOS
```bash
flutter build ios --release
```

#### Linux
Install the build prerequisites on Ubuntu/Debian:
```bash
sudo apt-get update
sudo apt-get install -y ninja-build libgtk-3-dev libsecret-1-dev libsqlite3-0 liblzma-dev libglu1-mesa curl wget zip cmake clang lld pkg-config file
```

Then build:
```bash
flutter build linux --release
```

#### Web
```bash
flutter build web --release
```

## Project Structure

```
lib/
├── main.dart                 # Application entry point
├── classes/                  # Core data models and business logic
│   ├── profile_manager.dart
│   └── wiki_parser.dart
├── configs/                  # Configuration files
│   ├── colours.dart
│   └── auto_updater.dart
├── views/                    # UI screens and views
│   ├── character/           # Character-related views
│   ├── session/             # Session management
│   ├── wiki/                # Wiki browser
│   ├── spell_view.dart
│   ├── weapon_view.dart
│   └── settings_view.dart
└── l10n/                    # Localization files
```

## Key Dependencies

- **sqflite**: Local database management
- **file_picker**: File selection and import
- **xml**: XML parsing for wiki content
- **shared_preferences**: Persistent app settings
- **syncfusion_flutter_pdf**: PDF generation
- **share_plus**: Content sharing functionality
- **image_picker**: Character image management
- **material_design_icons_flutter**: Extended icon set

## Configuration

### Foundry VTT Integration
The Foundry VTT integration (`Join Foundry VTT` in the Session Lobby) is hidden by default. It is controlled by the compile-time `ENABLE_FOUNDRY_VTT` flag in `lib/configs/feature_flags.dart`.

To enable it, pass `--dart-define=ENABLE_FOUNDRY_VTT=true` when running or building the app:

```bash
flutter run -d windows --dart-define=ENABLE_FOUNDRY_VTT=true
flutter build windows --release --dart-define=ENABLE_FOUNDRY_VTT=true
```

The same flag works with the other platform run/build commands above. Omit it (or set it to `false`) to keep the integration hidden.

### App Icons
The app uses `flutter_launcher_icons` for icon generation. Update `flutter_launcher_icons.yaml` to customize app icons.

### Localization
The app supports multiple languages. Translation files are located in `lib/l10n/`. To add a new language, create a new ARB file and rebuild.

## Database

The app uses SQLite for local data storage, managing:
- Character profiles
- Campaign data
- Custom spells and items
- Session notes

Bulk backup/restore and optional Google Drive / OneDrive mirroring are described in
[docs/cloud-backup.md](docs/cloud-backup.md).

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

See [docs/FUTURE_IMPROVEMENTS.md](docs/FUTURE_IMPROVEMENTS.md) for planned and potential follow-up improvements.

## License

BonoDND is licensed under the GNU Affero General Public License v3.0
(AGPL-3.0), starting with the source tree after version 4.16.1. Versions
4.12.1 through 4.16.1 were released under the Apache License 2.0.
See [LICENSE](LICENSE), [NOTICE](NOTICE) and [LICENSING.md](LICENSING.md) for
details on the license history and third-party assets (for example
`assets/icons/LICENSE` and `assets/fonts/OFL-*.txt`).

## Version

Current version: 4.16.1

## Acknowledgments

Built with Flutter and the amazing Flutter community packages.
