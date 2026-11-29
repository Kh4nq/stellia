# Phase 6 — Rendering performance

## Implementation

- Adaptive LOD: while dragging, pinching or scrolling, skip decorative chair
  risers, frames, bevels and bench gradients. Seat geometry, availability,
  selected/owned outlines, floor labels and hit-testing are unchanged.
- Static architecture: keep the original vector Picture. Lazily rasterize it
  once for interactive use, with 3x world resolution and a 2048px maximum
  dimension (at most 16 MiB of raw RGBA pixels, not including engine overhead).
  Restore vector rendering on idle. If rasterization fails, fall back to the
  vector Picture. The cached image is disposed with the painter.
- Camera: synchronously apply each focal-point update, but coalesce listener
  notifications at the next animation frame. Flush the final pose on gesture
  end; cancel pending callbacks on disposal.

The first interaction can pay the one-time raster cache creation cost.
Compare cold and warmed interactions separately. Temporary raster softness at
high zoom is an intentional trade-off, not a change to hit-testing or geometry.

## Build configurations

Compare the same phone, browser version, viewport, network and refresh rate.
Keep the existing main deployment as the real baseline. Use separate preview
URLs for experiments so the public baseline remains unchanged.

```sh
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

Each optimization defaults to enabled. For ablation, rebuild with one disabled:

```sh
flutter build web --release --dart-define=STELLIA_ADAPTIVE_LOD=false
flutter build web --release --dart-define=STELLIA_RASTER_CACHE=false
flutter build web --release --dart-define=STELLIA_FRAME_COALESCING=false
```

An all-disabled build is useful as a control but is not identical to main,
because the gesture-state wiring is still present.

## Mobile protocol

1. On the same physical phone, open the Arena and select the same filter.
2. Record a cold first interaction, then warm up with one complete zoom cycle.
3. Record 10 seconds of repeated pinch-in/pinch-out and panning, using the
   same motion sequence and duration for each build.
4. Repeat at least three times per configuration. Keep the tab visible.
5. Verify tap, drag, pinch-to-pan transition, pointer cancellation, wheel,
   reset view, long-press, category filters, selected/owned states, and idle
   restoration. Check that no unwanted selection occurs after a drag.
6. Compare Android release APK on the same phone when available.

For Android Chrome, use remote DevTools (chrome://inspect on desktop Chrome)
to record a Performance trace. Inspect frame intervals, main-thread work and
rendering/raster activity where exposed. For native Flutter use a profile
build and Flutter DevTools. Do not compare debug and release numbers.

### Optional browser frame-interval sampler

Paste in the DevTools console while the app is open, then perform the scripted
gesture sequence for 10 seconds. The sample measures requestAnimationFrame
intervals, a proxy for browser frame pacing, not direct GPU raster duration or
proof of presented frames. Do not use it while the tab is backgrounded.

```js
(() => {
  const duration = 10000;
  const samples = [];
  let start, prev;
  function frame(now) {
    if (document.hidden) {
      console.warn('Invalid run: tab hidden');
      return;
    }
    if (start === undefined) start = now;
    if (prev !== undefined) samples.push(now - prev);
    prev = now;
    if (now - start < duration) {
      requestAnimationFrame(frame);
      return;
    }
    const sorted = [...samples].sort((a, b) => a - b);
    const percentile = p =>
      sorted[Math.max(0, Math.ceil(p * sorted.length) - 1)];
    const over = budget =>
      100 * samples.filter(v => v > budget).length / samples.length;
    console.table({
      intervals: samples.length,
      median_ms: percentile(0.5),
      p95_ms: percentile(0.95),
      over_16_7_ms_pct: over(1000 / 60 + 0.5),
      over_33_3_ms_pct: over(1000 / 30 + 0.5),
    });
  }
  requestAnimationFrame(frame);
})();
```

Thresholds include a 0.5ms tolerance for clock variation at 60Hz; adapt them
to the actual display refresh rate. Use DevTools traces for diagnosis.

| Build | Device/browser | Cold/warm | Run | Median ms | P95 ms | >60Hz budget % | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| main | | | | | | | |
| all enabled | | | | | | | |
| LOD off | | | | | | | |
| raster cache off | | | | | | | |
| coalescing off | | | | | | | |

No measured mobile results are claimed until these runs are executed.
