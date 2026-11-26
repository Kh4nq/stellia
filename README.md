# Stellia

Stellia is a Flutter concert seating map for **Hẹn giữa những vì sao**. One `CustomPainter` draws 200 mock positions across Standing, VIP, and Standard zones. Drag to pan, pinch or use the mouse wheel to zoom, and tap available positions to update the ticket summary. Reset View keeps the selected tickets.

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
- `lib/features/seating/map/` handles camera gestures and draws the venue from cached shapes. Drawing and hit-testing share the same transform. `viewport = origin + world × scale` and `world = (viewport − origin) ÷ scale`, where scale combines the initial fit and user zoom.
- `SeatSelectionController` owns selected IDs and ticket totals. `test/` covers venue data, transforms, hit-testing, and the screen's gesture and selection flow.

## AI usage

OpenAI Codex helped set up Flutter, build the venue, and implement and test camera gestures, hit-testing, and selection. Codex corrected analyzer findings during verification. The student accepted the verified starter.
