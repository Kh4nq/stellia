# Stellia

Stellia is a Flutter ticketing app for **Hẹn giữa những vì sao**, a fictional concert on December 19, 2026 at 19:00 in TP. Hồ Chí Minh. Home introduces the event, connects the artist gallery to booking, and opens **Vé của tôi**. The campaign and gallery illustrations are documented in [ARTWORK.md](ARTWORK.md).

One `CustomPainter` renders a U-shaped arena with 162 interactive objects and a capacity of 320. Select Orbit quantities or numbered Lunar and Star seats. Drag to pan, pinch or scroll to zoom, and hover or long-press for details. The cart and filter follow the booking session across Home, Lineup and Arena. Simulated bookings are saved on the device or browser origin.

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
flutter build web
flutter build apk --debug
```

The APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

## Source layout

- `lib/features/seating/data/` defines the venue, stable numbered seat IDs, Orbit inventory and category metadata.
- `lib/features/event/` defines event metadata, launch motion, Home, Lineup and navigation into the shared booking session.
- `lib/features/seating/map/` caches the architectural drawing and seat shapes. Hit-testing applies the inverse camera transform to the same rotated seat shapes and zone paths used for drawing.
- `lib/features/booking/` validates mixed bookings and stores versioned JSON with `shared_preferences`. It reads legacy assigned Standing purchases as zone quantities and writes the new format on the next successful checkout.
- `lib/design/` contains shared visual tokens. The licensed Be Vietnam Pro and Cormorant Garamond fonts are in `assets/fonts/`.

## AI usage

OpenAI Codex assisted with environment setup, Canvas geometry and interactions, local booking and migration, event navigation, responsive layouts, and testing. OpenAI ImageGen produced the original event artwork. The student manually accepted the Phase 3 map interactions.
