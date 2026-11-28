import 'dart:math' as math;
import 'dart:ui';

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

  test('Orbit polygons and Lunar chairs share visible hit geometry', () {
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
      expect(seat.footprint.contains(seat.anchor), isTrue);
      if (seat.zone == SeatZone.standard) continue;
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
    'Five continuous benches on each Star deck preserve independent segments',
    () {
      final venue = buildMockVenue();
      for (final deck in venue.decks.where(
        (deck) => deck.zone == SeatZone.standard,
      )) {
        expect(deck.benches, hasLength(5));
        for (final (index, row) in deck.benches.indexed) {
          final seats = deck.seats.skip(index * 5).take(5).toList();
          for (final seat in seats) {
            expect(seat.footprint, same(seat.benchSurface));
            expect(row.spine.contains(seat.anchor), isTrue);
            expect(row.riser.contains(seat.anchor), isFalse);
            expect(seats.where((other) => other.contains(seat.anchor)), [seat]);
          }
        }
      }

      // On Star A the seam follows the rail normal, not a bounding-box edge.
      Offset sideSeat(double t) {
        final tangent = Offset(60 * (2 * t - 1), 173);
        return Offset(
              63 + 15 * math.pow(2 * t - 1, 2).toDouble(),
              89 + 173 * t,
            ) +
            Offset(-tangent.dy, tangent.dx) * (13.4 / tangent.distance);
      }

      final left = venue.byId['STANDARD-A-A01']!;
      final right = venue.byId['STANDARD-A-A02']!;
      const seam = .075 + .85 / 5;
      expect(left.contains(sideSeat(seam - .004)), isTrue);
      expect(right.contains(sideSeat(seam + .004)), isTrue);
      expect(
        venue.targets.where((target) => target.contains(sideSeat(seam))),
        isEmpty,
      );
      expect(
        venue.decks[2].benches.first.spine.contains(sideSeat(seam)),
        isTrue,
      );
    },
  );

  test(
    'Interactive targets do not overlap and seats remain on their decks',
    () {
      final venue = buildMockVenue();
      final arena = Offset.zero & venue.size;
      for (final deck in venue.decks) {
        for (final seat in deck.seats) {
          expect(deck.surface.contains(seat.anchor), isTrue, reason: seat.id);
          expect(
            Path.combine(
              PathOperation.difference,
              seat.footprint,
              deck.surface,
            ).getBounds().isEmpty,
            isTrue,
            reason: seat.id,
          );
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
          if (!target.bounds.overlaps(other.bounds)) continue;
          Path footprint(ArenaTarget target) => switch (target) {
            SeatPosition seat => seat.footprint,
            AdmissionZone zone => zone.floor,
          };
          expect(
            Path.combine(
              PathOperation.intersect,
              footprint(target),
              footprint(other),
            ).getBounds().isEmpty,
            isTrue,
            reason: '${target.id} / ${other.id}',
          );
        }
      }
    },
  );
}
