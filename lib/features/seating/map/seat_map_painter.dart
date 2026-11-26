import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../data/venue.dart';

abstract final class SeatMapColors {
  static const lavender = Color(0xFFB9AFEA);
  static const pink = Color(0xFFF1CFDE);
  static const booked = Color(0xFF454C63);
  static const locked = Color(0xFF768098);
  static const panel = Color(0xFF1C2035);
  static const border = Color(0xFF363B54);
  static const secondaryText = Color(0xFFBBC0D6);
}

class SeatMapPainter extends CustomPainter {
  SeatMapPainter(this.venue, Set<String> selectedIds)
    : _selectedIds = Set.unmodifiable(selectedIds),
      _stage = _bandPath(venue.mainStage),
      _sections = [
        for (final section in venue.sections) _bandPath(section.band),
      ],
      _positions = [
        for (final position in venue.positions)
          _PositionMark(position, selectedIds.contains(position.id)),
      ],
      _labels = [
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

  final Venue venue;
  final Set<String> _selectedIds;
  final Path _stage;
  final List<Path> _sections;
  final List<_PositionMark> _positions;
  final List<_Label> _labels;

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
  final _glyphPaint = Paint()
    ..color = const Color(0xFF25283C)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.25
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / venue.size.width,
      size.height / venue.size.height,
    );
    canvas.save();
    canvas.translate(
      (size.width - venue.size.width * scale) / 2,
      (size.height - venue.size.height * scale) / 2,
    );
    canvas.scale(scale);

    for (final section in _sections) {
      canvas.drawPath(section, _sectionFill);
      canvas.drawPath(section, _sectionOutline);
    }
    canvas.drawRect(venue.catwalk, _catwalkFill);
    canvas.drawRect(venue.catwalk, _catwalkOutline);
    canvas.drawPath(_stage, _stageFill);
    canvas.drawOval(venue.satelliteStage, _satelliteFill);
    canvas.drawOval(venue.satelliteStage, _satelliteOutline);

    for (final position in _positions) {
      _positionPaint.color = position.color;
      final roundedBounds = position.roundedBounds;
      if (roundedBounds == null) {
        canvas.drawOval(position.bounds, _positionPaint);
      } else {
        canvas.drawRRect(roundedBounds, _positionPaint);
      }
      final glyph = position.glyph;
      if (glyph != null) canvas.drawPath(glyph, _glyphPaint);
    }
    for (final label in _labels) {
      label.text.paint(canvas, label.topLeft);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SeatMapPainter oldDelegate) {
    return oldDelegate.venue != venue ||
        !setEquals(oldDelegate._selectedIds, _selectedIds);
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
  factory _PositionMark(SeatPosition position, bool previewSelected) {
    final bounds = position.bounds;
    final selected =
        previewSelected && position.availability == SeatAvailability.available;
    final center = bounds.center;
    final color = switch (position.availability) {
      SeatAvailability.locked => SeatMapColors.locked,
      SeatAvailability.booked => SeatMapColors.booked,
      SeatAvailability.available when selected => SeatMapColors.pink,
      SeatAvailability.available => switch (position.zone) {
        SeatZone.standing => const Color(0xFFADC4ED),
        SeatZone.vip => SeatMapColors.lavender,
        SeatZone.standard => const Color(0xFF97A7CA),
      },
    };
    final Path? glyph;
    if (selected) {
      glyph = Path()
        ..moveTo(center.dx - 2.1, center.dy)
        ..lineTo(center.dx - 0.6, center.dy + 1.5)
        ..lineTo(center.dx + 2.3, center.dy - 1.5);
    } else if (position.availability == SeatAvailability.locked) {
      glyph = Path()
        ..moveTo(center.dx - 1.65, center.dy - 1.65)
        ..lineTo(center.dx + 1.65, center.dy + 1.65)
        ..moveTo(center.dx + 1.65, center.dy - 1.65)
        ..lineTo(center.dx - 1.65, center.dy + 1.65);
    } else {
      glyph = null;
    }

    return _PositionMark._(
      bounds,
      color,
      glyph,
      position.zone == SeatZone.standing
          ? null
          : RRect.fromRectXY(bounds, 1.8, 1.8),
    );
  }

  const _PositionMark._(
    this.bounds,
    this.color,
    this.glyph,
    this.roundedBounds,
  );

  final Rect bounds;
  final Color color;
  final Path? glyph;
  final RRect? roundedBounds;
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
