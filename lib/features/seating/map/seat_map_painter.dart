import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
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
    this.pulse, {
    this.spotlight,
    this.emphasis,
    this.interacting,
  }) : venue = selection.venue,
       super(
         repaint: Listenable.merge([
           camera,
           selection,
           filter,
           inspection,
           locatedId,
           pulse,
           spotlight,
           interacting,
         ]),
       );

  final SeatMapCamera camera;
  final SeatSelectionController selection;
  final ValueListenable<SeatZone?> filter;
  final SeatMapInspection inspection;
  final ValueListenable<String?> locatedId;
  final Animation<double> pulse;
  final Animation<double>? spotlight;
  final double Function(SeatZone)? emphasis;
  final ValueListenable<bool>? interacting;
  final Venue venue;
  static const _adaptiveLod = bool.fromEnvironment(
    'STELLIA_ADAPTIVE_LOD',
    defaultValue: true,
  );
  static const _rasterCache = bool.fromEnvironment(
    'STELLIA_RASTER_CACHE',
    defaultValue: true,
  );
  Picture? _scene;
  ui.Image? _sceneImage;
  Rect? _sceneImageBounds;
  bool _cacheAttempted = false;
  bool _disposed = false;
  final _imagePaint = Paint()..filterQuality = ui.FilterQuality.low;

  // Keep the vector picture authoritative. The bounded raster is used only
  // during gestures, then full vector fidelity is restored.
  Future<void> _prepareSceneImage(Picture scene) async {
    _cacheAttempted = true;
    final bounds = (Offset.zero & venue.size).inflate(12);
    final scale = math.min(
      3.0,
      2048.0 / math.max(bounds.width, bounds.height),
    );
    if (scale <= 0 || !scale.isFinite) return;
    final width = (bounds.width * scale).ceil();
    final height = (bounds.height * scale).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(scale)
      ..translate(-bounds.left, -bounds.top)
      ..drawPicture(scene);
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(width, height);
      if (_disposed) {
        image.dispose();
        return;
      }
      _sceneImage = image;
      _sceneImageBounds = Rect.fromLTWH(
        bounds.left, bounds.top, width / scale, height / scale,
      );
    } catch (_) {
      // Unsupported renderer or allocation failure: retain vector rendering.
    } finally {
      picture.dispose();
    }
  }

  void _paintScene(Canvas canvas, bool moving) {
    final scene = _scene ??= ArenaArt(venue).record();
    if (_rasterCache && moving) {
      final image = _sceneImage;
      final bounds = _sceneImageBounds;
      if (image != null && bounds != null) {
        canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          bounds,
          _imagePaint,
        );
        return;
      }
      if (!_cacheAttempted) unawaited(_prepareSceneImage(scene));
    }
    canvas.drawPicture(scene);
  }
  late final _marks = [for (final seat in venue.positions) _SeatMark(seat)];
  late final _floors = [for (final zone in venue.admissions) _FloorLabel(zone)];
  late final _decks = [for (final deck in venue.decks) _DeckLighting(deck)];
  final _fill = Paint();
  final _detail = Paint();
  final _benchTrim = _outline(StelliaPalette.silverBlue, 0.53);
  final _zoneOutline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15;
  final _hoverOutline = _outline(const Color(0xFFE2EEFF), 1.06);
  final _selectedOutline = _outline(const Color(0xDDF5C5DF), 0.75);
  final _halo = _outline(const Color(0x52F7A8CE), 2.5);
  final _ownedOutline = _outline(StelliaPalette.owned, 1.38);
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
  final _shade = Paint();
  final _selectedFloor = Paint()..color = const Color(0x38C996BD);
  final _chairRiser = Paint()..color = const Color(0xD50C1020);

  double _lightFor(SeatZone zone) =>
      emphasis?.call(zone) ??
      (filter.value == null || filter.value == zone ? 1 : 0);

  void _lightSurface(Canvas canvas, Path path, double light, Color tint) {
    final shade = ((1 - light) * 203).round();
    if (shade > 0) {
      _shade.color = const Color(0xFF111628).withAlpha(shade);
      canvas.drawPath(path, _shade);
    }
    final glow = (light * 16).round();
    if (glow > 0) {
      _shade.color = tint.withAlpha(glow);
      canvas.drawPath(path, _shade);
      _zoneOutline.color = tint.withAlpha((light * 188).round());
      canvas.drawPath(path, _zoneOutline);
    }
  }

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
    final moving = interacting?.value ?? false;
    final simple = moving && _adaptiveLod;
    _paintScene(canvas, moving);

    final orbitLight = _lightFor(SeatZone.standing);
    final vipLight = _lightFor(SeatZone.vip);
    final starLight = _lightFor(SeatZone.standard);
    final spotlightStrength =
        1 - math.min(orbitLight, math.min(vipLight, starLight));
    if (spotlightStrength > 0) {
      for (final deck in _decks) {
        if (!visible.overlaps(deck.bounds)) continue;
        final vip = deck.zone == SeatZone.vip;
        final light = vip ? vipLight : starLight;
        _lightSurface(
          canvas,
          deck.volume,
          light,
          vip ? StelliaPalette.lavender : StelliaPalette.silverBlue,
        );
      }
    }
    final activeCategory = filter.value;
    final target = locatedId.value;
    final hovered = inspection.hovered;
    final wave = (math.sin(pulse.value * math.pi * 6) + 1) / 2;
    final detail = simple
        ? 0.0
        : ((transform.scale - 1.15) / 0.95).clamp(0.0, 1.0);
    for (final item in _floors) {
      final zone = item.zone;
      if (!visible.overlaps(zone.bounds)) continue;
      final located = target == zone.id;
      final chosen = selection.quantityFor(zone);
      final owned = selection.ownedQuantity(zone);
      final floorLight = located || chosen > 0 ? 1.0 : orbitLight;
      if (spotlightStrength > 0 || zone.locked) {
        _lightSurface(
          canvas,
          zone.floor,
          zone.locked ? 0 : floorLight,
          StelliaPalette.moonlight,
        );
      }
      if (chosen > 0) canvas.drawPath(zone.floor, _selectedFloor);
      if (owned > 0) {
        canvas.drawPath(zone.floor, _ownedOutline);
      }
      if (chosen > 0) {
        canvas.drawPath(zone.floor, _halo);
        canvas.drawPath(zone.floor, _selectedOutline);
      } else if (identical(hovered, zone) &&
          (activeCategory == null || activeCategory == zone.zone) &&
          selection.canEdit(zone)) {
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
        muted: floorLight < 0.5 && owned == 0,
      );
    }

    _SeatMark? locatedSeat;
    for (final mark in _marks) {
      final seat = mark.seat;
      final located = target == seat.id;
      if (!located && !visible.overlaps(mark.paintBounds)) continue;
      final owned = selection.isPurchased(seat.id);
      final selected = !owned && selection.selectedIds.contains(seat.id);
      final vip = seat.zone == SeatZone.vip;
      final light = selected || located || owned
          ? 1.0
          : (vip ? vipLight : starLight);
      final alpha = (56 + 199 * light).round();
      final available =
          !owned && seat.availability == SeatAvailability.available;
      if (selected) canvas.drawPath(mark.outline, _halo);
      if (vip && !simple) {
        canvas.drawPath(mark.riser, _chairRiser);
      }
      final color = selected
          ? StelliaPalette.pink
          : owned
          ? StelliaPalette.booked
          : mark.color;
      _fill.color = _lit(color, alpha);
      if (available && !selected && !simple) {
        _fill.shader = mark.benchSheen;
      }
      canvas.drawPath(mark.top, _fill);
      _fill.shader = null;
      if (mark.chair case final chair?) {
        _detail.color =
            (available && !selected ? _vipCushion : mark.shadowColor).withAlpha(
              alpha,
            );
        canvas.drawPath(chair.cushion, _detail);
        _detail.color =
            (selected
                    ? _selectedTrim
                    : owned
                    ? _bookedTrim
                    : mark.trimColor)
                .withAlpha(alpha);
        if (!simple) canvas.drawPath(chair.frame, _detail);
        _detail.color = _detail.color.withAlpha((alpha * detail).round());
        if (detail > 0) canvas.drawPath(chair.bevel, _detail);
      } else {
        _benchTrim.color =
            (selected
                    ? _selectedTrim
                    : owned
                    ? _bookedTrim
                    : mark.trimColor)
                .withAlpha((alpha * (0.52 + 0.25 * detail)).round());
        canvas.drawPath(mark.top, _benchTrim);
      }
      if (owned) {
        canvas.drawPath(mark.outline, _ownedOutline);
      } else if (selected) {
        canvas.drawPath(mark.outline, _selectedOutline);
      }
      if (selected || seat.availability == SeatAvailability.locked) {
        _glyph.color = const Color(0xFF252137).withAlpha(alpha);
        canvas.save();
        canvas.translate(seat.anchor.dx, seat.anchor.dy);
        canvas.drawPath(selected ? _check : _lock, _glyph);
        canvas.restore();
      }
      if (identical(hovered, seat) &&
          (activeCategory == null || activeCategory == seat.zone) &&
          selection.canSelect(seat)) {
        canvas.drawPath(mark.outline, _hoverOutline);
      }
      if (located) locatedSeat = mark;
    }
    if (locatedSeat != null) {
      _locateHalo.strokeWidth = 2.3 + wave * 4.8;
      canvas.drawPath(locatedSeat.outline, _locateHalo);
      canvas.drawPath(locatedSeat.outline, _locatedOutline);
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
      oldDelegate.spotlight != spotlight ||
      oldDelegate.pulse != pulse ||
      oldDelegate.interacting != interacting;

  void dispose() {
    _disposed = true;
    _sceneImage?.dispose();
    _scene?.dispose();
    for (final zone in _floors) {
      zone.dispose();
    }
  }

  static const _vipCushion = Color(0xFF9276BB);
  static const _selectedTrim = Color(0xFFFFD6E8);
  static const _bookedTrim = Color(0xFF777E97);
}

