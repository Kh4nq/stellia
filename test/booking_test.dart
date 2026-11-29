import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stellia/features/booking/booking.dart';
import 'package:stellia/features/booking/booking_lock.dart' as fallback;
import 'package:stellia/features/booking/booking_repository.dart';
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';
import 'package:stellia/features/seating/seat_selection_controller.dart';

void main() {
  test(
    'Local transaction fallback queues in order and releases after failure',
    () async {
      final gate = Completer<void>();
      final steps = <int>[];
      final first = fallback.runBookingTransaction(() async {
        steps.add(1);
        await gate.future;
        steps.add(2);
        throw StateError('simulated storage failure');
      });
      final observedFailure = expectLater(first, throwsStateError);
      final second = fallback.runBookingTransaction(() async {
        steps.add(3);
        return 42;
      });
      final third = fallback.runBookingTransaction(() async => steps.add(4));
      expect(steps, [1]);
      gate.complete();
      await observedFailure;
      expect(await second, 42);
      await third;
      expect(steps, [1, 2, 3, 4]);
    },
  );
  final orbit = mockVenue.admissions.first;
  final orbitB = mockVenue.admissions.last;

  test(
    'A mixed booking persists once and restores all ownership after restart',
    () async {
      String? stored;
      final write = Completer<void>();
      final repository = BookingRepository(
        read: () async => stored,
        write: (payload) async {
          await write.future;
          stored = payload;
        },
      );
      final selection = SeatSelectionController(mockVenue, repository);
      addTearDown(selection.dispose);
      await selection.loadBookings();
      expect(selection.setQuantity(orbit, 3), isTrue);
      selection.toggle('VIP-A-B02');
      expect(selection.ticketCount, 4);
      expect(selection.totalPrice, 4370000);
      final pending = selection.bookSelected();
      expect(selection.saving, isTrue);
      expect(stored, isNull);
      await expectLater(
        selection.bookSelected(),
        throwsA(isA<BookingConflict>()),
      );
      write.complete();
      final booking = await pending;
      expect(booking.ticketCount, 4);
      expect(
        booking.tickets.whereType<AdmissionTicket>().single.subtotal,
        2970000,
      );
      expect(booking.total, 4370000);
      expect(booking.timestamp.isUtc, isTrue);
      expect(selection.ticketCount, 0);
      expect(jsonDecode(stored!)['version'], 2);
      await expectLater(
        repository.save(booking, mockVenue),
        throwsA(isA<BookingConflict>()),
      );

      final restarted = SeatSelectionController(mockVenue, repository);
      addTearDown(restarted.dispose);
      await restarted.loadBookings();
      expect(restarted.bookings.single.id, booking.id);
      expect(restarted.ownedQuantity(orbit), 3);
      expect(restarted.remaining(orbit), orbit.saleCapacity - 3);
      expect(restarted.canEdit(orbit), isTrue);
      for (final (id, state, owned) in [
        ('VIP-A-B02', SeatAvailability.booked, true),
        ('VIP-A-A01', SeatAvailability.booked, false),
        ('VIP-A-B06', SeatAvailability.locked, false),
      ]) {
        final target = restarted.positionById(id)!;
        expect(restarted.availabilityOf(target), state);
        expect(restarted.isPurchased(id), owned);
        restarted.toggle(id);
      }
      expect(restarted.selectedIds, isEmpty);
      expect(
        restarted.positionById('VIP-A-B02')!.availability,
        SeatAvailability.available,
      );
    },
  );

  test(
    'Zone edits, removal, pending availability and clear-all use one inventory',
    () async {
      final selection = SeatSelectionController(
        mockVenue,
        BookingRepository(read: () async => null, write: (_) async {}),
      );
      addTearDown(selection.dispose);
      await selection.loadBookings();
      expect(
        [
          orbit.initialBookings,
          orbit.blockedAdmissions,
          orbitB.initialBookings,
          orbitB.blockedAdmissions,
        ],
        [3, 1, 2, 1],
      );
      final max = selection.maxQuantity(orbit);
      expect(selection.setQuantity(orbit, 3), isTrue);
      expect(selection.remaining(orbit), max - 3);
      expect(selection.maxQuantity(orbit), max);
      expect(selection.setQuantity(orbit, max + 1), isFalse);
      expect(selection.setQuantity(orbit, -1), isFalse);
      expect(selection.setQuantity(orbit, max), isTrue);
      expect(selection.remaining(orbit), 0);
      expect(selection.setQuantity(orbit, 0), isTrue);
      expect(selection.selectedZones, isEmpty);
      selection.setQuantity(orbitB, 2);
      selection.toggle('VIP-A-B02');
      selection.remove('VIP-A-B02');
      expect(selection.ticketCount, 2);
      selection.remove(orbitB.id);
      expect(selection.ticketCount, 0);
      selection.setQuantity(orbit, 1);
      selection.toggle('VIP-A-B02');
      selection.clear();
      expect(selection.lineCount, 0);
      expect(selection.totalPrice, 0);
    },
  );

  test('Legacy bookings retain dates, quantities, historical prices and existing seats', () async {
    String? stored = jsonEncode({
      'version': 1,
      'bookings': [
        {
          'id': 'legacy-1',
          'timestamp': '2026-11-27T10:00:00Z',
          'total': 4240000,
          'tickets': [
            {
              'seatId': 'STANDING-A-A02',
              'category': 'standing',
              'price': 900000,
            },
            {
              'seatId': 'STANDING-A-A03',
              'category': 'standing',
              'price': 900000,
            },
            {
              'seatId': 'STANDING-B-A01',
              'category': 'standing',
              'price': 1050000,
            },
            {'seatId': 'VIP-A-B02', 'category': 'vip', 'price': 1390000},
          ],
        },
      ],
    });
    final original = stored;
    final repository = BookingRepository(
      read: () async => stored,
      write: (data) async => stored = data,
    );
    final selection = SeatSelectionController(mockVenue, repository);
    addTearDown(selection.dispose);
    await selection.loadBookings();
    final legacy = selection.bookings.single;
    expect(legacy.id, 'legacy-1');
    expect(legacy.timestamp, DateTime.utc(2026, 11, 27, 10));
    expect(legacy.total, 4240000);
    expect(legacy.tickets.whereType<NumberedTicket>().single.price, 1390000);
    expect(legacy.tickets.whereType<AdmissionTicket>().first.quantity, 2);
    expect(selection.ownedQuantity(orbit), 2);
    expect(selection.ownedQuantity(orbitB), 1);
    expect(selection.remaining(orbit), 74);
    expect(selection.isPurchased('VIP-A-B02'), isTrue);
    expect(stored, original);
    expect((await repository.load()).single.toJson(), legacy.toJson());
    selection.setQuantity(orbit, 2);
    await selection.bookSelected();
    final after = await repository.load();
    expect(jsonDecode(stored!)['version'], 2);
    expect(after.first.toJson(), legacy.toJson());
    expect(selection.ownedQuantity(orbit), 4);
  });

  test('The repository serializes competing mixed purchases without partial finalization', () async {
    String? stored;
    BookingRepository repo() => BookingRepository(
      read: () async => stored,
      write: (data) async => stored = data,
    );
    final first = SeatSelectionController(mockVenue, repo());
    final second = SeatSelectionController(mockVenue, repo());
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    await first.loadBookings();
    await second.loadBookings();
    first.setQuantity(orbit, orbit.saleCapacity);
    first.toggle('VIP-A-B02');
    second.setQuantity(orbit, 3);
    second.toggle('VIP-A-B03');
    final a = first.bookSelected();
    final b = expectLater(
      second.bookSelected(),
      throwsA(isA<BookingConflict>()),
    );
    await a;
    await b;
    expect(second.ticketCount, 4);
    expect(second.remaining(orbit), 0);
    expect(second.maxQuantity(orbit), 0);
    expect(second.isPurchased('VIP-A-B03'), isFalse);
    expect((await repo().load()), hasLength(1));
    expect(second.setQuantity(orbit, 1), isFalse);
    expect(second.setQuantity(orbit, 0), isTrue);
    expect(second.canEdit(orbit), isFalse);
  });

  test('Locked floors reject admissions', () async {
    final locked = AdmissionZone(
      id: orbit.id,
      section: orbit.section,
      floor: orbit.floor,
      anchor: orbit.anchor,
      capacity: 80,
      initialBookings: 3,
      blockedAdmissions: 1,
      locked: true,
    );
    final venue = Venue(
      size: mockVenue.size,
      mainStage: mockVenue.mainStage,
      catwalk: mockVenue.catwalk,
      satelliteStage: mockVenue.satelliteStage,
      decks: mockVenue.decks,
      admissions: [locked, orbitB],
    );
    final selection = SeatSelectionController(
      venue,
      BookingRepository(read: () async => null, write: (_) async {}),
    );
    addTearDown(selection.dispose);
    await selection.loadBookings();
    expect(selection.canEdit(locked), isFalse);
    expect(selection.setQuantity(locked, 1), isFalse);
    expect(selection.remaining(locked), 0);
  });

  test(
    'Failed storage preserves the entire cart and existing malformed data',
    () async {
      String? stored;
      final repository = BookingRepository(
        read: () async => stored,
        write: (_) async => throw StateError('disk unavailable'),
      );
      expect(await repository.load(), isEmpty);
      final selection = SeatSelectionController(mockVenue, repository);
      addTearDown(selection.dispose);
      await selection.loadBookings();
      selection.setQuantity(orbit, 2);
      selection.toggle('VIP-A-B02');
      await expectLater(selection.bookSelected(), throwsStateError);
      expect(selection.ticketCount, 3);
      expect(selection.bookings, isEmpty);
      expect(selection.isPurchased('VIP-A-B02'), isFalse);
      expect(selection.saving, isFalse);
      for (final value in [
        '{broken',
        '{"version":2,"bookings":[{"id":"broken"}]}',
        '{"version":3,"bookings":[]}',
      ]) {
        stored = value;
        await expectLater(repository.load(), throwsFormatException);
        expect(stored, value);
      }
    },
  );
}
