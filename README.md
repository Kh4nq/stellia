# Stellia

Stellia is a Flutter concert seating map for **Hẹn giữa những vì sao**. One `CustomPainter` draws 200 positions across Orbit (Standing), Lunar (VIP), and Star (Standard). Filter by category, drag to pan, and pinch or use the mouse wheel to zoom. Tap, hover, or long-press a position for details.

Open the ticket sheet to locate, remove, or book selected positions. Landscape shows the selected tickets beside the map. **Vé của tôi** shows simulated reservations saved on the current device or browser origin. Reset View keeps the selected tickets.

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
- `lib/features/seating/map/` handles camera gestures and caches the architectural drawing and seat shapes. Drawing and hit-testing share the same transform. `viewport = origin + world × scale` and `world = (viewport − origin) ÷ scale`, where scale combines the initial fit and user zoom.
- `lib/design/` provides shared Stellia styling. Be Vietnam Pro and Cormorant Garamond are bundled with their licenses under `assets/fonts/`.
- `SeatSelectionController` owns selected IDs, ticket totals, and effective availability. `lib/features/booking/` stores versioned JSON with `shared_preferences` and restores local bookings when the app starts.
- `test/` covers venue data, transforms, gestures, filtering, ticket-sheet behavior, and booking persistence.

## AI usage

OpenAI Codex assisted with setup, the Canvas venue and gestures, and the functional ticket and booking flow. For Phase 5A, Codex implemented the arena artwork and responsive ticket panels and corrected a locator layout error found by the rotation test. The student manually accepted the Phase 3 map interactions.
