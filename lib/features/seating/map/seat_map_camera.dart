import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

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
    setPose(boundedCenter, zoom);
  }

  void setPose(Offset worldCenter, double requestedZoom) {
    final zoom = requestedZoom.clamp(minZoom, maxZoom);
    if (_worldCenter == worldCenter && _zoom == zoom) return;
    _worldCenter = worldCenter;
    _zoom = zoom;
    notifyListeners();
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
