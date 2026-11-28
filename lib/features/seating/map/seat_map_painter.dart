import 'dart:math' as math;
import 'dart:ui' show Picture;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../../design/stellia_style.dart';
import '../data/venue.dart';
import '../seat_selection_controller.dart';
import 'arena_art.dart';
import 'seat_map_camera.dart';
import 'seat_map_inspection.dart';

class SeatMapPainter extends CustomPainter {
  SeatMapPainter(
    this.camera,
    this.selection,
    this.filter,
    this.inspection,
    this.locatedId,
    this.pulse,
  ) : venue = selection.venue,
      super(
        repaint: Listenable.merge([
          camera,
          selection,
          filter,
          inspection,
          locatedId,
          pulse,
        ]),
      );

  final SeatMapCamera camera;
  final SeatSelectionController selection;
  final ValueListenable<SeatZone?> filter;
  final SeatMapInspection inspection;
  final ValueListenable<String?> locatedId;
  final Animation<double> pulse;
  final Venue venue;

  late final _art = ArenaArt(venue);
  Picture? _arena;
  late final _marks = [for (final seat in venue.positions) _SeatMark(seat)];
  final _fill = Paint();
  final _detail = Paint();
  final _zoneOutline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  final _hoverOutline = _outline(const Color(0xFFE4EDFF), 1.05);
  final _selectedOutline = _outline(const Color(0xC9F5C5DF), 0.75);
  final _halo = _outline(const Color(0x43F7A8CE), 2.6);
  final _ownedOutline = _outline(StelliaPalette.owned, 1.55);
  final _dimOwnedOutline = _outline(const Color(0xA7E6AC9D), 1.55);
  final _locateOutline = _outline(StelliaPalette.pink, 1.3);
  final _locateHalo = _outline(const Color(0x59F3BFD7), 0.9);
  final _glyph = _outline(const Color(0xFF2B203D), 1.25)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final _check = Path()
    ..moveTo(-2.05, 0)
    ..lineTo(-0.6, 1.45)
    ..lineTo(2.25, -1.45);
  final _lock = Path()
    ..moveTo(-1.6, -1.6)
    ..lineTo(1.6, 1.6)
    ..moveTo(1.6, -1.6)
    ..lineTo(-1.6, 1.6);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final transform = camera.transformFor(size);
    final visible = Rect.fromPoints(
      transform.viewportToWorld(Offset.zero),
      transform.viewportToWorld(size.bottomRight(Offset.zero)),
    );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(transform.origin.dx, transform.origin.dy);
    canvas.scale(transform.scale);
    canvas.drawPicture(_arena ??= _art.record());

    final active = filter.value;
    if (active != null) {
      _zoneOutline.color = _filteredOutline[active]!;
      for (final (index, section) in venue.sections.indexed) {
        if (section.zone == active) {
          canvas.drawPath(_art.sections[index], _zoneOutline);
        }
      }
    }

