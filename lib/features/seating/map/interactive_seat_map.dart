import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../seat_selection_controller.dart';
import 'seat_map_camera.dart';
import 'seat_map_hit_test.dart';
import 'seat_map_painter.dart';

class InteractiveSeatMap extends StatefulWidget {
  const InteractiveSeatMap({required this.selection, super.key});

  final SeatSelectionController selection;

  @override
  State<InteractiveSeatMap> createState() => _InteractiveSeatMapState();
}

class _InteractiveSeatMapState extends State<InteractiveSeatMap>
    with SingleTickerProviderStateMixin {
  static const _tapSlopSquared = 36.0;
  static const _zoomStep = 1.35;

  late final _camera = SeatMapCamera(widget.selection.venue.size);
  late final _painter = SeatMapPainter(_camera, widget.selection);
  late final AnimationController _reset;
  late Offset _resetCenter;
  late double _resetZoom;

  final _pointers = <int, Offset>{};
  Offset? _tapOrigin;

  @override
  void initState() {
    super.initState();
    _reset = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(_animateReset);
  }

  void _pointerDown(PointerDownEvent event) {
    if (event.buttons != kPrimaryButton) return;
    _reset.stop();
    _pointers[event.pointer] = event.localPosition;
    _tapOrigin = _pointers.length == 1 ? event.localPosition : null;
  }

  void _pointerMove(PointerMoveEvent event, Size viewport) {
    final previous = _pointers[event.pointer];
    if (previous == null) return;
    final current = event.localPosition;
    _pointers[event.pointer] = current;

    if (_pointers.length == 1) {
      final start = _tapOrigin;
      if (start != null &&
          (current - start).distanceSquared <= _tapSlopSquared) {
        return;
      }
      _tapOrigin = null;
      _camera.moveFocalPoint(viewport, start ?? previous, current);
    } else if (_pointers.length == 2) {
      final other = _pointers.entries
          .firstWhere((entry) => entry.key != event.pointer)
          .value;
      final previousSpan = (previous - other).distance;
      final currentSpan = (current - other).distance;
      _camera.moveFocalPoint(
        viewport,
        (previous + other) / 2,
        (current + other) / 2,
        scaleBy: previousSpan > 1 && currentSpan > 1
            ? currentSpan / previousSpan
            : 1,
      );
    }
  }

  void _pointerUp(PointerUpEvent event, Size viewport) {
    if (_pointers.remove(event.pointer) == null) return;
    final origin = _tapOrigin;
    _tapOrigin = null;
    if (origin == null ||
        (event.localPosition - origin).distanceSquared > _tapSlopSquared) {
      return;
    }

    final position = hitTestPosition(
      widget.selection.venue,
      _camera.transformFor(viewport),
      event.localPosition,
    );
    if (position != null) widget.selection.toggle(position.id);
  }

  void _pointerCancel(PointerCancelEvent event) {
    if (_pointers.remove(event.pointer) != null) _tapOrigin = null;
  }

  void _pointerSignal(PointerSignalEvent event, Size viewport) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final exponent = (-event.scrollDelta.dy / 300).clamp(-2.0, 2.0);
      _zoomAt(viewport, event.localPosition, math.exp(exponent));
    });
  }

  void _zoomAt(Size viewport, Offset focalPoint, double scaleBy) {
    _reset.stop();
    _tapOrigin = null;
    _camera.moveFocalPoint(viewport, focalPoint, focalPoint, scaleBy: scaleBy);
  }

  void _resetView(Size viewport) {
    _resetCenter = _camera
        .transformFor(viewport)
        .viewportToWorld(viewport.center(Offset.zero));
    _resetZoom = _camera.zoom;
    _reset.forward(from: 0);
  }

  void _animateReset() {
    final t = Curves.easeOutCubic.transform(_reset.value);
    final center = _camera.venueSize.center(Offset.zero);
    _camera.setPose(
      Offset.lerp(_resetCenter, center, t)!,
      1 + (_resetZoom - 1) * (1 - t),
    );
  }

  @override
  void dispose() {
    _reset.dispose();
    _painter.dispose();
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final venue = widget.selection.venue;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final viewport = Size(width, width / venue.size.aspectRatio);
        final center = viewport.center(Offset.zero);
        return Column(
          children: [
            SizedBox.fromSize(
              size: viewport,
              child: Semantics(
                label: 'Sơ đồ Stellia Arena, ${venue.positions.length} vị trí',
                image: true,
                child: RawGestureDetector(
                  // The canvas owns pointer sequences that start inside it so
                  // a vertical map drag cannot scroll the surrounding page.
                  gestures: {
                    EagerGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          EagerGestureRecognizer
                        >(
                          () => EagerGestureRecognizer(
                            allowedButtonsFilter: (buttons) =>
                                buttons == kPrimaryButton,
                          ),
                          (_) {},
                        ),
                  },
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _pointerDown,
                    onPointerMove: (event) => _pointerMove(event, viewport),
                    onPointerUp: (event) => _pointerUp(event, viewport),
                    onPointerCancel: _pointerCancel,
                    onPointerSignal: (event) => _pointerSignal(event, viewport),
                    child: RepaintBoundary(
                      child: CustomPaint(painter: _painter),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              spacing: 8,
              children: [
                _ViewControl(
                  Icons.remove,
                  'Thu nhỏ',
                  () => _zoomAt(viewport, center, 1 / _zoomStep),
                ),
                _ViewControl(
                  Icons.add,
                  'Phóng to',
                  () => _zoomAt(viewport, center, _zoomStep),
                ),
                const Spacer(),
                _ViewControl(
                  Icons.refresh,
                  'Đặt lại góc nhìn',
                  () => _resetView(viewport),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ViewControl extends StatelessWidget {
  const _ViewControl(this.icon, this.label, this.onPressed);

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      onPressed: onPressed,
      tooltip: label,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        minimumSize: const Size.square(36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: SeatMapColors.panel,
        foregroundColor: SeatMapColors.lavender,
        side: const BorderSide(color: SeatMapColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
