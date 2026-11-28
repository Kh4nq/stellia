import 'dart:math' as math;
import 'dart:ui';

import 'venue.dart';

final mockVenue = buildMockVenue();

Venue buildMockVenue() => Venue(
  size: const Size(360, 423),
  mainStage: const CurvedBand(
    Rect.fromLTRB(66, 24, 294, 51),
    topBow: -13,
    bottomBow: 8,
    bottomInset: 18,
  ),
  catwalk: const Rect.fromLTRB(173, 53, 187, 184),
  satelliteStage: Rect.fromCircle(center: const Offset(180, 185), radius: 17),
  admissions: [_orbit(0), _orbit(1)],
  decks: [_lunar(0), _lunar(1), _star(0), _star(1), _star(2), _star(3)],
);

AdmissionZone _orbit(int index) {
  Offset p(double x, double y) => Offset(index == 0 ? x : 360 - x, y);
  final start = p(94, 81);
  final floor = Path()..moveTo(start.dx, start.dy);
  void curve(double x, double y, double ex, double ey) {
    final a = p(x, y), b = p(ex, ey);
    floor.quadraticBezierTo(a.dx, a.dy, b.dx, b.dy);
  }

  curve(120, 89, 156, 78);
  curve(165, 75, 165, 88);
  curve(166, 119, 164, 151);
  curve(164, 160, 154, 162);
  curve(118, 165, 94, 155);
  curve(85, 156, 85, 145);
  curve(85, 112, 88, 90);
  curve(89, 81, 94, 81);
  floor.close();
  final legacy = List.generate(20, (seat) => _availability(seat, index));
  final letter = String.fromCharCode(65 + index);
  return AdmissionZone(
    id: 'ORBIT-$letter',
    section: 'Orbit $letter',
    floor: floor,
    anchor: p(126, 122),
    capacity: 80,
    initialBookings: legacy
        .where((state) => state == SeatAvailability.booked)
        .length,
    blockedAdmissions: legacy
        .where((state) => state == SeatAvailability.locked)
        .length,
  );
}

VenueDeck _lunar(int index) {
  final left = index == 0 ? 86.0 : 196.0;
  const width = 78.0;
  const depth = 81.0;
  Offset across(double t, double d) =>
      Offset(left + t * width, 196 + 6 * 4 * t * (1 - t) + d);
  return _deck(
    zone: SeatZone.vip,
    index: index,
    point: across,
    viewingAngle: (t) => (t - 0.5) * 0.18,
    label: across(0.5, 8),
    columns: 6,
    inset: 0.112,
    firstRow: 22,
    rowStep: 12.55,
    depth: depth,
    size: const Size(10.4, 9.4),
  );
}

VenueDeck _star(int index) {
  final side = index < 2;
  final right = index.isOdd;
  Offset rail(double t) => side
      ? Offset(63 + 15 * (2 * t - 1) * (2 * t - 1), 89 + 173 * t)
      : Offset(45 + 121 * t, 295 + 27 * (2 * t - t * t));
  Offset tangent(double t) =>
      side ? Offset(60 * (2 * t - 1), 173) : Offset(121, 54 * (1 - t));
  Offset point(double t, double depth) {
    final v = tangent(t);
    final outward = Offset(-v.dy, v.dx) * (depth / v.distance);
    final p = rail(t) + outward;
    return right ? Offset(360 - p.dx, p.dy) : p;
  }

  double angle(double t) {
    final v = tangent(t);
    final a = math.atan2(v.dy, v.dx);
    return right ? -a : a;
  }

  return _deck(
    zone: SeatZone.standard,
    index: index,
    point: point,
    viewingAngle: angle,
    label: side ? Offset(right ? 311 : 49, 92) : point(0.53, 6),
    columns: 5,
    inset: side ? 0.14 : 0.12,
    firstRow: 13.4,
    rowStep: 9.6,
    depth: 57,
    size: const Size(7.15, 6.35),
  );
}

VenueDeck _deck({
  required SeatZone zone,
  required int index,
  required Offset Function(double, double) point,
  required double Function(double) viewingAngle,
  required Offset label,
  required int columns,
  required double inset,
  required double firstRow,
  required double rowStep,
  required double depth,
  required Size size,
}) {
  const rows = 5;
  final letter = String.fromCharCode(65 + index);
  final name = '${zone.nameOnMap} $letter';
  final prefix = zone == SeatZone.vip ? 'VIP' : 'STANDARD';
  final hasBenches = zone == SeatZone.standard;
  List<Offset> curve(double offset, [double from = 0, double to = 1]) {
    final divisions = ((to - from) * 30).ceil();
    return [
      for (var i = 0; i <= divisions; i++)
        point(from + (to - from) * i / divisions, offset),
    ];
  }

  Path strip(double start, double end, [double from = 0, double to = 1]) =>
      Path()..addPolygon([
        ...curve(start, from, to),
        ...curve(end, from, to).reversed,
      ], true);
  const benchStart = 0.075;
  const benchEnd = 0.925;
  const seam = 0.0027;
  double depthAt(int row) => firstRow + row * rowStep;
  double columnAt(int column) => hasBenches
      ? benchStart + (benchEnd - benchStart) * column / columns
      : inset + (1 - 2 * inset) * column / (columns - 1);
  double centerAt(int column) => hasBenches
      ? (columnAt(column) + columnAt(column + 1)) / 2
      : columnAt(column);
  final seats = [
    for (var row = 0; row < rows; row++)
      for (var column = 0; column < columns; column++)
        _seat(
          prefix,
          letter,
          name,
          zone,
          row,
          column,
          index,
          point(centerAt(column), depthAt(row)),
          viewingAngle(centerAt(column)),
          size,
          columns,
          hasBenches
              ? strip(
                  depthAt(row) - 2.65,
                  depthAt(row) + 2.25,
                  columnAt(column) + seam,
                  columnAt(column + 1) - seam,
                )
              : null,
        ),
  ];
  return VenueDeck(
    name: name,
    zone: zone,
    surface: strip(0, depth),
    labelAt: label,
    frontEdge: curve(0),
    tiers: [
      for (var row = 0; row < rows; row++)
        strip(
          row == 0 ? 0 : firstRow + (row - 0.5) * rowStep,
          row == rows - 1 ? depth : firstRow + (row + 0.5) * rowStep,
        ),
    ],
    seats: seats,
    benches: [
      if (hasBenches)
        for (var row = 0; row < rows; row++)
          BenchRow(
            riser: strip(depthAt(row) - 4, depthAt(row) - 2.5),
            frontLip: strip(
              depthAt(row) + 2.25,
              depthAt(row) + 3.6,
              benchStart,
              benchEnd,
            ),
            spine: strip(
              depthAt(row) - 2.95,
              depthAt(row) + 3.85,
              benchStart,
              benchEnd,
            ),
          ),
    ],
  );
}

SeatPosition _seat(
  String prefix,
  String letter,
  String section,
  SeatZone zone,
  int row,
  int col,
  int index,
  Offset center,
  double angle,
  Size size,
  int columns,
  Path? benchSurface,
) => SeatPosition(
  id: '$prefix-$letter-${String.fromCharCode(65 + row)}${(col + 1).toString().padLeft(2, '0')}',
  section: section,
  zone: zone,
  anchor: center,
  size: size,
  angle: angle,
  benchSurface: benchSurface,
  availability: _availability(row * columns + col, index),
);

SeatAvailability _availability(int index, int section) =>
    switch ((index + 4 * section) % 19) {
      11 => SeatAvailability.locked,
      0 || 14 => SeatAvailability.booked,
      _ => SeatAvailability.available,
    };
