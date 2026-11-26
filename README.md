# Stellia

Stellia is a Flutter concert seating map for **Hẹn giữa những vì sao**. One `CustomPainter` draws 200 mock positions across Standing, VIP, and Standard zones. The current preview shows all four position states with two sample VIP tickets.

## Run locally

Use Flutter stable 3.50.1 and Chrome for web, or Android Studio with Android SDK Platform 36 for Android.

```sh
flutter pub get
flutter run -d chrome
```

For Android, start an emulator or connect a device. Run `flutter devices`, then replace `DEVICE_ID` with the listed Android device ID.

```sh
flutter run -d DEVICE_ID
```

## Verify

```sh
flutter analyze
flutter test
flutter build apk --debug
```

The APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

## Source layout

- `lib/features/seating/data/` defines the deterministic venue, position IDs, availability, and world-space geometry.
- `lib/features/seating/map/` renders the venue from cached paths and labels. `seat_map_screen.dart` hosts the map and ticket preview.
- `test/` checks position counts, IDs, geometry, and the map screen. `android/` and `web/` contain the platform targets.

## AI usage

OpenAI Codex helped set up Flutter, build and test the venue preview, and review the result in Chrome. Codex resolved two redundant imports reported by the analyzer. The student accepted the verified starter.
