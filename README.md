# Stellia

Stellia is an interactive concert seating map for **Hẹn giữa những vì sao**, an individual Mobile Development midterm project. The mock venue has 200 positions across Standing, VIP, and Standard sections. The project uses Flutter and local data for a simulated booking experience.

Phase 2 opens directly to the V3 seating map preview. Two sample VIP selections demonstrate the selected state and ticket summary. Interactive milestones are tracked in the [rubric and milestone plan](PROJECT_PLAN.md).

## Run locally

Use Flutter stable 3.50.1 (Dart 3.14.0), Chrome for web, and an Android SDK with API 36 for the Android build. Phase 1 uses Android Studio’s bundled JDK 25.0.3 with the generated Gradle 9.5.0 wrapper. Open a new PowerShell or restart VS Code after updating the user `Path`.

```powershell
flutter doctor -v
flutter pub get
flutter run -d chrome
```

On Android, launch an emulator if one is stopped. `Pixel_6` and `emulator-5554` are the AVD and device IDs on the Phase 1 machine. Use the IDs reported on your machine.

```powershell
flutter emulators
flutter emulators --launch Pixel_6
flutter devices
flutter run -d emulator-5554
```

```powershell
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

Phase 1 verification passed on Chrome 158 and the Pixel 6 emulator running Android 17 (API 37). Static analysis reported zero issues and the widget smoke test passed.

## Architecture

- `lib/main.dart` starts `StelliaApp`. `lib/app.dart` holds the Material app and its dark theme. `test/` covers the venue data and geometry and verifies that the map uses one painter.
- `android/` and `web/` contain the two platform targets. The Flutter template’s `material_ui` is the only direct runtime package besides the Flutter SDK.
- `lib/features/seating/` contains the screen, immutable venue data, and one `CustomPainter`. The painter caches section outlines, position marks, and laid-out labels. The planned coordinate transforms, hit-testing, and shared `ChangeNotifier` are documented in [PROJECT_PLAN.md](PROJECT_PLAN.md).
- The exam and approved V3 exports are local development references. Git ignores `references/`, local configuration, credentials, and build output. The app runs without the reference files.

## Demo video

Pending final Android verification and recording.

## AI usage log

On 2026-11-26, OpenAI Codex reviewed the exam and V3 exports, configured Flutter and the existing Android tools, and created and verified the starter. The first installer command succeeded after splitting it into separate steps. The first APK build succeeded on retry with a fresh Gradle daemon, and the standard command passed afterward. The student accepted Phase 1.

In Phase 2, Codex implemented the static venue, Canvas renderer, and tests. Codex removed two redundant imports reported by the analyzer and inspected the Chrome screenshot. Student review of Phase 2 is pending. See [AI_LOG.md](AI_LOG.md) for verification and limitations.
