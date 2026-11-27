import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../data/venue.dart';
import '../seat_selection_controller.dart';
import 'seat_map_camera.dart';
import 'seat_map_inspection.dart';

abstract final class SeatMapColors {
  static const lavender = Color(0xFFB9AFEA);
  static const pink = Color(0xFFF1CFDE);
  static const booked = Color(0xFF454C63);
  static const owned = Color(0xFFE1AA9D);
  static const locked = Color(0xFF768098);
  static const panel = Color(0xFF1C2035);
  static const border = Color(0xFF363B54);
  static const secondaryText = Color(0xFFBBC0D6);
}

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

  late final Path _stage = _bandPath(venue.mainStage);
  late final List<Path> _sections = [
    for (final section in venue.sections) _bandPath(section.band),
  ];
  late final List<_PositionMark> _positions = [
    for (final position in venue.positions) _PositionMark(position),
  ];
  late final List<_Label> _labels = [
    _Label(
      'SÂN KHẤU CHÍNH',
      venue.mainStage.edges.center,
      color: const Color(0xFF17192D),
      fontSize: 10,
      fontWeight: FontWeight.w700,
    ),
    for (final section in venue.sections)
      _Label(
        section.label,
        Offset(section.band.edges.center.dx, section.band.topAt(0.5) + 9),
        color: SeatMapColors.secondaryText,
        fontSize: 8.5,
      ),
    _Label(
      'LỐI VÀO',
      venue.entrance,
      color: SeatMapColors.secondaryText,
      fontSize: 8.5,
    ),
  ];

  final _sectionFill = Paint()..color = const Color(0xFF191C30);
  final _sectionOutline = Paint()
    ..color = const Color(0xFF2D3149)
    ..style = PaintingStyle.stroke;
  final _stageFill = Paint()..color = const Color(0xFFA59BD0);
  final _catwalkFill = Paint()..color = const Color(0xFF34324E);
  final _catwalkOutline = Paint()
    ..color = SeatMapColors.lavender
    ..style = PaintingStyle.stroke;
  final _satelliteFill = Paint()..color = const Color(0xFF23263E);
  final _satelliteOutline = Paint()
    ..color = SeatMapColors.lavender
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.5;
  final _positionPaint = Paint();
  final _hoverOutline = Paint()
    ..color = const Color(0xFFE4DAFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  final _ownedOutline = Paint()
    ..color = SeatMapColors.owned
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final _dimOwnedOutline = Paint()
    ..color = SeatMapColors.owned.withAlpha(165)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final _locateOutline = Paint()
    ..color = SeatMapColors.pink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  static final _dimSelected = SeatMapColors.pink.withAlpha(160);
  static final _dimBooked = SeatMapColors.booked.withAlpha(110);
  final _glyphPaint = Paint()
    ..color = const Color(0xFF25283C)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.25
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final _selectedGlyph = Path()
    ..moveTo(-2.1, 0)
    ..lineTo(-0.6, 1.5)
    ..lineTo(2.3, -1.5);
  final _lockedGlyph = Path()
    ..moveTo(-1.65, -1.65)
    ..lineTo(1.65, 1.65)
    ..moveTo(1.65, -1.65)
    ..lineTo(-1.65, 1.65);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final transform = camera.transformFor(size);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(transform.origin.dx, transform.origin.dy);
    canvas.scale(transform.scale);

    for (final section in _sections) {
      canvas.drawPath(section, _sectionFill);
      canvas.drawPath(section, _sectionOutline);
    }
    canvas.drawRect(venue.catwalk, _catwalkFill);
    canvas.drawRect(venue.catwalk, _catwalkOutline);
    canvas.drawPath(_stage, _stageFill);
    canvas.drawOval(venue.satelliteStage, _satelliteFill);
    canvas.drawOval(venue.satelliteStage, _satelliteOutline);

    final selectedIds = selection.selectedIds;
    final zone = filter.value;
    final target = locatedId.value;
    final hovered = inspection.hovered;
    Offset? locateCenter;
    for (final mark in _positions) {
      final position = mark.position;
      final selected = selectedIds.contains(position.id);
      final owned = selection.isPurchased(position.id);
      final located = target == position.id;
      final dim = zone != null && zone != position.zone && !located;
      _positionPaint.color = selected
          ? (dim ? _dimSelected : SeatMapColors.pink)
          : owned
          ? (dim ? _dimBooked : SeatMapColors.booked)
          : (dim ? mark.dimColor : mark.color);
      final roundedBounds = position.roundedBounds;
      if (roundedBounds == null) {
        canvas.drawOval(position.bounds, _positionPaint);
      } else {
        canvas.drawRRect(roundedBounds, _positionPaint);
      }
      if (owned) {
        canvas.drawRRect(
          mark.hoverBounds,
          dim ? _dimOwnedOutline : _ownedOutline,
        );
      }
      final glyph = selected
          ? _selectedGlyph
          : position.availability == SeatAvailability.locked
          ? _lockedGlyph
          : null;
      if (glyph != null) {
        canvas.save();
        canvas.translate(mark.center.dx, mark.center.dy);
        canvas.drawPath(glyph, _glyphPaint);
        canvas.restore();
      }
      if (identical(hovered, position) &&
          !dim &&
          selection.canSelect(position)) {
        canvas.drawRRect(mark.hoverBounds, _hoverOutline);
      }
      if (located) locateCenter = mark.center;
    }
    for (final label in _labels) {
      label.text.paint(canvas, label.topLeft);
    }
    if (locateCenter != null) {
      final radius = 9 + 2.5 * math.sin(pulse.value * math.pi * 6);
      canvas.drawCircle(locateCenter, radius, _locateOutline);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SeatMapPainter oldDelegate) {
    return oldDelegate.camera != camera ||
        oldDelegate.selection != selection ||
        oldDelegate.filter != filter ||
        oldDelegate.inspection != inspection ||
        oldDelegate.locatedId != locatedId ||
        oldDelegate.pulse != pulse;
  }

  void dispose() {
    for (final label in _labels) {
      label.text.dispose();
    }
  }
}

