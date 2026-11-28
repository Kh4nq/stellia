import 'dart:ui';

import 'venue.dart';

final mockVenue = buildMockVenue();

Venue buildMockVenue() {
  return Venue(
    size: const Size(360, 423),
    mainStage: const CurvedBand(
      Rect.fromLTRB(50, 23, 310, 49),
      topBow: -13,
      bottomBow: 9,
      bottomInset: 18,
    ),
    catwalk: const Rect.fromLTRB(171, 52, 189, 197),
    satelliteStage: Rect.fromCircle(center: const Offset(180, 199), radius: 21),
    entrance: const Offset(180, 410),
    sections: [
      for (final (index, left) in [60.0, 200.0].indexed)
        _section(
          SeatZone.standing,
          index,
          'STANDING',
          'Orbit',
          CurvedBand(
            Rect.fromLTWH(left, 71, 100, 67),
            topBow: 5,
            bottomBow: 9,
            bottomInset: 3,
          ),
          rows: 4,
          columns: 5,
          horizontalInset: 12,
          rowSpacing: 14,
          markSize: const Size.square(7),
        ),
      for (final (index, left) in [13.0, 207.0].indexed)
        _section(
          SeatZone.vip,
          index,
          'VIP',
          'Lunar',
          CurvedBand(
            Rect.fromLTWH(left, 150, 140, 106),
            topBow: 9,
            bottomBow: 11,
            bottomInset: 5,
          ),
          rows: 5,
          columns: 6,
          horizontalInset: 15,
          rowSpacing: 17,
          markSize: const Size(12.5, 9),
        ),
      for (final (index, left) in [10.0, 95.0, 185.0, 273.0].indexed)
        _section(
          SeatZone.standard,
          index,
          'STANDARD',
          'Star',
          CurvedBand(
            Rect.fromLTWH(left, index == 0 || index == 3 ? 271 : 280, 77, 94),
            topBow: 5,
            bottomBow: 8,
            bottomInset: 3,
          ),
          rows: 5,
          columns: 5,
          horizontalInset: 11,
          rowSpacing: 14,
          markSize: const Size(8.5, 7),
        ),
    ],
  );
}

VenueSection _section(
  SeatZone zone,
  int sectionIndex,
  String idPrefix,
  String labelPrefix,
  CurvedBand band, {
  required int rows,
  required int columns,
  required double horizontalInset,
  required double rowSpacing,
  required Size markSize,
}) {
  final letter = String.fromCharCode(65 + sectionIndex);
  final edges = band.edges;
  final positions = <SeatPosition>[];
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < columns; column++) {
      final x =
          edges.left +
          horizontalInset +
          (edges.width - 2 * horizontalInset) * column / (columns - 1);
      final fraction = (x - edges.left) / edges.width;
      final center = Offset(x, band.topAt(fraction) + 20 + row * rowSpacing);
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
    columns: columns,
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
