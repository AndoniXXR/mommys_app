# Mommys Place

An unofficial client application for e621/e926 built with Flutter.

![App Icon](toriel.png)

---

## Table of Contents

- [Features](#features)
- [Installation](#installation)
- [Project Structure](#project-structure)
- [Architecture](#architecture)
- [API Documentation](#api-documentation)
- [Localization](#localization)
- [Building](#building)
- [Dependencies](#dependencies)
- [Contributing](#contributing)
- [License](#license)

---

## Features

### Core Features

- [x] Browse posts with infinite scroll pagination
- [x] Search posts by tags with autocomplete suggestions
- [x] View post details with full media support (images, GIFs, videos)
- [x] Fullscreen media viewer with zoom capability
- [x] Download posts with customizable filename templates
- [x] Multi-select posts for bulk downloading
- [x] Favorites management
- [x] Voting system (upvote/downvote)
- [x] Comments viewing and posting
- [x] User authentication via API key

### Browse Features

- [x] Browse Tags - Search and explore tags
- [x] Browse Pools - View post collections/series
- [x] Browse Artists - Discover artists
- [x] Browse Sets - User-created post sets
- [x] Browse Wiki - Documentation and tag definitions
- [x] Browse Comments - Recent comments

### Post Features

- [x] Post relationships (parent/children posts)
- [x] Pool navigation
- [x] Tag categories with color coding
- [x] Post editing (tags, sources, parent, rating, description)
- [x] Notes overlay
- [x] Share functionality
- [x] Source links

### Customization

- [x] Grid customization (columns, aspect ratio, statistics display)
- [x] Theme support (light/dark/system)
- [x] Multiple languages (English, Spanish, German, French)
- [x] Thumbnail quality settings
- [x] Custom download paths and filename templates
- [x] Blacklist management
- [x] Content rating filters (Safe/Questionable/Explicit)

### Security

- [x] PIN lock on app launch
- [x] Biometric authentication
- [x] Hide app in task switcher
- [x] App disguise mode

### Additional Features

- [x] Saved searches
- [x] Search history
- [x] Followed tags with notifications
- [x] Download queue management
- [x] Proxy support
- [x] Optional ads support

---

## Installation

### Prerequisites

- Flutter SDK ^3.10.4
- Android Studio / VS Code
- Android device or emulator (API 21+)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/AndoniXXR/mommys_app.git
cd mommys_app
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

### Building APK

```bash
flutter build apk --release
```

The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`

---

## Project Structure

```
lib/
|-- main.dart                 # App entry point
|-- models/
|   |-- post.dart             # Post data model
|   |-- pool.dart             # Pool data model
|   |-- tag.dart              # Tag data model
|   |-- comment.dart          # Comment data model
|   |-- user.dart             # User data model
|-- services/
|   |-- api_service.dart      # API communication
|   |-- storage_service.dart  # Local storage management
|   |-- filter_service.dart   # Post filtering logic
|   |-- search_tags_service.dart # Search history and suggestions
|   |-- grid_customization_service.dart # Grid settings
|   |-- localization_service.dart # i18n support
|   |-- privacy_service.dart  # Security features
|   |-- proxy_service.dart    # Proxy configuration
|   |-- backup_service.dart   # Data export/import
|   |-- ads_service.dart      # Optional ads
|-- providers/
|   |-- settings_provider.dart    # App settings state
|   |-- language_provider.dart    # Language state
|-- views/
|   |-- home_view.dart            # Main grid view
|   |-- post_grid_page.dart       # Paginated post grid
|   |-- post_detail_view.dart     # Post detail with swipe
|   |-- single_post_view.dart     # Individual post view
|   |-- fullscreen_media_view.dart # Fullscreen viewer
|   |-- settings_view.dart        # Settings screen
|   |-- login_view.dart           # Authentication
|   |-- user_profile_view.dart    # User profile
|   |-- pool_view.dart            # Pool posts view
|   |-- saved_searches_view.dart  # Saved searches
|   |-- edit_post_view.dart       # Post editing
|   |-- notes_view.dart           # Post notes
|   |-- browse/                   # Browse features
|   |   |-- browse_tags_view.dart
|   |   |-- browse_pools_view.dart
|   |   |-- browse_artists_view.dart
|   |   |-- browse_sets_view.dart
|   |   |-- browse_wiki_view.dart
|   |   |-- browse_comments_view.dart
|   |-- about/                    # About screens
|   |-- downloads/                # Download management
|   |-- followed/                 # Followed tags
|-- utils/
|   |-- constants.dart            # App constants
assets/
|-- i18n/
|   |-- en.json                   # English translations
|   |-- es.json                   # Spanish translations
|   |-- de.json                   # German translations
|   |-- fr.json                   # French translations
|-- icon.png                      # App icon
```

---

## Architecture

The app follows a simple architecture with separation of concerns:

### Models
Data classes representing API responses and local data structures.

### Services
Singleton services handling specific functionality:
- `ApiService`: HTTP communication with e621/e926 API
- `StorageService`: SharedPreferences and file system operations
- `FilterService`: Post filtering and sorting logic
- `SearchTagsService`: Tag autocomplete and search history
- `GridCustomizationService`: Grid display settings

### Providers
ChangeNotifier classes for reactive state management:
- `SettingsProvider`: Global app settings
- `LanguageProvider`: Localization state

### Views
Flutter widgets organized by feature. Each view is self-contained with its own state management.

---

## API Documentation

The app uses the e621/e926 API. See the following documentation files:
- [e621 API Documentation](e621-api-documentation.md)
- [e926 API Documentation](e926-api-documentation.md)

### Authentication

The app uses HTTP Basic Auth with username and API key:
```
Authorization: Basic base64(username:api_key)
```

### Rate Limiting

The API has rate limits. The app implements:
- Debounced search suggestions
- Cached tag suggestions
- Request throttling

---

## Localization

The app supports multiple languages through JSON translation files in `assets/i18n/`.

### Supported Languages

| Language | Code | File |
|----------|------|------|
| English  | en   | en.json |
| Spanish  | es   | es.json |
| German   | de   | de.json |
| French   | fr   | fr.json |

### Adding a New Language

1. Create a new JSON file in `assets/i18n/` (e.g., `ja.json`)
2. Copy the structure from `en.json`
3. Translate all values
4. Add the language option in settings

---

## Building

### Debug Build

```bash
flutter run -d <device_id>
```

### Release Build

```bash
flutter build apk --release
```

### Generate App Icons

```bash
dart run flutter_launcher_icons
```

### Clean Build

```bash
flutter clean
flutter pub get
flutter build apk --release
```

---

## Dependencies

| Package | Purpose |
|---------|---------|
| http | HTTP requests |
| shared_preferences | Local storage |
| video_player | Video playback |
| chewie | Video player UI |
| fvp | Hardware video acceleration |
| flutter_downloader | Background downloads |
| permission_handler | Runtime permissions |
| path_provider | File system paths |
| device_info_plus | Device information |
| local_auth | Biometric authentication |
| share_plus | Share functionality |
| url_launcher | Open URLs |
| file_picker | File selection |
| flutter_markdown | Markdown rendering |
| webview_flutter | Web content |

---

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

---

## License

This project is for personal use. All content accessed through the app is subject to the terms of service of e621.net and e926.net.

---

## Disclaimer

This is an unofficial client application. It is not affiliated with, endorsed by, or connected to e621.net or e926.net in any way. Use at your own risk.
