import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Ticket products for the fictional Stellia concert.
enum SeatZone {
  standing(
    'Khu đứng',
    'Orbit',
    990000,
    'Cổng Orbit',
    'Khu đứng tự do gần sân khấu, không có vị trí chỉ định.',
    [
      'Vào khu Orbit đã chọn',
      'Lối vào Orbit riêng',
      'Vòng tay concert',
      '2 photocard ngẫu nhiên',
    ],
  ),
  vip(
    'VIP',
    'Lunar',
    1400000,
    'Cổng Lunar VIP',
    'Ghế đánh số trên bục nâng, có chỗ ngồi rộng và lối vào ưu tiên.',
    [
      'Ghế VIP đánh số',
      'Cổng riêng và ưu tiên vào cửa',
      'Vòng tay concert',
      '3 photocard ngẫu nhiên',
      'Quà lưu niệm phiên bản đặc biệt',
    ],
  ),
  standard(
    'Phổ thông',
    'Star',
    690000,
    'Cổng Star',
    'Ghế đánh số trên khán đài vòng cung bao quanh khu biểu diễn.',
    [
      'Ghế phổ thông đánh số',
      'Lối vào khu Star',
      'Vòng tay concert',
      '1 photocard ngẫu nhiên',
    ],
  );

  const SeatZone(
    this.label,
    this.nameOnMap,
    this.price,
    this.entrance,
    this.description,
    this.benefits,
  );

  final String label;
  final String nameOnMap;
  final int price;
  final String entrance;
  final String description;
  final List<String> benefits;

  String get entryName => switch (this) {
    standing => 'Orbit Entry',
    vip => 'Lunar VIP Entry',
    standard => 'Star Entry',
  };
}

enum SeatAvailability { available, booked, locked }

sealed class ArenaTarget {
  const ArenaTarget();

  String get id;
  String get section;
  SeatZone get zone;
  Rect get bounds;
  Offset get anchor;
  bool contains(Offset point);
}

class SeatPosition extends ArenaTarget {
  SeatPosition({
    required this.id,
    required this.section,
    required this.zone,
    required this.anchor,
    required Size size,
    required this.availability,
    this.angle = 0,
    this.benchSurface,
  }) : assert(zone != SeatZone.standing),
       localShape = RRect.fromRectAndRadius(
         Rect.fromCenter(
           center: Offset.zero,
           width: size.width,
           height: size.height,
         ),
         Radius.circular(zone == SeatZone.vip ? 2.0 : 1.15),
       ),
       _cos = math.cos(angle),
       _sin = math.sin(angle);

  @override
  final String id;
  @override
  final String section;
  @override
  final SeatZone zone;
  @override
  final Offset anchor;
  final SeatAvailability availability;
  final double angle;
  final RRect localShape;
  final Path? benchSurface;
  final double _cos;
  final double _sin;

  late final Path footprint =
      benchSurface ??
      (Path()..addRRect(localShape)).transform(
        Float64List.fromList([
          _cos,
          _sin,
          0,
          0,
          -_sin,
          _cos,
          0,
          0,
          0,
          0,
          1,
          0,
          anchor.dx,
          anchor.dy,
          0,
          1,
        ]),
      );

  @override
  late final Rect bounds =
      benchSurface?.getBounds() ??
      Rect.fromCenter(
        center: anchor,
        width: localShape.width * _cos.abs() + localShape.height * _sin.abs(),
        height: localShape.width * _sin.abs() + localShape.height * _cos.abs(),
      );

  Offset toWorld(Offset point) =>
      anchor +
      Offset(
        point.dx * _cos - point.dy * _sin,
        point.dx * _sin + point.dy * _cos,
      );

  @override
  bool contains(Offset point) {
    if (!bounds.contains(point)) return false;
    if (benchSurface case final surface?) return surface.contains(point);
    final p = point - anchor;
    return localShape.contains(
      Offset(p.dx * _cos + p.dy * _sin, p.dy * _cos - p.dx * _sin),
    );
  }
}

class BenchRow {
  const BenchRow({
    required this.riser,
    required this.spine,
    required this.frontLip,
  });

  final Path riser;
  final Path spine;
  final Path frontLip;
}

class AdmissionZone extends ArenaTarget {
  AdmissionZone({
    required this.id,
    required this.section,
    required this.floor,
    required this.anchor,
    required this.capacity,
    required this.initialBookings,
    required this.blockedAdmissions,
    this.locked = false,
  }) : assert(
         initialBookings >= 0 &&
             blockedAdmissions >= 0 &&
             initialBookings + blockedAdmissions <= capacity,
       ),
       bounds = floor.getBounds();

  @override
  final String id;
  @override
  final String section;
  @override
  final Offset anchor;
  @override
  final Rect bounds;
  final Path floor;
  final int capacity;
  final int initialBookings;
  final int blockedAdmissions;
  final bool locked;

  @override
  SeatZone get zone => SeatZone.standing;

  int get saleCapacity =>
      locked ? 0 : capacity - initialBookings - blockedAdmissions;

  @override
  bool contains(Offset point) =>
      bounds.contains(point) && floor.contains(point);
}

class VenueDeck {
  VenueDeck({
    required this.name,
    required this.zone,
    required this.surface,
    required Iterable<Path> tiers,
    required Iterable<Offset> frontEdge,
    required this.labelAt,
    required Iterable<SeatPosition> seats,
    Iterable<BenchRow> benches = const [],
  }) : tiers = List.unmodifiable(tiers),
       frontEdge = List.unmodifiable(frontEdge),
       seats = List.unmodifiable(seats),
       benches = List.unmodifiable(benches);

  final String name;
  final SeatZone zone;
  final Path surface;
  final List<Path> tiers;
  final List<Offset> frontEdge;
  final Offset labelAt;
  final List<SeatPosition> seats;
  final List<BenchRow> benches;
}

/// Straight edge bounds and midpoint bows of the main stage.
class CurvedBand {
  const CurvedBand(
    this.edges, {
    required this.topBow,
    required this.bottomBow,
    required this.bottomInset,
  });

  final Rect edges;
  final double topBow;
  final double bottomBow;
  final double bottomInset;
}

class Venue {
  Venue({
    required this.size,
    required this.mainStage,
    required this.catwalk,
    required this.satelliteStage,
    required Iterable<VenueDeck> decks,
    required Iterable<AdmissionZone> admissions,
  }) : decks = List.unmodifiable(decks),
       admissions = List.unmodifiable(admissions);

  final Size size;
  final CurvedBand mainStage;
  final Rect catwalk;
  final Rect satelliteStage;
  final List<VenueDeck> decks;
  final List<AdmissionZone> admissions;
  late final List<SeatPosition> positions = List.unmodifiable(
    decks.expand((deck) => deck.seats),
  );
  late final List<ArenaTarget> targets = List.unmodifiable([
    ...admissions,
    ...positions,
  ]);
  late final Map<String, ArenaTarget> byId = Map.unmodifiable({
    for (final target in targets) target.id: target,
  });

  int capacityFor(SeatZone zone) => zone == SeatZone.standing
      ? admissions.fold(0, (sum, floor) => sum + floor.capacity)
      : positions.where((seat) => seat.zone == zone).length;

  int get capacity => positions.length + capacityFor(SeatZone.standing);
}
