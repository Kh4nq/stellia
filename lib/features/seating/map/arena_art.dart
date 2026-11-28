import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../design/stellia_style.dart';
import '../data/venue.dart';

class ArenaArt {
  ArenaArt(this.venue);

  final Venue venue;

  static Offset deckDepth(SeatZone zone) =>
      zone == SeatZone.vip ? const Offset(2.5, 8) : const Offset(2, 5);

  ui.Picture record() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & venue.size);
    _foundation(canvas);
    _circulation(canvas);
    for (final deck in venue.decks) {
      _deck(canvas, deck);
    }
    for (final zone in venue.admissions) {
      _floor(canvas, zone);
    }
    _stages(canvas);
    return recorder.endRecording();
  }

  void _foundation(Canvas canvas) {
    final outline = Path()
      ..moveTo(61, 46)
      ..quadraticBezierTo(180, 17, 299, 46)
      ..cubicTo(344, 55, 359, 128, 356, 218)
      ..cubicTo(355, 322, 338, 374, 289, 398)
      ..quadraticBezierTo(180, 425, 71, 398)
      ..cubicTo(22, 374, 5, 322, 4, 218)
      ..cubicTo(1, 128, 16, 55, 61, 46)
      ..close();
    canvas.drawPath(
      outline.shift(const Offset(1, 5)),
      Paint()..color = const Color(0xFF080A17),
    );
    canvas.drawPath(
      outline,
      _ramp(outline.getBounds(), const [
        Color(0xFF342B48),
        Color(0xFF191D33),
        Color(0xFF242A43),
      ]),
    );
    canvas.drawPath(outline, _stroke(const Color(0xFF514A69), 1.35));
    canvas.drawPath(
      outline,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(142, 65), 206, const [
          Color(0x445E4A88),
          Color(0x005E4A88),
        ]),
    );
    final inner = Path()
      ..moveTo(109, 63)
      ..quadraticBezierTo(180, 48, 251, 63)
      ..cubicTo(291, 101, 289, 240, 268, 283)
      ..quadraticBezierTo(180, 324, 92, 283)
      ..cubicTo(71, 240, 69, 101, 109, 63)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0x6812172B));
    canvas.drawPath(inner, _stroke(const Color(0x384E6083), 0.8));
    final starlight = Paint()..color = const Color(0x918D83B2);
    for (final p in const [
      Offset(18, 38),
      Offset(43, 25),
      Offset(321, 25),
      Offset(344, 47),
      Offset(13, 377),
      Offset(346, 371),
      Offset(55, 409),
      Offset(303, 408),
    ]) {
      canvas.drawCircle(p, 0.85, starlight);
    }
  }

  void _circulation(Canvas canvas) {
    final concourse = Path()
      ..moveTo(37, 63)
      ..cubicTo(12, 120, 8, 230, 17, 296)
      ..cubicTo(27, 365, 72, 392, 171, 388)
      ..moveTo(323, 63)
      ..cubicTo(348, 120, 352, 230, 343, 296)
      ..cubicTo(333, 365, 288, 392, 189, 388);
    canvas.drawPath(concourse, _stroke(const Color(0xFF101528), 6));
    canvas.drawPath(concourse, _stroke(const Color(0x6F627697), 0.85));

    final aisles = Path()
      ..moveTo(77, 168)
      ..quadraticBezierTo(67, 219, 81, 263)
      ..quadraticBezierTo(83, 281, 102, 289)
      ..lineTo(167, 298)
      ..moveTo(283, 168)
      ..quadraticBezierTo(293, 219, 279, 263)
      ..quadraticBezierTo(277, 281, 258, 289)
      ..lineTo(193, 298);
    canvas.drawPath(aisles, _stroke(const Color(0xFF171C30), 8));
    canvas.drawPath(aisles, _stroke(const Color(0x7B93AACC), 1.15));

    final orbit = Path()
      ..moveTo(36, 66)
      ..lineTo(80, 66)
      ..quadraticBezierTo(95, 66, 96, 83)
      ..moveTo(324, 66)
      ..lineTo(280, 66)
      ..quadraticBezierTo(265, 66, 264, 83);
    _guide(canvas, orbit, StelliaPalette.moonlight);
    for (final x in [52.0, 308.0]) {
      _caption(
        canvas,
        SeatZone.standing.entryName.toUpperCase(),
        Offset(x, 56),
        StelliaPalette.moonlight,
        6.1,
        0.8,
      );
    }
    final lunar = Path()
      ..moveTo(180, 396)
      ..lineTo(180, 300)
      ..quadraticBezierTo(180, 289, 165, 289)
      ..lineTo(160, 286)
      ..moveTo(180, 300)
      ..quadraticBezierTo(180, 289, 195, 289)
      ..lineTo(200, 286);
    _guide(canvas, lunar, StelliaPalette.pink);
    _caption(
      canvas,
      SeatZone.vip.entryName.toUpperCase(),
      const Offset(180, 407),
      StelliaPalette.pink,
      6.8,
      1.0,
    );
    final star = Path()
      ..moveTo(49, 384)
      ..cubicTo(19, 365, 16, 325, 17, 298)
      ..quadraticBezierTo(19, 288, 49, 284)
      ..moveTo(311, 384)
      ..cubicTo(341, 365, 344, 325, 343, 298)
      ..quadraticBezierTo(341, 288, 311, 284);
    _guide(canvas, star, StelliaPalette.silverBlue);
    final tread = _stroke(const Color(0x9098AECC), 0.62);
    for (final x in [43.0, 317.0]) {
      for (var i = 0; i < 4; i++) {
        final y = 279.5 + i * 1.6;
        canvas.drawLine(Offset(x - 3.5, y), Offset(x + 3.5, y), tread);
      }
    }
    for (final x in [53.0, 307.0]) {
      _caption(
        canvas,
        SeatZone.standard.entryName.toUpperCase(),
        Offset(x, 391),
        StelliaPalette.silverBlue,
        6.2,
        0.7,
      );
    }
    for (final x in [163.0, 197.0]) {
      for (var i = 0; i < 4; i++) {
        final y = 279.5 + i * 2.4;
        canvas.drawLine(
          Offset(x - 4, y),
          Offset(x + 4, y),
          _stroke(const Color(0xD9D0ACDF), 0.85),
        );
      }
    }
  }

  void _deck(Canvas canvas, VenueDeck deck) {
    final vip = deck.zone == SeatZone.vip;
    final shape = deck.surface;
    final depth = deckDepth(deck.zone);
    final accent = vip ? StelliaPalette.lavender : StelliaPalette.silverBlue;
    final face = Path()
      ..addPolygon([
        ...deck.frontEdge,
        ...deck.frontEdge.reversed.map((p) => p + depth),
      ], true);
    canvas.drawPath(
      shape.shift(depth + const Offset(2, 2)),
      Paint()..color = const Color(0xB40A0C1B),
    );
    canvas.drawPath(
      shape.shift(depth),
      Paint()..color = vip ? const Color(0xFF483154) : const Color(0xFF303E5B),
    );
    canvas.drawPath(
      face,
      _ramp(
        face.getBounds(),
        vip
            ? const [Color(0xFF65517F), Color(0xFF392843)]
            : const [Color(0xFF485C78), Color(0xFF202C47)],
      ),
    );
    final bounds = shape.getBounds();
    canvas.drawPath(
      shape,
      _ramp(
        bounds,
        vip
            ? const [Color(0xFF584570), Color(0xFF362844)]
            : const [Color(0xFF414D6A), Color(0xFF253249)],
      ),
    );
    for (final (index, tier) in deck.tiers.indexed) {
      canvas.drawPath(
        tier,
        Paint()
          ..color = index.isEven
              ? const Color(0x15E7DBF5)
              : const Color(0x22101526),
      );
      canvas.drawPath(tier, _stroke(accent.withAlpha(vip ? 58 : 55), 0.48));
    }
    final benchSupport = Paint()..color = const Color(0xFF182239);
    final benchRim = _stroke(const Color(0xFF607B9D), 0.52);
    final benchLip = _ramp(shape.getBounds(), const [
      Color(0xFF6D85A5),
      Color(0xFF536C8E),
      Color(0xFF435977),
    ]);
    final stairFace = Paint()..color = const Color(0xC81B253E);
    final stairEdge = _stroke(const Color(0x93778CAE), 0.6);
    for (final row in deck.benches) {
      canvas.drawPath(row.riser, stairFace);
      canvas.drawPath(row.riser, stairEdge);
      canvas.drawPath(row.spine, benchSupport);
      canvas.drawPath(row.spine, benchRim);
      canvas.drawPath(row.frontLip, benchLip);
    }
    canvas.drawPath(shape, _stroke(accent.withAlpha(vip ? 177 : 141), 0.75));
    final lip = Path()..addPolygon(deck.frontEdge, false);
    canvas.drawPath(lip, _stroke(accent.withAlpha(202), vip ? 1.15 : 0.9));
    canvas.drawPath(
      lip.shift(const Offset(1, 2)),
      _stroke(accent.withAlpha(70), 0.48),
    );
    _caption(
      canvas,
      deck.name.toUpperCase(),
      deck.labelAt,
      StelliaPalette.text,
      7.4,
      1.0,
    );
  }

  void _floor(Canvas canvas, AdmissionZone zone) {
    final area = zone.floor;
    canvas.drawPath(
      area,
      _ramp(zone.bounds, const [Color(0xFF334C69), Color(0xFF20334D)]),
    );
    canvas.save();
    canvas.clipPath(area);
    final wash = Paint()
      ..shader = ui.Gradient.radial(
        zone.anchor - const Offset(14, 26),
        65,
        const [Color(0x3E9DC9F5), Color(0x009DC9F5)],
      );
    canvas.drawRect(zone.bounds, wash);
    final grooves = Path();
    for (var x = zone.bounds.left - 48; x < zone.bounds.right; x += 8) {
      grooves
        ..moveTo(x, zone.bounds.bottom)
        ..lineTo(x + 56, zone.bounds.top);
    }
    canvas.drawPath(grooves, _stroke(const Color(0x225A89BE), 0.6));
    canvas.restore();
    canvas.drawPath(area, _stroke(const Color(0x9B94C2EA), 0.92));
  }

  void _stages(Canvas canvas) {
    final runway = venue.catwalk;
    final rail = RRect.fromRectAndRadius(runway, const Radius.circular(3));
    canvas.drawRRect(
      rail.shift(const Offset(3, 4)),
      Paint()..color = const Color(0xFF161327),
    );
    canvas.drawRRect(
      rail.shift(const Offset(2, 3.2)),
      Paint()..color = const Color(0xFF52406A),
    );
    canvas.drawRRect(
      rail,
      _ramp(runway, const [Color(0xFF715989), Color(0xFF403654)]),
    );
    canvas.drawRRect(rail, _stroke(const Color(0xE2B09BD6), 0.84));
    final light = Paint()..color = const Color(0xFFE3B5D1);
    for (var y = runway.top + 13; y < runway.bottom - 9; y += 8.5) {
      canvas.drawCircle(Offset(runway.left + 2, y), 0.62, light);
      canvas.drawCircle(Offset(runway.right - 2, y), 0.62, light);
    }
    final edges = venue.mainStage.edges;
    final stage = _stage(venue.mainStage);
    canvas.drawPath(
      stage.shift(const Offset(3, 8)),
      Paint()..color = const Color(0xFF151023),
    );
    canvas.drawPath(
      stage.shift(const Offset(2, 5.5)),
      Paint()..color = const Color(0xFF5A4172),
    );
    canvas.drawPath(
      stage,
      _ramp(stage.getBounds(), const [
        Color(0xFFBDA9E7),
        Color(0xFFE8C9E2),
        Color(0xFF8D73B7),
      ]),
    );
    canvas.drawPath(stage, _stroke(const Color(0xFFF8DBEA), 1.05));
    final front = Path()
      ..moveTo(edges.left + 24, edges.bottom - 1)
      ..quadraticBezierTo(
        edges.center.dx,
        edges.bottom + 13,
        edges.right - 24,
        edges.bottom - 1,
      );
    canvas.drawPath(front, _stroke(const Color(0xD3FFEDF8), 1.1));
    canvas.drawPath(
      front.shift(const Offset(1, 3.6)),
      _stroke(const Color(0x9AB899DC), 0.8),
    );
    _caption(
      canvas,
      'SÂN KHẤU CHÍNH',
      const Offset(180, 35),
      StelliaPalette.ink,
      9.25,
      1.42,
    );
    for (final x in [91.0, 269.0]) {
      canvas.drawCircle(Offset(x, 35), 1.24, light);
      canvas.drawCircle(Offset(x + (x < 180 ? 5 : -5), 35), 0.64, light);
    }
    final bounds = venue.satelliteStage;
    final star = _star(bounds);
    final dock = Rect.fromCircle(center: bounds.center, radius: 21);
    canvas.drawOval(
      dock.shift(const Offset(1, 4)),
      Paint()..color = const Color(0xFF141426),
    );
    canvas.drawOval(
      dock,
      _ramp(dock, const [Color(0xFF403550), Color(0xFF282539)]),
    );
    canvas.drawOval(dock, _stroke(const Color(0xFF887393), 0.75));
    canvas.drawPath(
      star.shift(const Offset(1.5, 3.7)),
      Paint()..color = const Color(0xFF745184),
    );
    canvas.drawPath(
      star,
      _ramp(bounds, const [Color(0xFFFFE0EA), Color(0xFFB68FD9)]),
    );
    canvas.drawPath(star, _stroke(const Color(0xFFFDE2EE), 0.9));
    canvas.drawPath(
      _star(Rect.fromCircle(center: bounds.center, radius: 7)),
      _stroke(const Color(0xCAF9EAFF), 0.6),
    );
  }
}

void _guide(Canvas canvas, Path path, Color color) {
  canvas.drawPath(path, _stroke(const Color(0xFF101529), 4));
  canvas.drawPath(path, _stroke(color.withAlpha(130), 0.8));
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

Path _stage(CurvedBand stage) {
  final r = stage.edges;
  return Path()
    ..moveTo(r.left, r.top)
    ..quadraticBezierTo(r.center.dx, r.top + 2 * stage.topBow, r.right, r.top)
    ..lineTo(r.right - stage.bottomInset, r.bottom)
    ..quadraticBezierTo(
      r.center.dx,
      r.bottom + 2 * stage.bottomBow,
      r.left + stage.bottomInset,
      r.bottom,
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
  String text,
  Offset point,
  Color color,
  double size,
  double spacing,
) {
  final label = TextPainter(
    text: TextSpan(
      text: text,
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
  label.paint(canvas, point - Offset(label.width, label.height) / 2);
  label.dispose();
}
