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
  Offset? _tapOrigin;
  Timer? _longPress;
  Timer? _locatorTimer;
  SeatPosition? _pendingLocate;
  ScrollPosition? _pageScroll;
  Rect _locatorViewport = Rect.zero;
  Size _viewport = Size.zero;

  @override
  void initState() {
    super.initState();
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
    widget.filter.addListener(_clearInspection);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (identical(position, _pageScroll)) return;
    _pageScroll?.removeListener(_onPageScroll);
    _pageScroll = position;
    _pageScroll?.addListener(_onPageScroll);
  }

  void _onPageScroll() {
    if (_locatedId.value != null) dismissLocator();
  }

  void locate(String id) {
    final position = widget.selection.positionById(id);
    if (_viewport.isEmpty || position == null) return;
    dismissLocator();
    _clearInspection();
    _pendingLocate = position;
    if (_reset.isAnimating) return;
    if (!_camera.isAtFit(_viewport)) {
      _resetView(_viewport);
    } else {
      _showLocator();
    }
  }

  void dismissLocator() {
    _pendingLocate = null;
    _locatorTimer?.cancel();
    _pulse.stop();
    _locatorOpacity.stop();
    _locatedId.value = null;
  }

  Rect _seatInViewport(SeatPosition position, Size viewport) {
    final transform = _camera.transformFor(viewport);
    return Rect.fromPoints(
      transform.worldToViewport(position.bounds.topLeft),
      transform.worldToViewport(position.bounds.bottomRight),
    );
  }

  Rect _pageViewport() {
    final canvas = context.findRenderObject();
    final page = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (canvas is RenderBox && page is RenderBox && page.hasSize) {
      return canvas.globalToLocal(page.localToGlobal(Offset.zero)) & page.size;
    }
    return Offset.zero & _viewport;
  }

  void _showLocator({bool canReveal = true}) {
    final position = _pendingLocate;
    if (position == null) return;
    final page = _pageViewport();
    final visible = page.intersect(Offset.zero & _viewport);
    final target = _seatInViewport(position, _viewport);
    final scroll = _pageScroll;
    if (canReveal &&
        !visible.contains(target.center) &&
        scroll != null &&
        scroll.hasContentDimensions) {
      final offset = (scroll.pixels + target.center.dy - page.center.dy).clamp(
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
    if (!visible.contains(target.center)) return;
    _locatorViewport = visible;
    _locatorOpacity.value = 1;
    _locatedId.value = position.id;
    _pulse.forward(from: 0);
    _locatorTimer = Timer(const Duration(seconds: 3), _locatorOpacity.reverse);
  }

  SeatPosition? _positionAt(Size viewport, Offset local) => hitTestPosition(
    widget.selection.venue,
    _camera.transformFor(viewport),
    local,
  );

  bool _matchesFilter(SeatPosition position) =>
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

  void _pointerDown(PointerDownEvent event, Size viewport) {
    if (event.buttons != kPrimaryButton) return;
    dismissLocator();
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
    dismissLocator();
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
    _pageScroll?.removeListener(_onPageScroll);
    _camera.removeListener(_clearInspection);
    _longPress?.cancel();
    _locatorTimer?.cancel();
    _reset.dispose();
    _painter.dispose();
    _camera.dispose();
    _pulse.dispose();
    _locatorOpacity.dispose();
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
            if (mounted) {
              _clearInspection();
              dismissLocator();
            }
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
                    onPressed: () {
                      dismissLocator();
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
                    final located = widget.selection.positionById(
                      _locatedId.value ?? '',
                    );
                    if (located != null) {
                      return FadeTransition(
                        opacity: _locatorOpacity,
                        child: CustomSingleChildLayout(
                          delegate: _LocatorLayout(
                            _locatorViewport,
                            _seatInViewport(located, viewport),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 240),
                              child: _SeatDetails(
                                position: located,
                                selection: widget.selection,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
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

class _LocatorLayout extends SingleChildLayoutDelegate {
  _LocatorLayout(Rect viewport, this.seat) : bounds = viewport.deflate(8);

  static const _gap = 12.0;
  final Rect bounds;
  final Rect seat;

  double get _above => seat.top - _gap - bounds.top;
  double get _below => bounds.bottom - seat.bottom - _gap;
  bool get _placeAbove => _above >= 96 || _above >= _below;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(0, math.min(240, bounds.width)),
        maxHeight: math.max(0, _placeAbove ? _above : _below),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    if (childSize.isEmpty) return bounds.topLeft;
    final x = (seat.center.dx - childSize.width / 2).clamp(
      bounds.left,
      bounds.right - childSize.width,
    );
    final y = _placeAbove
        ? seat.top - _gap - childSize.height
        : seat.bottom + _gap;
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_LocatorLayout oldDelegate) =>
      oldDelegate.bounds != bounds || oldDelegate.seat != seat;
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
        selection.isPurchased(position.id) ? 'Đã đặt · Vé của bạn' : 'Đã đặt',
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