    final selectedIds = selection.selectedIds;
    final target = locatedId.value;
    final hovered = inspection.hovered;
    Offset? locateCenter;
    for (final mark in _marks) {
      final seat = mark.position;
      final located = target == seat.id;
      if (!located && !visible.overlaps(mark.paintBounds)) continue;
      final dim = active != null && active != seat.zone && !located;
      final selected = selectedIds.contains(seat.id);
      final owned = selection.isPurchased(seat.id);
      final available =
          !owned && seat.availability == SeatAvailability.available;
      final hover =
          identical(hovered, seat) && !dim && selection.canSelect(seat);

      if (selected && !dim) canvas.drawRRect(mark.glow, _halo);
      _fill.color = selected
          ? (dim ? _dimSelected : StelliaPalette.pink)
          : owned
          ? (dim ? _dimBooked : StelliaPalette.booked)
          : (dim ? mark.dimColor : mark.color);
      final rounded = seat.roundedBounds;
      if (rounded == null) {
        canvas.drawOval(seat.bounds, _fill);
      } else {
        canvas.drawRRect(rounded, _fill);
      }
      if (available && !selected && !dim) _seatDetail(canvas, mark);
      if (owned) {
        canvas.drawRRect(mark.outline, dim ? _dimOwnedOutline : _ownedOutline);
      } else if (selected && !dim) {
        canvas.drawRRect(mark.outline, _selectedOutline);
      }
      if (selected || seat.availability == SeatAvailability.locked) {
        canvas.save();
        canvas.translate(mark.center.dx, mark.center.dy);
        canvas.drawPath(selected ? _check : _lock, _glyph);
        canvas.restore();
      }
      if (hover) canvas.drawRRect(mark.outline, _hoverOutline);
      if (located) locateCenter = mark.center;
    }
    if (locateCenter != null) {
      final wave = (math.sin(pulse.value * math.pi * 6) + 1) / 2;
      canvas.drawCircle(locateCenter, 9 + wave * 2.5, _locateOutline);
      canvas.drawCircle(locateCenter, 12 + wave * 3.5, _locateHalo);
    }
    canvas.restore();
  }

  void _seatDetail(Canvas canvas, _SeatMark mark) {
    _detail.color = mark.shadow;
    canvas.drawRRect(mark.cushion, _detail);
    if (mark.arms case final Path arms) {
      _detail.color = const Color(0xDDE3D9FF);
      canvas.drawPath(arms, _detail);
    }
  }

  @override
  bool shouldRepaint(covariant SeatMapPainter oldDelegate) =>
      oldDelegate.camera != camera ||
      oldDelegate.selection != selection ||
      oldDelegate.filter != filter ||
      oldDelegate.inspection != inspection ||
      oldDelegate.locatedId != locatedId ||
      oldDelegate.pulse != pulse;

  void dispose() => _arena?.dispose();

  static const _dimSelected = Color(0xA3F3BFD7);
  static const _dimBooked = Color(0x59505771);
  static const _filteredOutline = {
    SeatZone.standing: Color(0xAF9DC9F5),
    SeatZone.vip: Color(0xAFC2B0F4),
    SeatZone.standard: Color(0xAF98AECC),
  };
}

Paint _outline(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

class _SeatMark {
  _SeatMark(this.position)
    : center = position.bounds.center,
      color = switch (position.availability) {
        SeatAvailability.locked => StelliaPalette.locked,
        SeatAvailability.booked => StelliaPalette.booked,
        SeatAvailability.available => switch (position.zone) {
          SeatZone.standing => StelliaPalette.moonlight,
          SeatZone.vip => StelliaPalette.lavender,
          SeatZone.standard => StelliaPalette.silverBlue,
        },
      },
      shadow = switch (position.zone) {
        SeatZone.standing => const Color(0xFF5881B0),
        SeatZone.vip => const Color(0xFF957FC5),
        SeatZone.standard => const Color(0xFF6C83A2),
      } {
    final bounds = position.bounds;
    final shell =
        position.roundedBounds ??
        RRect.fromRectAndRadius(bounds, Radius.circular(bounds.width / 2));
    outline = shell.inflate(1);
    glow = shell.inflate(1.4);
    paintBounds = bounds.inflate(4);
    dimColor = color.withAlpha(79);
    cushion = switch (position.zone) {
      SeatZone.standing => RRect.fromRectAndRadius(
        Rect.fromCircle(center: center, radius: 1.25),
        const Radius.circular(1.25),
      ),
      SeatZone.vip => RRect.fromRectAndRadius(
        Rect.fromLTRB(
          bounds.left + 2.15,
          bounds.top + 2.1,
          bounds.right - 2.15,
          bounds.bottom - 0.7,
        ),
        const Radius.circular(1.4),
      ),
      SeatZone.standard => RRect.fromRectAndRadius(
        Rect.fromLTRB(
          bounds.left + 0.55,
          bounds.bottom - 2,
          bounds.right - 0.55,
          bounds.bottom - 0.5,
        ),
        const Radius.circular(0.6),
      ),
    };
    if (position.zone == SeatZone.vip) {
      arms = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bounds.left + 0.55, bounds.top + 2.35, 1.05, 4.25),
            const Radius.circular(0.5),
          ),
        )
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bounds.right - 1.6, bounds.top + 2.35, 1.05, 4.25),
            const Radius.circular(0.5),
          ),
        );
    }
  }

  final SeatPosition position;
  final Offset center;
  final Color color;
  final Color shadow;
  late final Color dimColor;
  late final RRect outline;
  late final RRect glow;
  late final Rect paintBounds;
  late final RRect cushion;
  Path? arms;
}
