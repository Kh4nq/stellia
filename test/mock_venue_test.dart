import 'package:flutter_test/flutter_test.dart';
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';

void main() {
  test('Venue has 200 positions across the eight V3 sections', () {
    final venue = buildMockVenue();

    expect(venue.positions, hasLength(200));
    expect(
      venue.sections.map((section) => section.positions.length),
      orderedEquals([20, 20, 30, 30, 25, 25, 25, 25]),
    );
    expect(
      venue.positions.where((position) => position.zone == SeatZone.standing),
      hasLength(40),
    );
    expect(
      venue.positions.where((position) => position.zone == SeatZone.vip),
      hasLength(60),
    );
    expect(
      venue.positions.where((position) => position.zone == SeatZone.standard),
      hasLength(100),
    );
    expect(
      venue.positions.map((position) => position.availability).toSet(),
      unorderedEquals(SeatAvailability.values),
    );
  });

  test('Position IDs, availability, and world bounds are deterministic', () {
    final venue = buildMockVenue();
    final ids = venue.positions.map((position) => position.id).toSet();
    expect(ids, hasLength(200));
    expect(ids, containsAll(['VIP-A-B02', 'VIP-A-B03']));

    Iterable<Object> snapshot(Venue layout) => layout.positions.map(
      (position) =>
          (position.id, position.zone, position.bounds, position.availability),
    );
    expect(snapshot(venue), orderedEquals(snapshot(buildMockVenue())));
  });

  test('Position geometry fits curved sections and leaves clear aisles', () {
    final venue = buildMockVenue();
    final venueBounds = Offset.zero & venue.size;

    for (final section in venue.sections) {
      final band = section.band;
      expect(band.topAt(0.5), greaterThan(band.topAt(0)));
      for (final position in section.positions) {
        final bounds = position.bounds;
        final left = (bounds.left - band.edges.left) / band.edges.width;
        final right = (bounds.right - band.edges.left) / band.edges.width;
        expect(left, greaterThan(0), reason: position.id);
        expect(right, lessThan(1), reason: position.id);
        expect(bounds.top, greaterThan(band.topAt(left)), reason: position.id);
        expect(bounds.top, greaterThan(band.topAt(right)), reason: position.id);
        expect(
          bounds.bottom,
          lessThan(band.bottomAt(left)),
          reason: position.id,
        );
        expect(
          bounds.bottom,
          lessThan(band.bottomAt(right)),
          reason: position.id,
        );
        expect(
          venueBounds.contains(bounds.topLeft),
          isTrue,
          reason: position.id,
        );
        expect(
          venueBounds.contains(bounds.bottomRight),
          isTrue,
          reason: position.id,
        );
        expect(bounds.overlaps(venue.catwalk), isFalse, reason: position.id);
        expect(
          bounds.overlaps(venue.satelliteStage),
          isFalse,
          reason: position.id,
        );
      }
    }

    final positions = venue.positions;
    for (var index = 0; index < positions.length; index++) {
      final position = positions[index];
      final overlaps = positions
          .skip(index + 1)
          .any((other) => position.bounds.overlaps(other.bounds));
      expect(overlaps, isFalse, reason: position.id);
    }
  });
}
