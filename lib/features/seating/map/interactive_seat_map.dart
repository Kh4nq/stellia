import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../booking/ticket_format.dart';
import '../data/venue.dart';
import '../seat_selection_controller.dart';
import 'seat_map_camera.dart';
import 'seat_map_hit_test.dart';
import 'seat_map_inspection.dart';
import 'seat_map_painter.dart';

class InteractiveSeatMap extends StatefulWidget {
  const InteractiveSeatMap({
    required this.selection,
    required this.filter,
    super.key,
  });

  final SeatSelectionController selection;
  final ValueListenable<SeatZone?> filter;

  @override
  InteractiveSeatMapState createState() => InteractiveSeatMapState();
}

class InteractiveSeatMapState extends State<InteractiveSeatMap>
    with TickerProviderStateMixin {
  static const _tapSlopSquared = 36.0;

  late final _camera = SeatMapCamera(widget.selection.venue.size);
  final _inspection = SeatMapInspection();
  final _locatedId = ValueNotifier<String?>(null);
  late final _painter = SeatMapPainter(
    _camera,
    widget.selection,
    widget.filter,
    _inspection,
    _locatedId,
    _pulse,
  );
  late final AnimationController _reset;
  late final AnimationController _pulse;
  late final _resetVisibilityChanges = Listenable.merge([_camera, _reset]);
  late final _inspectionChanges = Listenable.merge([
    _inspection,
    widget.selection,
  ]);
  late Offset _resetCenter;
  late double _resetZoom;

  final _pointers = <int, Offset>{};
  Offset? _tapOrigin;
  Timer? _longPress;
  Size _viewport = Size.zero;

  @override
  void initState() {
    super.initState();
    _reset = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(_animateReset);
    _pulse =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _locatedId.value = null;
          });
    _camera.addListener(_clearInspection);
    widget.filter.addListener(_clearInspection);
  }

  void locate(String id) {
    if (_viewport.isEmpty) return;
    _clearInspection();
    if (!_camera.isAtFit(_viewport) && !_reset.isAnimating) {
      _resetView(_viewport);
    }
    _locatedId.value = id;
    _pulse.forward(from: 0);
  }

  SeatPosition? _positionAt(Size viewport, Offset local) => hitTestPosition(
    widget.selection.venue,
    _camera.transformFor(viewport),
    local,
  );

  bool _matchesFilter(SeatPosition position) =>
      widget.filter.value == null || widget.filter.value == position.zone;

  void _hoverAt(Offset local, Size viewport) {
    if (_pointers.isEmpty && !_reset.isAnimating) {
      _inspection.hover(_positionAt(viewport, local));
    }
  }

  void _clearInspection() {
    _longPress?.cancel();
    _inspection.clear();
  }

  void _pointerDown(PointerDownEvent event, Size viewport) {
    if (event.buttons != kPrimaryButton) return;
    _stopReset();
    _clearInspection();
    _pointers[event.pointer] = event.localPosition;
    _tapOrigin = _pointers.length == 1 ? event.localPosition : null;
    if (_tapOrigin != null && event.kind != PointerDeviceKind.mouse) {
      _longPress = Timer(kLongPressTimeout, () {
        _tapOrigin = null;
        final position = _positionAt(viewport, _pointers[event.pointer]!);
        if (position != null) _inspection.showOnTouch(position);
      });
    }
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
      _longPress?.cancel();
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
    _longPress?.cancel();
    final origin = _tapOrigin;
    _tapOrigin = null;
    if (origin == null ||
        (event.localPosition - origin).distanceSquared > _tapSlopSquared) {
      return;
    }

    final position = _positionAt(viewport, event.localPosition);
    if (position != null && _matchesFilter(position)) {
      widget.selection.toggle(position.id);
    }
  }

  void _pointerCancel(PointerCancelEvent event) {
    if (_pointers.remove(event.pointer) != null) {
      _tapOrigin = null;
      _clearInspection();
    }
  }

  void _pointerSignal(PointerSignalEvent event, Size viewport) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final exponent = (-event.scrollDelta.dy / 300).clamp(-2.0, 2.0);
      _zoomAt(viewport, event.localPosition, math.exp(exponent));
    });
  }

  void _zoomAt(Size viewport, Offset focalPoint, double scaleBy) {
    _stopReset();
    _clearInspection();
    _tapOrigin = null;
    _camera.moveFocalPoint(viewport, focalPoint, focalPoint, scaleBy: scaleBy);
  }

  void _stopReset() {
    if (_reset.isAnimating) setState(_reset.stop);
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
    widget.filter.removeListener(_clearInspection);
    _camera.removeListener(_clearInspection);
    _longPress?.cancel();
    _reset.dispose();
    _painter.dispose();
    _camera.dispose();
    _pulse.dispose();
    _locatedId.dispose();
    _inspection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final venue = widget.selection.venue;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final viewport = Size(width, width / venue.size.aspectRatio);
        if (!_viewport.isEmpty && _viewport != viewport) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _clearInspection();
          });
        }
        _viewport = viewport;
        return SizedBox.fromSize(
          size: viewport,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                label: 'Sơ đồ Stellia Arena, ${venue.positions.length} vị trí',
                image: true,
                child: ListenableBuilder(
                  listenable: _inspectionChanges,
                  builder: (context, child) {
                    final hovered = _inspection.hovered;
                    final canTap =
                        hovered != null &&
                        _matchesFilter(hovered) &&
                        widget.selection.canSelect(hovered);
                    return MouseRegion(
                      cursor: canTap
                          ? SystemMouseCursors.click
                          : SystemMouseCursors.basic,
                      onEnter: (event) =>
                          _hoverAt(event.localPosition, viewport),
                      onHover: (event) =>
                          _hoverAt(event.localPosition, viewport),
                      onExit: (_) => _inspection.clear(),
                      child: child,
                    );
                  },
                  child: RawGestureDetector(
                    // The map owns gestures that start on the Canvas.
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
                      onPointerDown: (event) => _pointerDown(event, viewport),
                      onPointerMove: (event) => _pointerMove(event, viewport),
                      onPointerUp: (event) => _pointerUp(event, viewport),
                      onPointerCancel: _pointerCancel,
                      onPointerSignal: (event) =>
                          _pointerSignal(event, viewport),
                      child: RepaintBoundary(
                        child: CustomPaint(painter: _painter),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: ListenableBuilder(
                  listenable: _resetVisibilityChanges,
                  child: _ResetViewControl(
                    onPressed: () => _resetView(viewport),
                  ),
                  builder: (context, child) {
                    final visible =
                        _reset.isAnimating || !_camera.isAtFit(viewport);
                    return AnimatedOpacity(
                      opacity: visible ? 1 : 0,
                      duration: const Duration(milliseconds: 150),
                      curve: Curves.easeInOut,
                      child: IgnorePointer(
                        ignoring: !visible,
                        child: ExcludeFocus(
                          excluding: !visible,
                          child: ExcludeSemantics(
                            excluding: !visible,
                            child: child,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              IgnorePointer(
                child: ListenableBuilder(
                  listenable: _inspectionChanges,
                  builder: (context, _) {
                    final position = _inspection.details;
                    if (position == null) return const SizedBox.shrink();
                    final point = _camera
                        .transformFor(viewport)
                        .worldToViewport(position.bounds.center);
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 56),
                      child: Align(
                        alignment: point.dy > viewport.height / 2
                            ? Alignment.topCenter
                            : Alignment.bottomCenter,
                        child: _SeatDetails(
                          position: position,
                          selection: widget.selection,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SeatDetails extends StatelessWidget {
  const _SeatDetails({required this.position, required this.selection});

  final SeatPosition position;
  final SeatSelectionController selection;

  @override
  Widget build(BuildContext context) {
    final status = switch (selection.availabilityOf(position)) {
      SeatAvailability.locked => 'Bị khóa',
      SeatAvailability.booked =>
        selection.isPurchased(position.id) ? 'Đã đặt · Vé của tôi' : 'Đã đặt',
      SeatAvailability.available =>
        selection.selectedIds.contains(position.id) ? 'Đang chọn' : 'Còn trống',
    };
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: SeatMapColors.panel,
          border: Border.all(color: SeatMapColors.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                position.id,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '${selection.sectionOf(position.id)} · ${position.zone.label}',
              ),
              Text(
                '${formatPrice(position.zone.price)} · $status',
                style: const TextStyle(color: SeatMapColors.secondaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResetViewControl extends StatelessWidget {
  const _ResetViewControl({required this.onPressed});

  static const _label = 'Về góc nhìn tổng';
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _label,
      excludeFromSemantics: true,
      child: IconButton.outlined(
        onPressed: onPressed,
        icon: const Icon(Icons.fit_screen, size: 20, semanticLabel: _label),
        style: IconButton.styleFrom(
          minimumSize: const Size.square(40),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: SeatMapColors.panel,
          foregroundColor: SeatMapColors.lavender,
          side: const BorderSide(color: SeatMapColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