class _FloorLabel {
  _FloorLabel(this.zone);

  final AdmissionZone zone;
  final _text = TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  );
  (int?, int, int, bool)? _value;

  void paint(
    Canvas canvas,
    int? remaining,
    int pending,
    int owned, {
    required bool muted,
  }) {
    final value = (remaining, pending, owned, muted);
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
        style: TextStyle(
          fontFamily: StelliaType.sans,
          color: muted ? const Color(0xFF8393AC) : StelliaPalette.moonlight,
          fontSize: 7.1,
          height: 1.62,
          fontWeight: FontWeight.w600,
        ),
        children: [
          TextSpan(
            text: '${zone.section.toUpperCase()}\n',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.25,
              color: muted ? const Color(0xFF9BACBF) : StelliaPalette.text,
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
    top = seat.footprint;
    paintBounds = seat.bounds.inflate(5);
    color = switch (seat.availability) {
      SeatAvailability.locked => StelliaPalette.locked,
      SeatAvailability.booked => StelliaPalette.booked,
      SeatAvailability.available =>
        vip ? StelliaPalette.lavender : StelliaPalette.silverBlue,
    };
    shadowColor = seat.availability == SeatAvailability.locked
        ? const Color(0xFF333245)
        : const Color(0xFF45405A);
    trimColor = switch (seat.availability) {
      SeatAvailability.locked => const Color(0xFF666175),
      SeatAvailability.booked => const Color(0xFF777E97),
      SeatAvailability.available =>
        vip ? const Color(0xFFE7D6FC) : const Color(0xFFD1E3F8),
    };
    if (!vip) {
      outline = top;
      final normal = Alignment(-math.sin(seat.angle), math.cos(seat.angle));
      final shaded = seat.id.codeUnitAt(seat.id.length - 1).isEven;
      if (seat.availability == SeatAvailability.available) {
        benchSheen = LinearGradient(
          begin: -normal,
          end: normal,
          colors: [
            const Color(0xFFD0E0F4),
            shaded ? const Color(0xFF9CB4D3) : const Color(0xFFA7BDDA),
            const Color(0xFF6B8BAD),
          ],
          stops: const [0, .29, 1],
        ).createShader(seat.bounds);
      }
      return;
    }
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
    outline = world(shape.inflate(0.84));
    riser = world(shape.deflate(.24)).shift(const Offset(0.31, 1.21));
    final cushion = detail(
      Rect.fromLTRB(
        r.left + 1.63,
        r.top + 0.84,
        r.right - 1.63,
        r.bottom - 2.6,
      ),
      1.03,
    );
    final frame =
        detail(
            Rect.fromLTRB(
              r.left + 0.62,
              r.bottom - 2.65,
              r.right - 0.62,
              r.bottom - 0.45,
            ),
            1.02,
          )
          ..addPath(
            detail(
              Rect.fromLTWH(r.left + 0.53, r.top + 1.53, 1.04, 4.17),
              0.49,
            ),
            Offset.zero,
          )
          ..addPath(
            detail(
              Rect.fromLTWH(r.right - 1.57, r.top + 1.53, 1.04, 4.17),
              0.49,
            ),
            Offset.zero,
          );
    final bevel =
        detail(
          Rect.fromLTRB(
            r.left + 1.76,
            r.top + .58,
            r.right - 1.76,
            r.top + 1.31,
          ),
          .34,
        )..addPath(
          detail(
            Rect.fromLTRB(
              r.left + 1.35,
              r.bottom - 1.46,
              r.right - 1.35,
              r.bottom - .99,
            ),
            .23,
          ),
          Offset.zero,
        );
    chair = (cushion: cushion, frame: frame, bevel: bevel);
  }

  final SeatPosition seat;
  Shader? benchSheen;
  late final Path top;
  late final Path outline;
  late final Path riser;
  ({Path cushion, Path frame, Path bevel})? chair;
  late final Rect paintBounds;
  late final Color color;
  late final Color shadowColor;
  late final Color trimColor;
}

class _DeckLighting {
  _DeckLighting(VenueDeck deck) : zone = deck.zone {
    volume = Path.combine(
      PathOperation.union,
      deck.surface,
      deck.surface.shift(ArenaArt.deckDepth(zone)),
    );
    bounds = volume.getBounds();
  }

  final SeatZone zone;
  late final Path volume;
  late final Rect bounds;
}

Paint _outline(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

Color _lit(Color color, int alpha) =>
    alpha == 255 ? color : color.withAlpha(alpha);
