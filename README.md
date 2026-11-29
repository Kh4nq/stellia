# Stellia

> A Night Among the Stars — Interactive Concert Seating & Ticketing

Stellia is an individual midterm project for the Mobile Application Development course at the University of Science, VNU-HCM. It is a Flutter application for *Hẹn giữa những vì sao*, a fictional concert at Stellia Arena, Ho Chi Minh City, on December 19, 2026.

The main feature is an interactive seating map drawn on a single Canvas. Users can explore the arena, select seats or standing tickets, filter ticket categories, and manage their selections. A simulated checkout and a local wallet with interactive digital tickets complete the booking experience.

**Demo video:** [Watch on YouTube](https://youtu.be/5zCzfFbIF58)

The event, lineup, prices, and bookings are illustrative. No actual artist participation or commercial ticketing service is implied.

## Features

- A U-shaped arena with 162 interactive targets across eight sections and three ticket categories.
- Bounded pan, focal-point pinch-to-zoom, mouse-wheel zoom, and geometry-based hit-testing.
- Visual states for available, selected, booked, locked, and owned seats, with a category legend and spotlight filtering.
- Animated Reset View that restores the camera without clearing the cart or filter.
- An expandable, scrollable ticket sheet with quantity, total price, individual removal, and seat or zone location.
- Responsive portrait and landscape layouts that retain pending selections when the device rotates.
- Quantity-based standing tickets, numbered seats, simulated checkout, and locally stored booking history.
- Collectible digital tickets with touch or mouse tilt, light reflection, optional device-motion input, and demonstration QR codes.

## Getting started

### Prerequisites

| Component | Development environment |
| --- | --- |
| Flutter | Stable 3.50.1 |
| Dart | SDK constraint `^3.14.0` |
| Android | Android Studio, Android SDK Platform 36, emulator or physical device |
| Web | Chrome or a compatible modern browser |

Run `flutter doctor -v` to check the development environment. No API key, backend, or database configuration is required.

### Installation

```sh
git clone https://github.com/Kh4nq/stellia.git
cd stellia
flutter pub get
```

### Run on Android

Start an Android emulator or connect an Android device with USB debugging enabled.

```sh
flutter devices
flutter run -d DEVICE_ID
```

Replace `DEVICE_ID` with the identifier shown by `flutter devices`. Android is recommended for testing native touch gestures and screen rotation.

### Run on the web

```sh
flutter run -d chrome --web-port=8080
```

To test from a phone on the same local network:

```sh
flutter run -d web-server --web-hostname=0.0.0.0 --web-port=8080
```

Open `http://<computer-LAN-IP>:8080` on the phone. The network and firewall must allow the connection. Device-motion input may require HTTPS and browser permission; touch interaction and local booking remain available over LAN HTTP.

### Verify and build

```sh
flutter analyze
flutter test
flutter build web
flutter build apk --debug
```

The build outputs are `build/web/` and `build/app/outputs/flutter-apk/app-debug.apk`. Generated build files are excluded from Git.

## Arena and data model

The arena uses a fixed world coordinate space of **360 × 423 logical units**. Its geometry and initial availability are defined in [`mock_venue.dart`](lib/features/seating/data/mock_venue.dart), independently of the device's screen dimensions.

| Category | Sections | Canvas targets | Capacity | Price per ticket |
| --- | --- | ---: | ---: | ---: |
| Orbit — Standing | A, B | 2 | 160 | 990,000 VND |
| Lunar — VIP | A, B | 60 | 60 | 1,400,000 VND |
| Star — Standard | A, B, C, D | 100 | 100 | 690,000 VND |
| **Total** | **8** | **162** | **320** | |

Orbit consists of two general-admission areas, each with a capacity of 80. Lunar consists of two decks of 30 numbered chairs, and Star has four decks of 25 numbered bench positions. Although the Star benches appear continuous, each position has a separate ID and hit region.

The total capacity is **320 attendees**, while the number of interactive Canvas objects is **162**, within the assignment's 150–250-object scoring range. The stage, catwalk, aisles, and other architectural elements are not selectable targets.

### Data organization

The main entities are defined in [`venue.dart`](lib/features/seating/data/venue.dart):

| Entity | Responsibility |
| --- | --- |
| `Venue` | World dimensions, architectural geometry, target collection, and ID lookup |
| `ArenaTarget` | Shared target ID, category, section, anchor, bounds, and containment interface |
| `SeatPosition` | Numbered seat, initial availability, angle, and footprint |
| `AdmissionZone` | Standing-area path, capacity, pre-booked and blocked admission counts |
| `VenueDeck`, `BenchRow` | Seating layout and architectural geometry |
| `SeatZone` | Category name, price, entrance, and benefits |

Initial seat availability is generated deterministically. Standing availability is represented by admission counts rather than individual standing seats.

### Object states

| State | Visual feedback and behavior |
| --- | --- |
| Available (`Trống`) | Category-specific color; available for selection |
| Selected (`Đang chọn`) | Pink outline and selection mark, or a highlighted standing area |
| Booked (`Đã đặt`) | Distinct booked styling; unavailable for selection |
| Locked (`Bị khóa`) | Locked styling and marker; unavailable for purchase |
| Owned (`Vé của tôi`) | Additional ownership outline and locator support |

The initial mock availability is not overwritten when a seat is selected. Pending selections and local ownership determine the displayed state. Deselecting a seat restores its previous appearance. Hover and locator highlights provide temporary feedback without modifying inventory.

## Architecture

The project separates venue data, camera mathematics, application state, interaction handling, rendering, and persistence.

```text
lib/
├── main.dart, app.dart                 # Application entry and root
├── design/                            # Shared styles and ticket materials
└── features/
    ├── event/                         # Home, lineup, shared event session
    ├── seating/
    │   ├── data/                      # Venue entities and mock geometry
    │   ├── map/
    │   │   ├── seat_map_camera.dart   # Camera and coordinate transforms
    │   │   ├── seat_map_hit_test.dart # Geometry-based hit-testing
    │   │   ├── interactive_seat_map.dart
    │   │   ├── seat_map_painter.dart
    │   │   └── arena_art.dart         # Static architectural drawing
    │   ├── seat_selection_controller.dart
    │   ├── seat_map_screen.dart      # Responsive layout
    │   ├── arena_controls.dart        # Legend and filters
    │   ├── category_info.dart        # Availability and filter feedback
    │   ├── admission_editor.dart     # Standing quantity editor
    │   └── ticket_sheet.dart          # Selection sheet and side panel
    └── booking/                       # Checkout, ledger, wallet, QR, motion
assets/                                # Bundled artwork and fonts
test/                                  # Unit and widget tests
android/                               # Android host and sensor event channel
web/                                   # Flutter web host
```

```mermaid
flowchart TD
    D[Venue data] --> H[Hit-testing]
    D --> P[SeatMapPainter]
    D --> S[SeatSelectionController]
    G[Pointer input] --> C[SeatMapCamera]
    G --> H
    C --> H
    C --> P
    F[Category filter] --> P
    F --> G
    H --> S
    S --> P
    S <--> B[Ticket sheet / landscape panel]
    S --> R[BookingRepository]
    R --> L[(Local booking ledger)]
    S --> T[Ticket wallet]
```

The arena itself is rendered by one `CustomPaint` with a `SeatMapPainter`, wrapped in a `RepaintBoundary`. Its 162 targets are data objects, not separate widgets or buttons. Controls, tooltips, and the ticket sheet are ordinary UI widgets.

## Coordinate transformation

The camera implementation is in [`seat_map_camera.dart`](lib/features/seating/map/seat_map_camera.dart).

Let $W_v, H_v$ be the viewport dimensions, $W_w, H_w$ the world dimensions, and $z$ the zoom factor. The fitted scale and actual drawing scale are:

$$
s_{fit}=\min\left(\frac{W_v}{W_w},\frac{H_v}{H_w}\right),\qquad s=s_{fit}z,\qquad 1\le z\le5.
$$

Given the world-space camera center $\mathbf c$ and viewport center $\mathbf m$, the desired origin is $\mathbf o_{desired}=\mathbf m-s\mathbf c$. The origin is bounded independently along both axes. For viewport extent $V$ and scaled map extent $E$:

$$
o=\begin{cases}
(V-E)/2, & E\le V,\\
\operatorname{clamp}(o_{desired},V-E,0), & E>V.
\end{cases}
$$

The map is centered on an axis when it fits and constrained to the viewport when it is larger.

### World and viewport coordinates

The forward and inverse transformations use the same scale and bounded origin:

$$
\mathbf p_v=\mathbf o+s\mathbf p_w,\qquad
\mathbf p_w=\frac{\mathbf p_v-\mathbf o}{s}.
$$

Here $\mathbf p_w$ is a world point and $\mathbf p_v$ is a point in the local Canvas viewport. Flutter supplies the latter through `localPosition`.

```dart
Offset worldToViewport(Offset world) => origin + world * scale;
Offset viewportToWorld(Offset local) => (local - origin) / scale;
```

The painter applies the corresponding translation and scale using `canvas.translate()` and `canvas.scale()`.

### Pan, pinch-to-zoom, and reset

Let $\mathbf f_0$ and $\mathbf f_1$ be the previous and current focal points, and $d_0,d_1$ the previous and current distances between two pointers. The camera first converts the previous focal point into world coordinates and calculates the new zoom:

$$
\mathbf q=\frac{\mathbf f_0-\mathbf o_0}{s_0},\qquad
z_1=\operatorname{clamp}\left(z_0\frac{d_1}{d_0},1,5\right).
$$

The new camera center is then calculated as:

$$
\mathbf c_1=\mathbf q+\frac{\mathbf m-\mathbf f_1}{s_1}.
$$

This keeps the world point under the gesture's focal point whenever the camera bounds permit it. One-finger panning uses the same operation with a scale multiplier of 1. Mouse-wheel zoom uses the mouse position as its focal point.

Reset View animates the center back to the arena center and the zoom back to 1 over 280 ms using an ease-out curve. Neither the filter nor the cart is changed.

## Gesture handling and hit-testing

[`interactive_seat_map.dart`](lib/features/seating/map/interactive_seat_map.dart) tracks active pointers and distinguishes taps, pan, pinch, and long-press inspection. Movement and multi-pointer gestures cancel pending tap selection to avoid accidental bookings.

[`seat_map_hit_test.dart`](lib/features/seating/map/seat_map_hit_test.dart) implements the following procedure:

1. Reject touches outside the viewport.
2. Apply the inverse camera transform to obtain the world point.
3. Scan the venue targets and test their actual shape containment.
4. Return the unique containing target, or no hit if none or multiple targets contain the point.
5. The interaction layer checks the active filter and availability before toggling a seat or opening the standing quantity editor.

Lunar chairs use a bounding-box check followed by inverse rotation and rounded-rectangle containment. For a chair anchor $\mathbf a$ and angle $\theta$:

$$
\mathbf p_l=R(-\theta)(\mathbf p_w-\mathbf a),\qquad
R(-\theta)=\begin{bmatrix}\cos\theta&\sin\theta\\-\sin\theta&\cos\theta\end{bmatrix}.
$$

Star positions use their individual bench-segment paths, including separation between adjacent positions. Orbit areas use a bounding-box check followed by containment in the curved floor path. Drawing and hit-testing share the same base geometry; decorative details do not introduce additional hit regions.

The scan takes $O(N)$ time for $N$ interactive targets. For a fixed 162-target map, a linear scan with bounding checks is sufficient without a spatial index.

## State management and persistence

[`SeatSelectionController`](lib/features/seating/seat_selection_controller.dart) extends `ChangeNotifier` and manages the cart and loaded inventory. A set stores selected numbered-seat IDs, and a map stores quantities by standing-zone ID. Ticket counts, remaining availability, and total price are derived from these collections.

The event session owns the selection controller and a `ValueNotifier<SeatZone?>` for the category filter. The map, quantity editor, ticket sheet, checkout, and landscape panel share this state. Removing a ticket from the sheet updates the corresponding Canvas highlight through the same controller.

Filtering dims nonmatching categories while preserving selected, owned, and located targets. `Tất cả` clears the filter. The category information panel displays a message for an empty category or when no additional tickets are available. All three categories exist in the default mock venue.

The selection controller and filter remain alive across portrait and landscape layouts. On portrait screens, the expanded ticket sheet uses a scrollable list and a maximum extent of 68%. It closes before highlighting a located target. Wide landscape screens use a side panel instead.

[`BookingRepository`](lib/features/booking/booking_repository.dart) saves a versioned JSON ledger through `SharedPreferencesAsync`. `BookingInventory` restores purchased seats and standing quantities and validates availability. Duplicate confirmation is disabled during a save, and the cart is cleared only after successful persistence. Earlier version-1 standing-seat records can be read and converted to zone quantities in the version-2 ledger.

On Web, writes use Web Locks when available, with an asynchronous local queue as a fallback. The fallback serializes writes within the current application instance, not across separate browser tabs.

Purchased tickets survive a restart on the same installation or browser origin. Individual ticket IDs and demonstration QR payloads are derived from saved booking data. The pending cart is session state and is not persisted across restarts.

## Rendering and performance

[`SeatMapPainter`](lib/features/seating/map/seat_map_painter.dart) uses the camera transform shared with hit-testing. The arena remains a single Canvas; these optimizations change how it is drawn, not the underlying target geometry or booking state.

- **Static scene caching:** `ArenaArt` records the architectural drawing into a reusable `dart:ui.Picture`.
- **Resource reuse:** `Paint` objects, target paths, bounds, chair and bench geometry, and label layouts are reused rather than rebuilt on every frame.
- **Targeted repainting:** the painter listens to camera, selection, filter, inspection, interaction, and animation changes. `RepaintBoundary` isolates the map's painting from surrounding UI.
- **Viewport culling:** visible world bounds are calculated using the inverse transform to skip off-screen target drawing where appropriate.
- **Adaptive level of detail (LOD):** detail normally depends on drawing scale. During drag, pinch, or wheel zoom, decorative chair risers, frames, bevels, and seat gradients are temporarily simplified. Full scale-dependent detail is restored when the interaction ends.
- **Raster caching:** static architecture is lazily rasterized once for use during interaction, at up to three times the world resolution and with a maximum image dimension of 2048 pixels. The upper bound is 16 MiB of raw RGBA pixels, excluding engine overhead. Idle rendering uses the original vector picture; if rasterization fails, the vector picture remains the fallback.
- **Frame coalescing:** `SeatMapCamera` applies each pointer update synchronously, but coalesces deferred listener notifications into the next animation frame. The last pending notification is flushed when the gesture ends. This reduces redundant notifications without discarding movement or changing focal-point zoom mathematics.
- **Lifecycle management:** cached images, pictures, text resources, timers, and scheduled frame callbacks are released or cancelled when no longer needed.

Selection, ownership, availability indicators, floor labels, and hit regions are retained during simplified rendering. The first interaction may incur a one-time rasterization cost, and the cached background may look slightly softer at high zoom until the gesture ends.

### Performance verification

I noticed lag when navigating the arena and evaluated the rendering changes through repeated manual pan and zoom interactions. The optimized version felt more responsive in manual testing. Three additional automated tests check camera event composition, final-pose notification flushing, and cancellation on disposal.

The three new optimizations are enabled by default. Each can be disabled independently in a release build for comparison:

```sh
flutter build web --release --dart-define=STELLIA_ADAPTIVE_LOD=false
flutter build web --release --dart-define=STELLIA_RASTER_CACHE=false
flutter build web --release --dart-define=STELLIA_FRAME_COALESCING=false
```

A controlled performance comparison would use the pre-optimization revision (`ebe1cd3`) and the optimized revision (`9f21909`) on the same device, browser, viewport, and release configuration, separating cold and warmed interactions. No quantitative speedup or guaranteed frame rate is claimed because this comparison has not been measured.

## Testing and validation

The project includes unit and widget tests covering geometry, camera transformations, UI interactions, booking persistence, and digital tickets.

The verified build at commit [`ee0405d`](https://github.com/Kh4nq/stellia/commit/ee0405d) produced these results:

| Command | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 63 tests passed |
| `flutter build web` | Successful |
| `flutter build apk --debug` | Successful |

A subsequent change (`ebe1cd3`) added category availability messages. The rendering optimization (`9f21909`) added three regression tests, bringing the suite to **66 tests**, all of which passed during optimization development. The static-analysis and build results in the table refer to the earlier verified revision; the commands above can be rerun against the final source.

| Test file | Coverage |
| --- | --- |
| `mock_venue_test.dart` | Target count, capacity, IDs, nonoverlapping geometry |
| `seat_map_camera_test.dart` | Coordinate round trips, focal zoom, bounded pan, transformed hits |
| `seat_map_performance_test.dart` | Frame-coalesced notifications, synchronous camera updates, final-pose flushing, callback cancellation |
| `widget_test.dart` | Canvas selection, filtering, reset, ticket sheet, locator, rotation |
| `booking_test.dart` | Booking validation, persistence, transaction queue recovery |
| `digital_ticket_test.dart` | Ticket identity, QR layout, tilt, simulated sensor input, responsive UI, checkout guards |
| `event_flow_test.dart` | Navigation and shared event session |

Runtime checks during development covered Chrome, a Pixel 6 Android emulator, and Flutter Web on a physical iPhone over LAN HTTP. I reproduced a booking failure on the iPhone, corrected the Web Locks fallback, and confirmed that booking and touch-based ticket tilt worked afterward.

The sensor tests use simulated input; physical-device motion accuracy and QR decoding on the latest revision have not been independently verified. Physical-device frame timing has not been benchmarked; the rendering improvement is based on manual observation rather than measured FPS.

## Known limitations

- Bookings are simulated locally without authentication, real payments, shared server inventory, or server-validated admission codes.
- Storage is specific to the application installation or browser origin. The local transaction fallback does not provide cross-tab locking.
- Motion-responsive tilt is optional on Android and supported Web browsers. Native iOS sensor integration is not implemented; Web sensors may require HTTPS and permission. Unsupported environments retain touch or mouse interaction and idle presentation.
- The idle animation runs for a limited number of cycles. The QR face remains flat, and reduced-motion settings disable unnecessary motion.
- The raster cache trades temporary background sharpness and bounded image memory for lower rendering cost during gestures. Performance varies by device and renderer.

## AI usage log

I used AI tools during the development of Stellia. I defined the requirements, chose the visual direction, made decisions about the arena layout and booking workflow, and evaluated the application throughout development. I reviewed the implementation results, requested revisions, and made manual corrections where necessary.

| Tool | Purpose |
| --- | --- |
| ChatGPT | Visual design feedback, architectural suggestions, technical discussion, debugging and documentation assistance |
| OpenAI Codex | Flutter/Dart and Android/Kotlin code generation and modification, debugging, and automated testing |
| OpenAI ImageGen | Generation of the concert artwork and abstract lineup illustrations |

### Development and review

| Area | AI-assisted tasks and affected code | My review and adjustments |
| --- | --- | --- |
| Canvas and layout | Geometry generation and rendering in `seating/data/` and `seating/map/` | The initial standing markers and sparse seating did not match the intended concert layout. I evaluated alternatives and chose the U-shaped arena, quantity-based standing areas, and independent numbered positions on continuous benches. |
| Map interaction | Camera transforms, gestures, hit-testing and reset in `seat_map_camera.dart`, `interactive_seat_map.dart`, and `seat_map_hit_test.dart` | I checked the map interaction and requested a contextual Reset View instead of permanent zoom buttons, as well as more consistent tooltip feedback. |
| Selection and booking | Cart, filtering, ticket sheet, and local persistence in `seat_selection_controller.dart`, `ticket_sheet.dart`, and `booking/` | I reviewed the booking rules and standing-ticket quantities. I requested clearer purchased-seat outlines and improved locator feedback when earlier versions were difficult to distinguish. |
| Event UI and digital tickets | Navigation, layout, QR rendering and motion in `event/`, `ticket_viewer.dart`, `ticket_face.dart`, and `ticket_motion*.dart` | I evaluated intermediate interfaces and requested changes to spacing, ticket materials, lighting, and mobile usability. I chose to keep the abstract celestial illustrations instead of artist photographs. A compact QR clipping issue was identified and corrected during development. |
| Compatibility and corrections | Debugging and corrective suggestions for `booking_lock_web.dart` and `category_info.dart` | I reproduced the LAN HTTP booking error on an iPhone, manually added the transaction-queue fallback, and verified the fix. I also corrected the capacity terminology and added messages for empty categories and unavailable tickets. |
| Rendering performance | Adaptive LOD, static raster caching, and frame coalescing in `seat_map_painter.dart`, `seat_map_camera.dart`, and `interactive_seat_map.dart` | I noticed lag during map navigation and requested rendering optimizations. I tested the revised pan and zoom behavior and found it more responsive. I kept the hit regions and booking logic unchanged; no quantitative speedup has been measured. |
| Testing | Unit, widget, and regression tests in `test/`, including `seat_map_performance_test.dart` | I performed manual interaction checks, ran static analysis and 63 automated tests, and built the Web and Android applications before the rendering changes. I ran the expanded suite during optimization development, with all 66 tests passing. |

I take responsibility for the submitted source code and its behavior. AI-assisted implementation was evaluated against the project requirements, and intermediate results were revised when necessary. The Git history records the development and corrections incrementally.

## Artwork and dependencies

All bundled concert and lineup illustrations are AI-generated celestial artwork. The lineup images are symbolic objects, not portraits of the named artists. No real artist photographs are included. See [ARTWORK.md](ARTWORK.md) for asset details and generation prompts.

The Be Vietnam Pro and Cormorant Garamond font licenses are included in [`assets/fonts/`](assets/fonts/). The main dependencies are Flutter, `material_ui`, `shared_preferences`, and [`qr`](https://pub.dev/packages/qr); versions are recorded in [`pubspec.yaml`](pubspec.yaml) and [`pubspec.lock`](pubspec.lock).
