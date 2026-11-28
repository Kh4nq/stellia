# Stellia

Stellia is a Flutter ticketing app for **Hẹn giữa những vì sao**. One `CustomPainter` renders a U-shaped arena with 162 interactive objects and a capacity of 320. Choose a quantity in either Orbit standing zone or select a numbered seat on the raised Lunar VIP decks and curved Star grandstands.

Filter by category for prices and benefits. Drag to pan, pinch or scroll to zoom, and hover or long-press for details. The cart supports editing, removing and locating both ticket types. **Vé của tôi** shows simulated bookings saved on the device or browser origin. Reset View preserves the cart.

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
- `lib/features/seating/map/` caches the architectural drawing and seat shapes. Hit-testing applies the inverse camera transform to the same rotated seat shapes and zone paths used for drawing.
- `lib/features/booking/` validates mixed bookings and stores versioned JSON with `shared_preferences`. It reads legacy assigned Standing purchases as zone quantities and writes the new format on the next successful checkout.
- `lib/design/` contains shared visual tokens. The licensed Be Vietnam Pro and Cormorant Garamond fonts are in `assets/fonts/`.

## AI usage

OpenAI Codex assisted with setup, Canvas geometry and gestures, ticket interactions, local persistence, and regression testing. For Phase 5A, Codex implemented the layered arena artwork, general admission, legacy booking migration and responsive ticket controls. The student manually accepted the Phase 3 map interactions.
