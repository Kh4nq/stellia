import 'package:flutter_test/flutter_test.dart';
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';

void main() {
  test('The U arena has 162 targets, eight sections and 320 admissions', () {
    final venue = buildMockVenue();
    expect(venue.targets, hasLength(162));
    expect(venue.capacity, 320);
    expect(venue.admissions.map((floor) => floor.capacity), [80, 80]);
    expect(venue.capacityFor(SeatZone.vip), 60);
    expect(venue.capacityFor(SeatZone.standard), 100);
    expect(venue.decks.map((deck) => deck.seats.length), [
      30,
      30,
      25,
      25,
      25,
      25,
    ]);
    expect(
      venue.positions.map((position) => position.availability).toSet(),
      unorderedEquals(SeatAvailability.values),
    );
  });

  test('All numbered IDs and world poses are deterministic and unique', () {
    final venue = buildMockVenue();
    final expected = {
      for (final (prefix, sections, columns) in [
        ('VIP', 'AB', 6),
        ('STANDARD', 'ABCD', 5),
      ])
        for (final section in sections.split(''))
          for (final row in 'ABCDE'.split(''))
            for (var col = 1; col <= columns; col++)
              '$prefix-$section-${row}0$col',
    };
    expect(venue.positions.map((seat) => seat.id).toSet(), expected);
    expect(venue.byId, hasLength(162));
    Iterable<Object> snapshot(Venue input) => input.positions.map(
      (seat) =>
          (seat.id, seat.zone, seat.bounds, seat.angle, seat.availability),
    );
    expect(snapshot(venue), orderedEquals(snapshot(buildMockVenue())));
  });

  test('Orbit polygons and rotated Star seats share visible hit geometry', () {
    final venue = buildMockVenue();
    expect(venue.admissions.map((floor) => floor.section), [
      'Orbit A',
      'Orbit B',
    ]);
    expect(venue.decks.map((deck) => deck.name), [
      'Lunar A',
      'Lunar B',
      'Star A',
      'Star B',
      'Star C',
      'Star D',
    ]);
    final left = venue.decks[2];
    final right = venue.decks[3];
    expect(left.labelAt.dx, lessThan(70));
    expect(right.labelAt.dx, greaterThan(290));
    expect(venue.decks[4].labelAt.dy, greaterThan(290));
    expect(venue.decks[5].labelAt.dy, greaterThan(290));
    expect(left.seats[0].angle.abs(), greaterThan(1));
    expect(left.seats[0].angle, isNot(left.seats[4].angle));
    expect(left.seats[0].angle, closeTo(-right.seats[0].angle, 0.001));
    expect(
      venue.decks[0].seats.first.localShape.width,
      greaterThan(left.seats.first.localShape.width),
    );
    for (final floor in venue.admissions) {
      expect(floor.contains(floor.anchor), isTrue);
      expect(
        floor.contains(floor.bounds.topLeft + const Offset(.2, .2)),
        isFalse,
      );
    }
    for (final seat in venue.positions) {
      expect(seat.contains(seat.anchor), isTrue);
      expect(
        seat.contains(seat.toWorld(Offset(seat.localShape.left + .3, 0))),
        isTrue,
      );
      expect(
        seat.contains(
          seat.toWorld(
            seat.localShape.outerRect.topLeft + const Offset(.1, .1),
          ),
        ),
        isFalse,
      );
    }
  });

  test(
    'Interactive targets do not overlap and seats remain on their decks',
    () {
      final venue = buildMockVenue();
      final arena = Offset.zero & venue.size;
      for (final deck in venue.decks) {
        for (final seat in deck.seats) {
          expect(deck.surface.contains(seat.anchor), isTrue, reason: seat.id);
          for (final corner in [
            seat.localShape.outerRect.topLeft,
            seat.localShape.outerRect.topRight,
            seat.localShape.outerRect.bottomLeft,
            seat.localShape.outerRect.bottomRight,
          ]) {
            expect(
              deck.surface.contains(seat.toWorld(corner)),
              isTrue,
              reason: seat.id,
            );
          }
        }
      }
      for (final (index, target) in venue.targets.indexed) {
        expect(
          arena.contains(target.bounds.topLeft),
          isTrue,
          reason: target.id,
        );
        expect(
          arena.contains(target.bounds.bottomRight),
          isTrue,
          reason: target.id,
        );
        expect(
          target.bounds.overlaps(venue.catwalk),
          isFalse,
          reason: target.id,
        );
        expect(
          target.bounds.overlaps(venue.satelliteStage),
          isFalse,
          reason: target.id,
        );
        for (final other in venue.targets.skip(index + 1)) {
          expect(
            target.bounds.overlaps(other.bounds),
            isFalse,
            reason: '${target.id} / ${other.id}',
          );
        }
      }
    },
  );
}
