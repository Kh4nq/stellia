import 'dart:ui';

export 'ticket_motion_native.dart'
    if (dart.library.js_interop) 'ticket_motion_web.dart';

/// Calibrates against the first valid reading in each screen orientation.
class TicketMotionFilter {
  Offset? _baseline;
  int? _rotation;
  Offset _filtered = Offset.zero;

  void reset() {
    _baseline = null;
    _filtered = Offset.zero;
  }

  Offset? add(double x, double y, int rotation) {
    if (!x.isFinite || !y.isFinite) return null;
    final reading = Offset(x, y);
    if (_rotation != rotation || _baseline == null) {
      _rotation = rotation;
      _baseline = reading;
      return _filtered = Offset.zero;
    }
    double relative(double value) =>
        (((value + 180) % 360 - 180) / 38).clamp(-1.0, 1.0) * .52;
    final delta = reading - _baseline!;
    final raw = Offset(relative(delta.dx), relative(delta.dy));
    final screen = switch (rotation % 360) {
      90 => Offset(raw.dy, -raw.dx),
      180 => -raw,
      270 => Offset(-raw.dy, raw.dx),
      _ => raw,
    };
    return _filtered = Offset.lerp(_filtered, screen, .17)!;
  }
}
