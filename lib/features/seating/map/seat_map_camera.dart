import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

class SeatMapTransform {
  const SeatMapTransform({
    required this.viewport,
    required this.scale,
    required this.origin,
  });

  final Size viewport;
  final double scale;
  final Offset origin;

  Offset worldToViewport(Offset world) => origin + world * scale;
  Offset viewportToWorld(Offset local) => (local - origin) / scale;
}

class SeatMapCamera extends ChangeNotifier {
  SeatMapCamera(this.venueSize) : _worldCenter = venueSize.center(Offset.zero);

  static const minZoom = 1.0;
  static const maxZoom = 5.0;

  final Size venueSize;
  Offset _worldCenter;
  double _zoom = minZoom;
  int? _pendingFrame;
  static const _coalescing = bool.fromEnvironment(
    'STELLIA_FRAME_COALESCING',
    defaultValue: true,
  );

  double get zoom => _zoom;

  SeatMapTransform transformFor(Size viewport) =>
      _transform(viewport, _worldCenter, _zoom);

  bool isAtFit(Size viewport) {
    if (viewport.isEmpty) return true;
    final current = transformFor(viewport);
    final fitted = _transform(viewport, venueSize.center(Offset.zero), minZoom);
    const relativeScaleTolerance = 1e-6;
    const originTolerance = 0.01; // Logical pixels.
    return (current.scale - fitted.scale).abs() <=
            fitted.scale * relativeScaleTolerance &&
        (current.origin - fitted.origin).distanceSquared <=
            originTolerance * originTolerance;
  }

  /// Keeps the previous focal point's world position under the new focal point
  /// wherever the venue bounds allow it.
  void moveFocalPoint(
    Size viewport,
    Offset previous,
    Offset next, {
    double scaleBy = 1,
    bool deferNotification = false,
  }) {
    if (viewport.isEmpty) return;
    final world = transformFor(viewport).viewportToWorld(previous);
    final zoom = (_zoom * scaleBy).clamp(minZoom, maxZoom);
    final scale = _fittedScale(viewport) * zoom;
    final viewportCenter = viewport.center(Offset.zero);
    final targetCenter = world + (viewportCenter - next) / scale;
    final boundedCenter = _transform(
      viewport,
      targetCenter,
      zoom,
    ).viewportToWorld(viewportCenter);
    setPose(boundedCenter, zoom, deferNotification: deferNotification);
  }

  void setPose(
    Offset worldCenter,
    double requestedZoom, {
    bool deferNotification = false,
  }) {
    final zoom = requestedZoom.clamp(minZoom, maxZoom);
    if (_worldCenter == worldCenter && _zoom == zoom) return;
    _worldCenter = worldCenter;
    _zoom = zoom;
    if (deferNotification && _coalescing) {
      // Update the pose synchronously so consecutive pointer events compose
      // correctly. Only listener notifications are deferred to the next frame.
      _pendingFrame ??= SchedulerBinding.instance.scheduleFrameCallback((_) {
        _pendingFrame = null;
        notifyListeners();
      });
    } else {
      _cancelPendingFrame();
      notifyListeners();
    }
  }

  void _cancelPendingFrame() {
    final frame = _pendingFrame;
    if (frame == null) return;
    SchedulerBinding.instance.cancelFrameCallbackWithId(frame);
    _pendingFrame = null;
  }

  // Deliver the last pose before a gesture ends or a new interaction begins.
  void flushPendingNotification() {
    if (_pendingFrame == null) return;
    _cancelPendingFrame();
    notifyListeners();
  }

  @override
  void dispose() {
    _cancelPendingFrame();
    super.dispose();
  }

  SeatMapTransform _transform(Size viewport, Offset worldCenter, double zoom) {
    final scale = _fittedScale(viewport) * zoom;
    final desiredOrigin = viewport.center(Offset.zero) - worldCenter * scale;
    return SeatMapTransform(
      viewport: viewport,
      scale: scale,
      origin: Offset(
        _boundedOrigin(
          desiredOrigin.dx,
          viewport.width,
          venueSize.width * scale,
        ),
        _boundedOrigin(
          desiredOrigin.dy,
          viewport.height,
          venueSize.height * scale,
        ),
      ),
    );
  }

  double _fittedScale(Size viewport) => math.min(
    viewport.width / venueSize.width,
    viewport.height / venueSize.height,
  );

  double _boundedOrigin(double desired, double viewport, double extent) {
    return extent <= viewport
        ? (viewport - extent) / 2
        : desired.clamp(viewport - extent, 0.0);
  }
}