Path _bandPath(CurvedBand band) {
  final edge = band.edges;
  return Path()
    ..moveTo(edge.left, edge.top)
    ..quadraticBezierTo(
      edge.center.dx,
      edge.top + 2 * band.topBow,
      edge.right,
      edge.top,
    )
    ..lineTo(edge.right - band.bottomInset, edge.bottom)
    ..quadraticBezierTo(
      edge.center.dx,
      edge.bottom + 2 * band.bottomBow,
      edge.left + band.bottomInset,
      edge.bottom,
    )
    ..close();
}

class _PositionMark {
  _PositionMark(this.position)
    : center = position.bounds.center,
      color = switch (position.availability) {
        SeatAvailability.locked => SeatMapColors.locked,
        SeatAvailability.booked => SeatMapColors.booked,
        SeatAvailability.available => switch (position.zone) {
          SeatZone.standing => const Color(0xFFADC4ED),
          SeatZone.vip => SeatMapColors.lavender,
          SeatZone.standard => const Color(0xFF97A7CA),
        },
      } {
    dimColor = color.withAlpha(95);
    hoverBounds =
        (position.roundedBounds ??
                RRect.fromRectXY(
                  position.bounds,
                  position.bounds.width / 2,
                  position.bounds.height / 2,
                ))
            .inflate(1);
  }
  final SeatPosition position;
  final Offset center;
  final Color color;
  late final Color dimColor;
  late final RRect hoverBounds;
}

class _Label {
  factory _Label(
    String label,
    Offset center, {
    required Color color,
    required double fontSize,
    FontWeight fontWeight = FontWeight.w500,
  }) {
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return _Label._(text, center - Offset(text.width / 2, text.height / 2));
  }

  const _Label._(this.text, this.topLeft);

  final TextPainter text;
  final Offset topLeft;
}
