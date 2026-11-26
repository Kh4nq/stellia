# Stellia midterm plan

Stellia is an individual Flutter project for the Mobile Development midterm. The exam PDF in `references/` governs grading and submission. The approved local V3 exports govern visual design. The student accepted Phase 1 and approved implementation of Phase 2.

## Rubric and acceptance criteria

| Exam category | Weight | Acceptance criteria for Stellia |
| --- | ---: | --- |
| Canvas, layout, performance | 25% | Draw 200 positions on one Canvas with labeled zones, visible aisles, and a readable fit-to-view default. Show available, selected, booked, and locked states with clear visual cues. Reuse geometry and drawing resources and repaint only on changes. |
| Interaction and coordinates | 25% | Clamp one-finger pan and zoom limits. Keep the world point under the pinch midpoint stable within those limits. Use the inverse of the drawing transform for tap hit-testing, including near position edges after pan and zoom. |
| Functionality and UX | 20% | Provide a compact legend, visible and clearable zone filters, an explicit empty result, animated Reset View, and a collapsible ticket summary with scrollable details. Map selection updates the sheet. Sheet rows locate positions and support individual removal. |
| Architecture and state | 15% | Separate mock data, booking state, and rendering. Keep selection and filter synchronized and preserve them when the map reflows between portrait and landscape. |
| Code quality and stability | 10% | Test boundary taps, clamped gestures, unavailable positions, filtering, reset, sheet actions, and orientation changes. Verify the main flow on an Android emulator. |
| Submission process | 5% | Maintain 5–7 meaningful Git commits across actual development, a runnable GitHub repository, a 1–5 minute demo with an accessible link, a complete README, and a factual AI usage log. |

The exam’s functional range is 50–250 objects. Its Canvas scoring criterion calls for 150–250 objects. The demo must show pan, pinch-to-zoom, selection and deselection, filtering, the bottom sheet, two-way synchronization, Reset View, and selection surviving rotation. The exam caps the Canvas category at 5/25 for improper Canvas use and caps the overall score at 5/10 if the app cannot compile or start. Hit-testing credit requires correct results after pan or zoom.

## Architecture for the next milestones

| Location | Responsibility |
| --- | --- |
| `lib/main.dart` | Application entry point. |
| `lib/app.dart` | Material app, shared theme, and navigation once the app has multiple screens. |
| `lib/features/seating/data/` | Immutable venue and position data, including stable IDs, zone, world geometry, price, and base availability. |
| `lib/features/seating/map/` | Coordinate transform, gesture handling, hit-testing, and `CustomPainter`. Stage, runway, sections, markings, labels, and every position share one Canvas. |
| `lib/features/seating/` | Seating screen and a `ChangeNotifier` shared by the Canvas, filters, portrait ticket sheet, and landscape ticket panel. Keep the controller above the responsive layout so rotation preserves state. |
| `lib/features/concert/` | Supplementary concert home, artist lineup, and mock booking confirmation. |
| `test/` | Venue screen smoke test and deterministic data and geometry tests. Add focused checks with the functionality they verify. |

Generate fixed layout data for two Standing sections with 20 positions each, two VIP sections with 30 each, and four Standard sections with 25 each. Keep base availability separate from selection so removing a position restores its original state. Use stable position IDs for the ticket list and calculate totals from the shared selection. Keep viewport state local to the map so view changes can repaint independently of ticket content.

Use `view = world × scale + translation` in Canvas-local logical pixels and `world = (view − translation) ÷ scale` for taps, with the fit-to-view scale included in `scale`. Derive translation during pinch from the world point under the gesture midpoint, then apply pan bounds. Hit-test against the geometry used for painting. Use a bounded tolerance for near-edge taps and resolve any overlap consistently to the closest eligible position.

## V3 design decisions

- Use V3’s dark navy surfaces, lavender primary actions, pink selection marks, and blue-gray Standard positions. Preserve its curved sections, circular Standing marks, rounded VIP and Standard marks, and central runway. Draw these elements from geometry.
- Keep portrait filters above the map, the legend and camera controls near the map, and the ticket summary below. In landscape, use V3’s map and ticket details side by side. Keep a portion of the map visible when the portrait sheet is expanded.
- Keep selected tickets and totals when filtering. Dim positions outside the active zone and exclude them from map taps. When a selected row’s locate action needs a different filter, reveal its position in the map. Animate Reset View and preserve the active filter and selected tickets.
- Follow V3 for the concert home, lineup, and confirmation after the assessed map is working. Verify photo subjects and usage rights before adding distributable assets. V3 labels the image matching `Cody.jpg` as Quang Hùng MasterD. Confirm that mapping before bundling it. The exam, exports, and originals stay in the local `references/` directory.

## Incremental milestones

| Milestone | Deliverable and verification | Rubric |
| --- | --- | --- |
| 1. Environment and starter · Accepted | Configured Flutter and the existing Android tools, initialized Android and Web targets, verified the starter, and documented the plan. | Stability, submission |
| 2. Venue and Canvas · Complete | Generated the 200-position mock venue and rendered the V3 stage, catwalk, satellite stage, aisles, zones, and four states. Verified counts, deterministic IDs, world geometry, and the default fit in Chrome. | Canvas, architecture |
| 3. Camera and selection | Add clamped pan, midpoint pinch zoom, inverse hit-testing, selection, and animated reset. Verify taps near position edges after gestures on Chrome and Android. | Interaction, stability |
| 4. Filters and ticket sheet | Add the legend, clearable zone filters and empty result, single and multiple selection summaries, and an expandable scrollable ticket list with locate and remove. Verify totals and two-way synchronization through filter changes and reset. | UX, architecture |
| 5. Responsive map | Implement the V3 landscape panel and verify state through rotation in both directions on the emulator. Check safe areas, compact portrait sizes, and gesture responsiveness. | Architecture, Canvas, stability |
| 6. Concert flow | Add the V3 home, lineup, and mock confirmation when required map behavior is stable. Verify ticket details in the confirmation and both booking entry points. | Supplementary UX |
| 7. Submission verification | Verify the app on Android, exercise browser touch where available, finish README and AI log, and prepare the demo and accessible submission links. Commit actual fixes or documentation changes. | Stability, submission |

Commit each reviewable milestone when its work is complete. Spread commits across the development period and retain their actual dates. If time is tight, finish the assessed map flow, device checks, and submission evidence before adding supplementary polish.

## Phase 2 handoff

`Venue` owns the immutable world geometry and position bounds. `SeatMapPainter` caches the section outlines, labels, and position marks and fits the venue to the Canvas. The preview highlights VIP A B02 and B03 through an external ID set. Base availability stays in the mock data so the next milestone can replace the preview set with live selection. The filter chips, camera controls, and ticket summary are static previews.
