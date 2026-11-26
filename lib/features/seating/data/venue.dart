import 'dart:ui';

enum SeatZone {
  standing('Khu đứng', 990000),
  vip('VIP', 1400000),
  standard('Phổ thông', 690000);

  const SeatZone(this.label, this.price);

  final String label;
  final int price;
}

enum SeatAvailability { available, booked, locked }

class SeatPosition {
  const SeatPosition({
    required this.id,
    required this.zone,
    required this.bounds,
    required this.availability,
  });

  final String id;
  final SeatZone zone;
  final Rect bounds;
  final SeatAvailability availability;
}

/// The straight edges and midpoint bows of a band in venue coordinates.
class CurvedBand {
  const CurvedBand(
    this.edges, {
    required this.topBow,
    required this.bottomBow,
    this.bottomInset = 0,
  });

  final Rect edges;
  final double topBow;
  final double bottomBow;
  final double bottomInset;

  double topAt(double fraction) => edges.top + _bowAt(fraction) * topBow;
  double bottomAt(double fraction) =>
      edges.bottom + _bowAt(fraction) * bottomBow;

  double _bowAt(double fraction) => 4 * fraction * (1 - fraction);
}

class VenueSection {
  VenueSection({
    required this.label,
    required this.band,
    required List<SeatPosition> positions,
  }) : positions = List.unmodifiable(positions);

  final String label;
  final CurvedBand band;
  final List<SeatPosition> positions;
}

class Venue {
  Venue({
    required this.size,
    required this.mainStage,
    required this.catwalk,
    required this.satelliteStage,
    required this.entrance,
    required List<VenueSection> sections,
  }) : sections = List.unmodifiable(sections),
       positions = List.unmodifiable(
         sections.expand((section) => section.positions),
       );

  final Size size;
  final CurvedBand mainStage;
  final Rect catwalk;
  final Rect satelliteStage;
  final Offset entrance;
  final List<VenueSection> sections;
  final List<SeatPosition> positions;
}
