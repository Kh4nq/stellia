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
  Picture? _scene;
  late final _marks = [for (final seat in venue.positions) _SeatMark(seat)];
  late final _floors = [for (final zone in venue.admissions) _FloorLabel(zone)];
  final _fill = Paint();
  final _detail = Paint();
  final _zoneOutline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15;
  final _hoverOutline = _outline(const Color(0xFFE2EEFF), 1.06);
  final _selectedOutline = _outline(const Color(0xDDF5C5DF), 0.75);
  final _halo = _outline(const Color(0x52F7A8CE), 2.5);
  final _ownedOutline = _outline(StelliaPalette.owned, 1.38);
  final _dimOwnedOutline = _outline(const Color(0xA7E6AC9D), 1.38);
  final _locatedOutline = _outline(StelliaPalette.pink, 1.38);
  final _locateHalo = _outline(const Color(0x68F3BFD7), 0.9);
  final _glyph = _outline(const Color(0xFF252137), 1.0)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final _check = Path()
    ..moveTo(-1.85, 0)
    ..lineTo(-0.45, 1.31)
    ..lineTo(1.95, -1.31);
  final _lock = Path()
    ..moveTo(-1.4, -1.4)
    ..lineTo(1.4, 1.4)
    ..moveTo(1.4, -1.4)
    ..lineTo(-1.4, 1.4);
  final _dimFloor = Paint()..color = const Color(0x8A101729);
  final _activeFloor = Paint()..color = const Color(0x169DC9F5);
  final _selectedFloor = Paint()..color = const Color(0x38C996BD);
  final _chairRiser = Paint()..color = const Color(0xAD101325);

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
    canvas.drawPicture(_scene ??= ArenaArt(venue).record());

    final active = filter.value;
    if (active != null && active != SeatZone.standing) {
      _zoneOutline.color = active == SeatZone.vip
          ? const Color(0xE2C2B0F4)
          : const Color(0xEAADC8EB);
      for (final deck in venue.decks) {
        if (deck.zone == active) canvas.drawPath(deck.surface, _zoneOutline);
      }
    }
    final target = locatedId.value;
    final hovered = inspection.hovered;
    final wave = (math.sin(pulse.value * math.pi * 6) + 1) / 2;
    final details = transform.scale >= 1.65;
    for (final item in _floors) {
      final zone = item.zone;
      if (!visible.overlaps(zone.bounds)) continue;
      final located = target == zone.id;
      final chosen = selection.quantityFor(zone);
      final owned = selection.ownedQuantity(zone);
      final dim =
          active != null &&
          active != SeatZone.standing &&
          chosen == 0 &&
          !located;
      final fill = dim || zone.locked
          ? _dimFloor
          : chosen > 0
          ? _selectedFloor
          : active == SeatZone.standing
          ? _activeFloor
          : null;
      if (fill != null) canvas.drawPath(zone.floor, fill);
      if (owned > 0) {
        canvas.drawPath(zone.floor, dim ? _dimOwnedOutline : _ownedOutline);
      }
      if (chosen > 0) {
        canvas.drawPath(zone.floor, _halo);
        canvas.drawPath(zone.floor, _selectedOutline);
      } else if (!dim &&
          (active == SeatZone.standing || identical(hovered, zone))) {
        canvas.drawPath(zone.floor, _hoverOutline);
      }
      if (located) {
        _locatedOutline.strokeWidth = 1.6 + wave * 2.4;
        canvas.drawPath(zone.floor, _locatedOutline);
        _locatedOutline.strokeWidth = 1.38;
      }
      item.paint(
        canvas,
        selection.ready ? selection.remaining(zone) : null,
        chosen,
        owned,
      );
    }

    Offset? locatedSeat;
    for (final mark in _marks) {
      final seat = mark.seat;
      final located = target == seat.id;
      if (!located && !visible.overlaps(mark.paintBounds)) continue;
      final owned = selection.isPurchased(seat.id);
      final selected = !owned && selection.selectedIds.contains(seat.id);
      final dim =
          active != null && active != seat.zone && !selected && !located;
      final available =
          !owned && seat.availability == SeatAvailability.available;
      if (selected) canvas.drawPath(mark.outline, _halo);
      if (!dim && (details || seat.zone == SeatZone.vip)) {
        canvas.drawPath(mark.riser, _chairRiser);
      }
      _fill.color = selected
          ? StelliaPalette.pink
          : owned
          ? (dim ? _dimBooked : StelliaPalette.booked)
          : dim
          ? mark.dimColor
          : mark.color;
      canvas.drawPath(mark.top, _fill);
      if (available && !selected && !dim) {
        _detail.color = mark.cushionColor;
        canvas.drawPath(mark.cushion, _detail);
        _detail.color = mark.backColor;
        canvas.drawPath(mark.backrest, _detail);
        if (details && mark.arms != null) canvas.drawPath(mark.arms!, _detail);
      }
      if (owned) {
        canvas.drawPath(mark.outline, dim ? _dimOwnedOutline : _ownedOutline);
      } else if (selected) {
        canvas.drawPath(mark.outline, _selectedOutline);
      }
      if (selected || seat.availability == SeatAvailability.locked) {
        canvas.save();
        canvas.translate(seat.anchor.dx, seat.anchor.dy);
        canvas.drawPath(selected ? _check : _lock, _glyph);
        canvas.restore();
      }
      if (identical(hovered, seat) && !dim && selection.canSelect(seat)) {
        canvas.drawPath(mark.outline, _hoverOutline);
      }
      if (located) locatedSeat = seat.anchor;
    }
    if (locatedSeat != null) {
      canvas.drawCircle(locatedSeat, 8 + wave * 2.5, _locatedOutline);
      canvas.drawCircle(locatedSeat, 11 + wave * 3.5, _locateHalo);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SeatMapPainter oldDelegate) =>
      oldDelegate.camera != camera ||
      oldDelegate.selection != selection ||
      oldDelegate.filter != filter ||
      oldDelegate.inspection != inspection ||
      oldDelegate.locatedId != locatedId ||
      oldDelegate.pulse != pulse;

  void dispose() {
    _scene?.dispose();
    for (final zone in _floors) {
      zone.dispose();
    }
  }

  static const _dimBooked = Color(0x72505771);
}

