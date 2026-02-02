# Habit Tracker

A personal habit tracking app built with Flutter, focused on long-term daily use.

## Highlights

- ✅ Daily habit tracking (yes/no or numeric)
- ✅ Daily, weekly, and monthly history views
- ✅ 100% offline
- ✅ Simple and fast UI


## Tech Stack

- **Flutter** (latest stable)
- **Dart**
- **Riverpod** - State management
- **Hive** - Local database
- **Material 3** - Design system

## Features

### Implemented MVP

- ✅ Create, edit, and delete habits
- ✅ Two habit types: yes/no or numeric
- ✅ Mark habits as completed for a day
- ✅ Home screen with today's habits
- ✅ Monthly history screen

## Architecture

The project follows a feature-based architecture with clear separation:

```
lib/
├── core/              # Shared functionality
│   ├── database/      # Hive configuration
│   └── utils/         # Utilities (DateUtils, etc.)
└── features/
    └── habits/        # Habits feature
        ├── domain/    # Domain models
        ├── data/      # Repositories and entities
        └── presentation/  # UI and providers
```

## How to run

1. Install dependencies:
```bash
flutter pub get
```

2. Generate Hive files:
```bash
flutter pub run build_runner build
```

3. Run the app:
```bash
flutter run
```

## Build for mobile (Android)

1. Generate a release APK:
```bash
flutter build apk --release
```

2. Install the APK on your device:
- The APK is created at `build/app/outputs/flutter-apk/app-release.apk`
- Copy it to your phone and install it (you may need to allow unknown sources)

## Build for mobile (Android App Bundle)

If you want to publish on the Play Store, build an App Bundle:
```bash
flutter build appbundle --release
```

The bundle is generated at `build/app/outputs/bundle/release/app-release.aab`.

## Development Notes

- **Normalized dates**: The app uses `yyyy-MM-dd` for consistent daily tracking
- **Offline-first**: All data is stored locally using Hive
- **Reactive state**: Riverpod manages state reactively and efficiently

## Disclaimer

This project was created for personal use and to explore Cursor's features. The code still needs some cleanup.
