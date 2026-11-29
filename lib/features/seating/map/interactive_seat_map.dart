import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

import '../../../design/stellia_style.dart';
import '../data/venue.dart';
import '../seat_selection_controller.dart';
import '../../event/stellia_event.dart';
import 'seat_info_bubble.dart';
import 'seat_map_camera.dart';
import 'seat_map_hit_test.dart';
import 'seat_map_inspection.dart';
import 'seat_map_painter.dart';

class InteractiveSeatMap extends StatefulWidget {
  const InteractiveSeatMap({
    required this.selection,
    required this.filter,
    required this.onEditAdmission,
    super.key,
  });

  final SeatSelectionController selection;
  final ValueListenable<SeatZone?> filter;
  final ValueChanged<AdmissionZone> onEditAdmission;

  @override
  InteractiveSeatMapState createState() => InteractiveSeatMapState();
}

class InteractiveSeatMapState extends State<InteractiveSeatMap>
    with TickerProviderStateMixin {
  static const _tapSlopSquared = 36.0;

  late final _camera = SeatMapCamera(widget.selection.venue.size);
  final _inspection = SeatMapInspection();
  final _locatedId = ValueNotifier<String?>(null);
  final _interacting = ValueNotifier<bool>(false);
  Timer? _wheelIdle;
  late final _painter = SeatMapPainter(
    _camera,
    widget.selection,
    widget.filter,
    _inspection,
    _locatedId,
    _pulse,
    spotlight: _spotlight,
    emphasis: _emphasisFor,
    interacting: _interacting,
  );
  late final AnimationController _spotlight;
  late SeatZone? _spotlightTarget = widget.filter.value;
  final _spotlightFrom = List<double>.filled(SeatZone.values.length, 1);
  bool _reduceMotion = false;
  late final AnimationController _reset;
  late final AnimationController _pulse;
  late final AnimationController _locatorOpacity;
  late final _resetVisibilityChanges = Listenable.merge([_camera, _reset]);
  late final _inspectionChanges = Listenable.merge([
    _inspection,
    widget.selection,
    _locatedId,
  ]);
  late Offset _resetCenter;
  late double _resetZoom;

  final _pointers = <int, Offset>{};
  final _canvasKey = GlobalKey();
  Offset? _tapOrigin;
  bool _longPressRecognized = false;
  Timer? _longPress;
  Timer? _locatorTimer;
  ArenaTarget? _pendingLocate;
  ScrollPosition? _pageScroll;
  Size _viewport = Size.zero;
  Size _screenSize = Size.zero;
  bool _viewportRelayout = false;

  @override
  void initState() {
    super.initState();
    _spotlight = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1,
    );
    _reset =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 280),
          )
          ..addListener(_animateReset)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _showLocator();
          });
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _locatorOpacity =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 240),
        )..addStatusListener((status) {
          if (status == AnimationStatus.dismissed) _locatedId.value = null;
        });
    _camera.addListener(_clearInspection);
    widget.filter.addListener(_changeSpotlight);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion && _spotlight.isAnimating) _spotlight.value = 1;
    final position = Scrollable.maybeOf(context)?.position;
    if (identical(position, _pageScroll)) return;
    _pageScroll?.removeListener(_onPageScroll);
    _pageScroll = position;
    _pageScroll?.addListener(_onPageScroll);
  }

  double _emphasisFor(SeatZone zone) {
    final end = _spotlightTarget == null || _spotlightTarget == zone
        ? 1.0
        : 0.0;
    final progress = Curves.easeOutCubic.transform(_spotlight.value);
    final start = _spotlightFrom[zone.index];
    return start + (end - start) * progress;
  }

  void _changeSpotlight() {
    _clearInspection();
    for (final zone in SeatZone.values) {
      _spotlightFrom[zone.index] = _emphasisFor(zone);
    }
    _spotlightTarget = widget.filter.value;
    if (_reduceMotion) {
      _spotlight.value = 1;
    } else {
      _spotlight.forward(from: 0);
    }
  }

  void _onPageScroll() {
    _clearInspection();
    if (_locatedId.value != null) _dismissLocator();
  }

  void locate(String id) {
    final position = widget.selection.targetById(id);
    if (_viewport.isEmpty || position == null) return;
    dismissInformation();
    _pendingLocate = position;
    if (_reset.isAnimating) return;
    if (!_camera.isAtFit(_viewport)) {
      _resetView(_viewport);
    } else {
      _showLocator();
    }
  }

  void dismissInformation() {
    _clearInspection();
    _dismissLocator();
  }

  void _dismissLocator() {
    _pendingLocate = null;
    _locatorTimer?.cancel();
    _pulse.stop();
    _locatorOpacity.stop();
    _locatedId.value = null;
  }

  Rect _seatInViewport(ArenaTarget position, Size viewport) {
    final transform = _camera.transformFor(viewport);
    return Rect.fromPoints(
      transform.worldToViewport(position.bounds.topLeft),
      transform.worldToViewport(position.bounds.bottomRight),
    );
  }

  Rect _pageViewport() {
    final canvas = _canvasKey.currentContext?.findRenderObject();
    if (canvas is! RenderBox || !canvas.hasSize) return Rect.zero;
    final RenderObject? page = RenderAbstractViewport.maybeOf(canvas);
    final pageBounds = page is RenderBox && page.hasSize
        ? Rect.fromPoints(
            page.localToGlobal(Offset.zero),
            page.localToGlobal(page.size.bottomRight(Offset.zero)),
          )
        : Offset.zero & _screenSize;
    final visible = pageBounds.intersect(Offset.zero & _screenSize);
    if (visible.isEmpty) return Rect.zero;
    return Rect.fromPoints(
      canvas.globalToLocal(visible.topLeft),
      canvas.globalToLocal(visible.bottomRight),
    );
  }

  void _showLocator({bool canReveal = true}) {
    final position = _pendingLocate;
    if (position == null) return;
    final page = _pageViewport();
    final visible = page.intersect(Offset.zero & _viewport);
    final target = _camera
        .transformFor(_viewport)
        .worldToViewport(position.anchor);
    final scroll = _pageScroll;
    if (canReveal &&
        !visible.contains(target) &&
        scroll != null &&
        scroll.hasContentDimensions) {
      final offset = (scroll.pixels + target.dy - page.center.dy).clamp(
        scroll.minScrollExtent,
        scroll.maxScrollExtent,
      );
      scroll.jumpTo(offset);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_pendingLocate, position)) {
          _showLocator(canReveal: false);
        }
      });
      return;
    }
    _pendingLocate = null;
    if (!visible.contains(target)) return;
    _locatorOpacity.value = 1;
    _locatedId.value = position.id;
    _pulse.forward(from: 0);
    _locatorTimer = Timer(const Duration(seconds: 3), _locatorOpacity.reverse);
  }

  ArenaTarget? _positionAt(Size viewport, Offset local) => hitTestPosition(
    widget.selection.venue,
    _camera.transformFor(viewport),
    local,
  );

  bool _matchesFilter(ArenaTarget position) =>
      widget.filter.value == null || widget.filter.value == position.zone;

  void _hoverAt(Offset local, Size viewport) {
    if (_pointers.isEmpty &&
        !_reset.isAnimating &&
        _pendingLocate == null &&
        _locatedId.value == null) {
      _inspection.hover(_positionAt(viewport, local));
    }
  }

  void _clearInspection() {
    _longPress?.cancel();
    _inspection.clear();
  }

  void _finishInteraction() {
    _wheelIdle?.cancel();
    _wheelIdle = null;
    _camera.flushPendingNotification();
    _interacting.value = false;
  }

  void _pointerDown(PointerDownEvent event, Size viewport) {
    if (event.buttons != kPrimaryButton) return;
    _wheelIdle?.cancel();
    _wheelIdle = null;
    _camera.flushPendingNotification();
    if (_pointers.isEmpty) _interacting.value = false;
    dismissInformation();
    _stopReset();
    _pointers[event.pointer] = event.localPosition;
    _tapOrigin = _pointers.length == 1 ? event.localPosition : null;
    _longPressRecognized = false;
    if (_tapOrigin != null && event.kind != PointerDeviceKind.mouse) {
      _longPress = Timer(kLongPressTimeout, () {
        _longPressRecognized = true;
        final point = _pointers[event.pointer];
        if (point == null) return;
        final position = _positionAt(viewport, point);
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
      _clearInspection();
      _tapOrigin = null;
      _interacting.value = true;
      _camera.moveFocalPoint(
        viewport,
        start ?? previous,
        current,
        deferNotification: true,
      );
    } else if (_pointers.length == 2) {
      _interacting.value = true;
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
        deferNotification: true,
      );
    }
  }

  void _pointerUp(PointerUpEvent event, Size viewport) {
    if (_pointers.remove(event.pointer) == null) return;
    if (_pointers.isEmpty) _finishInteraction();
    _longPress?.cancel();
    final origin = _tapOrigin;
    _tapOrigin = null;
    if (origin == null ||
        _longPressRecognized ||
        (event.localPosition - origin).distanceSquared > _tapSlopSquared) {
      return;
    }

    final position = _positionAt(viewport, event.localPosition);
    if (position == null) return;
    if (_matchesFilter(position)) {
      switch (position) {
        case final AdmissionZone zone when widget.selection.canEdit(zone):
          widget.onEditAdmission(zone);
          return;
        case final SeatPosition seat:
          widget.selection.toggle(seat.id);
        default:
          break;
      }
    }
    if (event.kind == PointerDeviceKind.mouse) {
      _hoverAt(event.localPosition, viewport);
    } else {
      _inspection.showOnTouch(position);
    }
  }

  void _pointerCancel(PointerCancelEvent event) {
    if (_pointers.remove(event.pointer) != null) {
      if (_pointers.isEmpty) _finishInteraction();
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
    dismissInformation();
    _stopReset();
    _tapOrigin = null;
    _interacting.value = true;
    _camera.moveFocalPoint(
      viewport,
      focalPoint,
      focalPoint,
      scaleBy: scaleBy,
      deferNotification: true,
    );
    _wheelIdle?.cancel();
    _wheelIdle = Timer(const Duration(milliseconds: 140), () {
      _wheelIdle = null;
      if (_pointers.isEmpty) _finishInteraction();
    });
  }

  void _stopReset() {
    if (_reset.isAnimating) setState(_reset.stop);
  }

  void _resetView(Size viewport) {
    _finishInteraction();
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
    widget.filter.removeListener(_changeSpotlight);
    _pageScroll?.removeListener(_onPageScroll);
    _camera.removeListener(_clearInspection);
    _longPress?.cancel();
    _locatorTimer?.cancel();
    _wheelIdle?.cancel();
    _reset.dispose();
    _painter.dispose();
    _interacting.dispose();
    _camera.dispose();
    _pulse.dispose();
    _spotlight.dispose();
    _locatorOpacity.dispose();
    _locatedId.dispose();
    _inspection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final venue = widget.selection.venue;
    final screenSize = MediaQuery.sizeOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final viewport = Size(
          width,
          constraints.hasBoundedHeight
              ? constraints.maxHeight
              : width / venue.size.aspectRatio,
        );
        if (!_viewport.isEmpty &&
            (_viewport != viewport || _screenSize != screenSize)) {
          final screenChanged = _screenSize != screenSize;
          _viewportRelayout = screenChanged;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _viewportRelayout = false;
            if (screenChanged) {
              dismissInformation();
            } else {
              _inspection.clearHover();
            }
          });
        }
        _viewport = viewport;
        _screenSize = screenSize;
        return SizedBox.fromSize(
          size: viewport,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                label:
                    'Sơ đồ ${StelliaEvent.venue}, ${venue.targets.length} đối tượng đặt vé',
                image: true,
                child: ListenableBuilder(
                  listenable: _inspectionChanges,
                  builder: (context, child) {
                    final hovered = _inspection.hovered;
                    final canTap =
                        hovered != null &&
                        _matchesFilter(hovered) &&
                        switch (hovered) {
                          final SeatPosition seat => widget.selection.canSelect(
                            seat,
                          ),
                          final AdmissionZone zone => widget.selection.canEdit(
                            zone,
                          ),
                        };
                    return MouseRegion(
                      cursor: canTap
                          ? SystemMouseCursors.click
                          : SystemMouseCursors.basic,
                      onEnter: (event) =>
                          _hoverAt(event.localPosition, viewport),
                      onHover: (event) =>
                          _hoverAt(event.localPosition, viewport),
                      onExit: (_) => _inspection.clearHover(),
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
                        child: CustomPaint(key: _canvasKey, painter: _painter),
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
                    onPressed: () {
                      dismissInformation();
                      _resetView(viewport);
                    },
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
                    // Rotation may reparent the Canvas before its new ancestors
                    // have layout data for global-to-local conversion.
                    if (_viewportRelayout) return const SizedBox.shrink();
                    final locatedId = _locatedId.value;
                    final position = locatedId == null
                        ? _inspection.details
                        : widget.selection.targetById(locatedId);
                    if (position == null) return const SizedBox.shrink();
                    final visible = _pageViewport().intersect(
                      Offset.zero & viewport,
                    );
                    final seat = _seatInViewport(position, viewport);
                    if (visible.isEmpty || !visible.overlaps(seat)) {
                      return const SizedBox.shrink();
                    }
                    final bubble = SeatInfoBubble(
                      position: position,
                      selection: widget.selection,
                      viewport: visible,
                      seat: seat,
                      anchor: _camera
                          .transformFor(viewport)
                          .worldToViewport(position.anchor),
                      avoid: _camera.isAtFit(viewport)
                          ? null
                          : Rect.fromLTWH(
                              viewport.width - 56,
                              viewport.height - 56,
                              50,
                              50,
                            ),
                    );
                    return locatedId == null
                        ? bubble
                        : FadeTransition(
                            opacity: _locatorOpacity,
                            child: bubble,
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
          backgroundColor: const Color(0xF3242039),
          foregroundColor: StelliaPalette.lavender,
          side: const BorderSide(color: Color(0xFF64557F)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
