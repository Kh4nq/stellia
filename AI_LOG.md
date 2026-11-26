# AI usage log

## 2026-11-26 · Phase 1 environment and project initialization

- **Agent** — OpenAI Codex.
- **Assigned work** — Review the exam and approved V3 references, configure Flutter and the existing Android toolchain, create and verify an Android and Web starter, and document the architecture and rubric milestones.
- **Reference review** — Read and rendered all five exam pages. Reviewed 22 design exports and four performer photos. Used the local V3 exports because Figma MCP access was rate-limited. The V3 layout, section counts, filter states, and portrait and landscape ticket views informed `PROJECT_PLAN.md`.
- **Environment work** — Found Android Studio, its bundled JDK and Android SDK, Chrome, and the already running Pixel 6 AVD. Installed the official Flutter 3.50.1 stable Windows x64 archive after verifying its SHA-256 against the Flutter release manifest. Configured the user-level `Path`, `ANDROID_HOME`, `JAVA_HOME`, and `CHROME_EXECUTABLE` and set Flutter’s SDK and JDK paths.
- **Files generated or edited** — Created Android and Web targets with Flutter’s empty template. Added the Stellia app root and smoke test, set the platform display names and Web orientation, and wrote the plan, README, AI log, and ignore rules. Compared the post-generation SHA-256 hashes with the original manifest for all 27 local references.
- **Errors and recovery** — The shell runner rejected the first combined installation command. Separate download, checksum, and extraction commands completed the installation. The first formatter pass warned that the lint package was unresolved. `flutter pub get` resolved it and the formatter recheck passed. The first Chrome screenshot timed out while the renderer started. The retry captured the concert title. The initial APK build stopped after the reused Gradle daemon received a stop command. A single-use daemon with two workers completed the retry. A subsequent standard `flutter build apk --debug` also passed without the temporary options. The first emulator session disconnected after APK installation, so Codex relaunched the existing Pixel 6 AVD as a standalone headless emulator.
- **Verification** — `flutter doctor -v` passed the Android and Chrome checks and reported all Android licenses accepted. Its sole warning concerned Visual Studio for native Windows desktop builds. `flutter devices` listed Chrome and the Android 17 API 37 emulator at `emulator-5554`. `flutter emulators` listed the `Pixel_6` AVD. `dart format` reported zero changes, `flutter analyze` reported zero issues, and `flutter test` passed the one smoke test. `flutter run -d chrome` rendered the concert title in headless Chrome. `flutter build apk --debug` produced the APK, which installed and launched successfully after restarting the emulator. Screenshots confirmed the concert title in both environments.
- **Verification scope** — The checks cover the Phase 1 starter. Seating interactions, orientation state, and iPhone Safari touch are scheduled for later milestones.
- **Student review** — The student accepted Phase 1 and authorized Phase 2.

## 2026-11-26 · Phase 2 venue and Canvas

- **Agent and task** — OpenAI Codex implemented the venue model, deterministic mock data, single-Canvas renderer, static seating screen, and essential tests using the exam rubric and local V3 seating exports.
- **Files changed** — Added `lib/features/seating/` for venue data, cached painting, and the screen. Routed the app to the map and added tests for counts, stable IDs, world bounds, clear aisles, and a single map painter.
- **Design choices and scope** — Used two fixed VIP selections to show all four visual states. The camera controls, filters, and ticket summary are static in this phase. Used world-space rectangles and curve parameters independent of the painter so later milestones can apply viewport transforms and hit-testing.
- **Errors and recovery** — The first analyzer run flagged two redundant imports. Codex removed them. All four tests passed on the first run.
- **Verification** — The final `flutter analyze` reported zero issues and `flutter test` passed all four tests.
- **Chrome review** — Captured and inspected the rendered map at 390 × 844 CSS pixels. The screenshot is at `build/review/phase2-seat-map.png`.
- **Student review** — Phase 2 review pending.
