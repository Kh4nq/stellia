import 'dart:ui';

import 'venue.dart';

final mockVenue = buildMockVenue();

Venue buildMockVenue() {
  return Venue(
    size: const Size(360, 423),
    mainStage: const CurvedBand(
      Rect.fromLTRB(66, 13, 294, 39),
      topBow: -8,
      bottomBow: 10,
      bottomInset: 6,
    ),
    catwalk: const Rect.fromLTRB(172, 46, 188, 193),
    satelliteStage: Rect.fromCircle(center: const Offset(180, 196), radius: 17),
    entrance: const Offset(180, 410),
    sections: [
      for (final (index, left) in [65.0, 204.0].indexed)
        _section(
          SeatZone.standing,
          index,
          'ĐỨNG',
          'STANDING',
          Rect.fromLTWH(left, 60, 91, 74),
          rows: 4,
          columns: 5,
          horizontalInset: 13,
          rowSpacing: 14,
          markSize: const Size.square(7.5),
        ),
      for (final (index, left) in [10.0, 209.0].indexed)
        _section(
          SeatZone.vip,
          index,
          'VIP',
          'VIP',
          Rect.fromLTWH(left, 151, 141, 105),
          rows: 5,
          columns: 6,
          horizontalInset: 13,
          rowSpacing: 16,
          markSize: const Size(9.5, 7.5),
        ),
      for (final (index, left) in [0.0, 92.0, 186.0, 278.0].indexed)
        _section(
          SeatZone.standard,
          index,
          'PHỔ THÔNG',
          'STANDARD',
          Rect.fromLTWH(left, 280, 82, 102),
          rows: 5,
          columns: 5,
          horizontalInset: 12,
          rowSpacing: 15,
          markSize: const Size(9, 7.5),
        ),
    ],
  );
}

VenueSection _section(
  SeatZone zone,
  int sectionIndex,
  String labelPrefix,
  String idPrefix,
  Rect edges, {
  required int rows,
  required int columns,
  required double horizontalInset,
  required double rowSpacing,
  required Size markSize,
}) {
  final letter = String.fromCharCode(65 + sectionIndex);
  final band = CurvedBand(edges, topBow: 7, bottomBow: 10);
  final positions = <SeatPosition>[];
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < columns; column++) {
      final x =
          edges.left +
          horizontalInset +
          (edges.width - 2 * horizontalInset) * column / (columns - 1);
      final fraction = (x - edges.left) / edges.width;
      final center = Offset(x, band.topAt(fraction) + 27 + row * rowSpacing);
      final rowName = String.fromCharCode(65 + row);
      final number = (column + 1).toString().padLeft(2, '0');
      positions.add(
        SeatPosition(
          id: '$idPrefix-$letter-$rowName$number',
          zone: zone,
          bounds: Rect.fromCenter(
            center: center,
            width: markSize.width,
            height: markSize.height,
          ),
          availability: _availability(row * columns + column, sectionIndex),
        ),
      );
    }
  }

  return VenueSection(
    label: '$labelPrefix $letter · ${positions.length}',
    band: band,
    positions: positions,
  );
}

SeatAvailability _availability(int index, int section) {
  final pattern = (index + 4 * section) % 19;
  return switch (pattern) {
    11 => SeatAvailability.locked,
    0 || 14 => SeatAvailability.booked,
    _ => SeatAvailability.available,
  };
}
