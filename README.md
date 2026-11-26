# Stellia

Stellia is an interactive concert seating map for **Hẹn giữa những vì sao**, an individual Mobile Development midterm project. The planned mock venue has 200 positions across Standing, VIP, and Standard sections. The project uses Flutter and local data for a simulated booking experience.

Phase 1 contains a themed starter and a widget smoke test. The seating map and booking flow are scheduled in the [rubric and milestone plan](PROJECT_PLAN.md).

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

- `lib/main.dart` starts `StelliaApp`. `lib/app.dart` holds the Material app and its initial dark theme. `test/widget_test.dart` verifies that the entry point renders the concert title.
- `android/` and `web/` contain the two platform targets. The Flutter template’s `material_ui` is the only direct runtime package besides the Flutter SDK.
- The seating feature will use independent mock venue data, a shared `ChangeNotifier` for selection and filtering, and one `CustomPainter` for the venue. The planned world-to-view and inverse transforms, hit-testing, and repaint boundaries are documented in [PROJECT_PLAN.md](PROJECT_PLAN.md).
- The exam and approved V3 exports are local development references. Git ignores `references/`, local configuration, credentials, and build output. The app runs without the reference files.

## Demo video

Pending final Android verification and recording.

## AI usage log

On 2026-11-26, OpenAI Codex reviewed the exam and V3 exports, configured Flutter and the existing Android tools, and generated the Android and Web starter. Codex added the app root, smoke test, Git ignore rules, and rubric-mapped plan. The first combined installer command was rejected by the shell runner and succeeded in separate steps. The first APK build was interrupted by a Gradle daemon stop. A fresh daemon completed the retry, and the standard build command passed on a follow-up run. Student review is pending. See [AI_LOG.md](AI_LOG.md) for the environment details, verification, and limitations.