class _FloorLabel {
  _FloorLabel(this.zone);

  final AdmissionZone zone;
  final _text = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  );
  (int?, int, int)? _value;

  void paint(Canvas canvas, int? remaining, int pending, int owned) {
    final value = (remaining, pending, owned);
    if (_value != value) {
      _value = value;
      final state = zone.locked
          ? 'BỊ KHÓA'
          : remaining == null
          ? '—'
          : remaining == 0
          ? (pending > 0 ? 'ĐÃ CHỌN HẾT' : 'HẾT VÉ')
          : '$remaining / ${zone.capacity} vé còn';
      _text.text = TextSpan(
        style: const TextStyle(
          fontFamily: StelliaType.sans,
          color: StelliaPalette.moonlight,
          fontSize: 7.1,
          height: 1.62,
          fontWeight: FontWeight.w600,
        ),
        children: [
          TextSpan(
            text: '${zone.section.toUpperCase()}\n',
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 1.25,
              color: StelliaPalette.text,
            ),
          ),
          const TextSpan(
            text: 'KHU ĐỨNG TỰ DO\n',
            style: TextStyle(fontSize: 5.8, letterSpacing: 0.65),
          ),
          TextSpan(text: state),
          if (pending > 0)
            TextSpan(
              text: '\n$pending vé chọn',
              style: const TextStyle(color: StelliaPalette.pink),
            ),
          if (owned > 0)
            TextSpan(
              text: '\n$owned vé của bạn',
              style: const TextStyle(color: StelliaPalette.owned),
            ),
        ],
      );
      _text.layout();
    }
    _text.paint(canvas, zone.anchor - Offset(_text.width, _text.height) / 2);
  }

  void dispose() => _text.dispose();
}

class _SeatMark {
  _SeatMark(this.seat) {
    final vip = seat.zone == SeatZone.vip;
    final shape = seat.localShape;
    final r = shape.outerRect;
    final cos = math.cos(seat.angle);
    final sin = math.sin(seat.angle);
    final matrix = Float64List.fromList([
      cos,
      sin,
      0,
      0,
      -sin,
      cos,
      0,
      0,
      0,
      0,
      1,
      0,
      seat.anchor.dx,
      seat.anchor.dy,
      0,
      1,
    ]);
    Path world(RRect local) => (Path()..addRRect(local)).transform(matrix);
    Path detail(Rect area, double radius) =>
        world(RRect.fromRectAndRadius(area, Radius.circular(radius)));
    top = world(shape);
    outline = world(shape.inflate(0.84));
    riser = top.shift(vip ? const Offset(0.8, 1.4) : const Offset(0.55, 0.95));
    paintBounds = seat.bounds.inflate(4);
    cushion = detail(
      Rect.fromLTRB(
        r.left + (vip ? 1.5 : 0.7),
        r.top + 0.75,
        r.right - (vip ? 1.5 : 0.7),
        r.bottom - 2.05,
      ),
      vip ? 1 : 0.7,
    );
    backrest = detail(
      Rect.fromLTRB(
        r.left + 0.62,
        r.bottom - 1.88,
        r.right - 0.62,
        r.bottom - 0.34,
      ),
      0.75,
    );
    if (vip) {
      arms = Path()
        ..addPath(
          detail(Rect.fromLTWH(r.left + 0.46, r.top + 1.4, 0.87, 3.78), 0.33),
          Offset.zero,
        )
        ..addPath(
          detail(Rect.fromLTWH(r.right - 1.33, r.top + 1.4, 0.87, 3.78), 0.33),
          Offset.zero,
        );
    }
    color = switch (seat.availability) {
      SeatAvailability.locked => StelliaPalette.locked,
      SeatAvailability.booked => StelliaPalette.booked,
      SeatAvailability.available =>
        vip ? StelliaPalette.lavender : StelliaPalette.silverBlue,
    };
    dimColor = color.withAlpha(91);
    cushionColor = vip ? const Color(0xFF9981CA) : const Color(0xFF7892B3);
    backColor = vip ? const Color(0xFFE3D2FD) : const Color(0xFFBDCEE4);
  }

  final SeatPosition seat;
  late final Path top;
  late final Path outline;
  late final Path cushion;
  late final Path backrest;
  late final Path riser;
  Path? arms;
  late final Rect paintBounds;
  late final Color color;
  late final Color dimColor;
  late final Color cushionColor;
  late final Color backColor;
}

Paint _outline(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;
