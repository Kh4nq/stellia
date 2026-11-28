import 'dart:ui';

enum SeatZone {
  standing('Khu đứng', 990000),
  vip('VIP', 1400000),
  standard('Phổ thông', 690000);

  const SeatZone(this.label, this.price);

  final String label;
  final int price;

  double get seatCorner => switch (this) {
    SeatZone.standing => 0,
    SeatZone.vip => 2.5,
    SeatZone.standard => 1.25,
  };
}

enum SeatAvailability { available, booked, locked }

class SeatPosition {
  SeatPosition({
    required this.id,
    required this.zone,
    required this.bounds,
    required this.availability,
  }) : roundedBounds = zone == SeatZone.standing
           ? null
           : RRect.fromRectXY(bounds, zone.seatCorner, zone.seatCorner);

  final String id;
  final SeatZone zone;
  final Rect bounds;
  final RRect? roundedBounds;
  final SeatAvailability availability;

  bool contains(Offset point) {
    final rounded = roundedBounds;
    if (rounded != null) return rounded.contains(point);

    // Standing positions use the same oval as Canvas.drawOval.
    final dx = (2 * point.dx - bounds.left - bounds.right) / bounds.width;
    final dy = (2 * point.dy - bounds.top - bounds.bottom) / bounds.height;
    return dx * dx + dy * dy <= 1;
  }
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
    required this.columns,
    required List<SeatPosition> positions,
  }) : positions = List.unmodifiable(positions);

  final String label;
  final CurvedBand band;
  final int columns;
  final List<SeatPosition> positions;

  SeatZone get zone => positions.first.zone;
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
