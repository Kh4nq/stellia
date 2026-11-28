import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../design/stellia_style.dart';
import '../data/venue.dart';

class ArenaArt {
  ArenaArt(this.venue)
    : sections = [for (final section in venue.sections) _band(section.band)];

  final Venue venue;
  final List<Path> sections;

  ui.Picture record() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & venue.size);
    _concourse(canvas);
    _sectionTiers(canvas);
    _stages(canvas);
    _entry(canvas);
    return recorder.endRecording();
  }

  void _concourse(Canvas canvas) {
    final rim = Path()
      ..moveTo(61, 36)
      ..quadraticBezierTo(180, 14, 299, 36)
      ..cubicTo(324, 42, 326, 94, 341, 131)
      ..quadraticBezierTo(357, 172, 357, 222)
      ..lineTo(357, 339)
      ..quadraticBezierTo(357, 369, 328, 383)
      ..quadraticBezierTo(180, 420, 32, 383)
      ..quadraticBezierTo(3, 369, 3, 339)
      ..lineTo(3, 222)
      ..quadraticBezierTo(3, 172, 19, 131)
      ..cubicTo(34, 94, 36, 42, 61, 36)
      ..close();
    final shadow = Paint()..color = const Color(0xFF0A0D1B);
    canvas.drawPath(rim.shift(const Offset(0, 5)), shadow);
    canvas.drawPath(
      rim,
      _ramp(rim.getBounds(), const [
        Color(0xFF322746),
        Color(0xFF1A1C34),
        Color(0xFF252B44),
      ]),
    );
    canvas.drawPath(rim, _stroke(const Color(0xFF4B4868), 0.9));
    final wash = Paint()
      ..shader = ui.Gradient.radial(const Offset(180, 54), 145, const [
        Color(0x405B4C90),
        Color(0x005B4C90),
      ]);
    canvas.drawPath(rim, wash);

    final walkways = Path()
      ..moveTo(18, 260)
      ..cubicTo(87, 275, 128, 275, 161, 264)
      ..quadraticBezierTo(180, 256, 199, 264)
      ..cubicTo(232, 275, 273, 275, 342, 260)
      ..moveTo(21, 365)
      ..quadraticBezierTo(180, 405, 339, 365)
      ..moveTo(90, 281)
      ..lineTo(90, 366)
      ..moveTo(269, 281)
      ..lineTo(269, 366)
      ..moveTo(180, 271)
      ..lineTo(180, 388);
    canvas.drawPath(walkways, _stroke(const Color(0xFF121529), 4));
    canvas.drawPath(walkways, _stroke(const Color(0xFF45445F), 0.8));
    final aisleLights = Paint()..color = const Color(0xFFA0A6CA);
    for (final offset in const [
      Offset(90, 288),
      Offset(90, 362),
      Offset(269, 288),
      Offset(269, 362),
      Offset(180, 284),
      Offset(180, 374),
      Offset(153, 389),
      Offset(207, 389),
      Offset(30, 122),
      Offset(330, 122),
      Offset(8, 240),
      Offset(352, 240),
    ]) {
      canvas.drawCircle(offset, 1, aisleLights);
    }
    final stars = Paint()..color = const Color(0x929F91C0);
    for (final (x, y, radius) in const [
      (21.0, 38.0, 0.9),
      (39.0, 22.0, 1.1),
      (27.0, 60.0, 0.65),
      (335.0, 31.0, 0.8),
      (321.0, 18.0, 0.7),
      (343.0, 55.0, 1.0),
      (19.0, 393.0, 0.65),
      (340.0, 401.0, 1.0),
    ]) {
      canvas.drawCircle(Offset(x, y), radius, stars);
    }
  }

  void _sectionTiers(Canvas canvas) {
    for (final (index, section) in venue.sections.indexed) {
      final path = sections[index];
      final band = section.band;
      final accent = switch (section.zone) {
        SeatZone.standing => StelliaPalette.moonlight,
        SeatZone.vip => StelliaPalette.lavender,
        SeatZone.standard => StelliaPalette.silverBlue,
      };
      final (top, bottom) = switch (section.zone) {
        SeatZone.standing => (const Color(0xFF263A53), const Color(0xFF1F2B42)),
        SeatZone.vip => (const Color(0xFF38334F), const Color(0xFF252640)),
        SeatZone.standard => (const Color(0xFF292F49), const Color(0xFF22263F)),
      };
      final riser = section.zone == SeatZone.standing ? 1.5 : 3.5;
      canvas.drawPath(
        path.shift(Offset(0, riser)),
        Paint()..color = Color.lerp(const Color(0xFF101326), accent, 0.15)!,
      );
      canvas.drawPath(path, _ramp(path.getBounds(), [top, bottom]));
      canvas.drawPath(path, _stroke(accent.withAlpha(103), 0.78));

      final edge = band.edges;
      final ledge = Path()
        ..moveTo(edge.left + 6, edge.top + 3)
        ..quadraticBezierTo(
          edge.center.dx,
          edge.top + 2 * band.topBow + 3,
          edge.right - 6,
          edge.top + 3,
        );
      canvas.drawPath(ledge, _stroke(accent.withAlpha(46), 0.75));
      if (section.zone != SeatZone.standing) {
        final lanes = Path();
        final seats = section.positions;
        final columns = section.columns;
        for (var i = columns; i < seats.length; i += columns) {
          final left = seats[i - columns].bounds.center;
          final next = seats[i].bounds.center;
          final railY = (left.dy + next.dy) / 2;
          lanes
            ..moveTo(edge.left + 9, railY)
            ..quadraticBezierTo(
              edge.center.dx,
              railY + band.topBow * 1.65,
              edge.right - 9,
              railY,
            );
        }
        canvas.drawPath(lanes, _stroke(accent.withAlpha(21), 0.7));
      }
      _caption(
        canvas,
        section.label.toUpperCase(),
        Offset(edge.center.dx, band.topAt(0.5) + 8.5),
        Color.lerp(accent, StelliaPalette.text, 0.33)!,
        7.05,
        spacing: 0.82,
      );
    }
  }

  void _stages(Canvas canvas) {
    final runway = venue.catwalk;
    final rail = RRect.fromRectAndRadius(runway, const Radius.circular(5));
    canvas.drawRRect(rail.inflate(2), Paint()..color = const Color(0xFF18172F));
    canvas.drawRRect(
      rail,
      _ramp(runway, const [Color(0xFF4E426C), Color(0xFF2F2D4C)]),
    );
    canvas.drawRRect(rail, _stroke(const Color(0xFF9C88CE), 1.05));
    final runLights = Paint()..color = const Color(0xB9F5C2D8);
    for (var y = runway.top + 13; y < runway.bottom - 15; y += 11) {
      canvas.drawCircle(Offset(runway.left + 2.7, y), 0.67, runLights);
      canvas.drawCircle(Offset(runway.right - 2.7, y), 0.67, runLights);
    }

    final stage = _band(venue.mainStage);
    final stageRect = stage.getBounds();
    canvas.drawPath(
      stage.shift(const Offset(0, 4)),
      Paint()..color = const Color(0xFF4A3868),
    );
    canvas.drawPath(
      stage,
      _ramp(stageRect, const [
        Color(0xFFB3A3E7),
        Color(0xFFE3BFD9),
        Color(0xFF9983CA),
      ]),
    );
    canvas.drawPath(stage, _stroke(const Color(0xFFF3D8ED), 1.05));
    final edges = venue.mainStage.edges;
    final apron = Path()
      ..moveTo(edges.left + 23, edges.bottom - 3)
      ..quadraticBezierTo(
        edges.center.dx,
        edges.bottom + 14,
        edges.right - 23,
        edges.bottom - 3,
      );
    canvas.drawPath(apron, _stroke(const Color(0x91FFECFA), 1.05));
    final light = Paint()..color = const Color(0xFFFFE2EE);
    for (final x in [edges.left + 33, edges.right - 33]) {
      canvas.drawCircle(Offset(x, edges.center.dy), 1.5, light);
      canvas.drawCircle(
        Offset(x + (x < edges.center.dx ? 6 : -6), edges.center.dy),
        0.85,
        light,
      );
    }
    _caption(
      canvas,
      'SÂN KHẤU CHÍNH',
      const Offset(180, 34),
      StelliaPalette.ink,
      9.2,
      spacing: 1.55,
    );

    final starBounds = venue.satelliteStage;
    final center = starBounds.center;
    final dock = Rect.fromCircle(
      center: center,
      radius: starBounds.width / 2 + 4,
    );
    canvas.drawOval(dock, Paint()..color = const Color(0xFF25223B));
    canvas.drawOval(dock, _stroke(const Color(0xFF6A577E), 0.85));
    final star = _star(starBounds);
    canvas.drawPath(
      star.shift(const Offset(0, 2.5)),
      Paint()..color = const Color(0xFF715287),
    );
    canvas.drawPath(
      star,
      _ramp(starBounds, const [Color(0xFFF5D8E7), Color(0xFFAC95E2)]),
    );
    canvas.drawPath(star, _stroke(const Color(0xFFFFE0EF), 1.0));
    canvas.drawPath(
      _star(Rect.fromCircle(center: center, radius: 8.5)),
      _stroke(const Color(0xADF9EEFF), 0.7),
    );
    _caption(
      canvas,
      'SÂN KHẤU SAO',
      center + const Offset(0, 33),
      StelliaPalette.secondaryText,
      6.1,
      spacing: 0.66,
    );
  }

  void _entry(Canvas canvas) {
    final entrance = venue.entrance;
    final gate = Path()
      ..moveTo(entrance.dx - 6, entrance.dy - 10)
      ..lineTo(entrance.dx, entrance.dy - 14)
      ..lineTo(entrance.dx + 6, entrance.dy - 10);
    canvas.drawPath(gate, _stroke(StelliaPalette.owned, 1.25));
    _caption(
      canvas,
      'LỐI VÀO',
      entrance,
      StelliaPalette.secondaryText,
      7.0,
      spacing: 1.8,
    );
  }
}

Paint _ramp(Rect rect, List<Color> colors) =>
    Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        colors,
        List.generate(colors.length, (i) => i / (colors.length - 1)),
      );

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Path _band(CurvedBand band) {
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

Path _star(Rect r) {
  final c = r.center;
  final d = r.width * 0.13;
  return Path()
    ..moveTo(c.dx, r.top)
    ..quadraticBezierTo(c.dx + d, c.dy - d, r.right, c.dy)
    ..quadraticBezierTo(c.dx + d, c.dy + d, c.dx, r.bottom)
    ..quadraticBezierTo(c.dx - d, c.dy + d, r.left, c.dy)
    ..quadraticBezierTo(c.dx - d, c.dy - d, c.dx, r.top)
    ..close();
}

void _caption(
  Canvas canvas,
  String value,
  Offset point,
  Color color,
  double size, {
  required double spacing,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        color: color,
        fontFamily: StelliaType.sans,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: spacing,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, point - Offset(painter.width, painter.height) / 2);
  painter.dispose();
}
