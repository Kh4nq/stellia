import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stellia/features/booking/booking_repository.dart';
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';
import 'package:stellia/features/seating/seat_selection_controller.dart';

void main() {
  test(
    'Booking persists once, restores ownership, and keeps base availability',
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
      selection.toggle('VIP-A-B02');
      selection.toggle('STANDING-A-A02');

      final pending = selection.bookSelected();
      expect(selection.saving, isTrue);
      expect(selection.totalPrice, 2390000);
      expect(stored, isNull);
      await expectLater(
        selection.bookSelected(),
        throwsA(isA<BookingConflict>()),
      );
      write.complete();
      final booking = await pending;
      expect(selection.selectedIds, isEmpty);
      expect(selection.totalPrice, 0);
      expect(selection.bookings.single.id, booking.id);
      expect(booking.total, 2390000);
      expect(booking.timestamp.isUtc, isTrue);
      expect(jsonDecode(stored!)['version'], 1);
      await expectLater(
        repository.save(booking),
        throwsA(isA<BookingConflict>()),
      );

      final restarted = SeatSelectionController(mockVenue, repository);
      addTearDown(restarted.dispose);
      await restarted.loadBookings();
      expect(restarted.bookings.single.id, booking.id);
      expect(restarted.bookings.single.tickets.map((ticket) => ticket.seatId), [
        'VIP-A-B02',
        'STANDING-A-A02',
      ]);
      expect(restarted.bookings.single.total, 2390000);
      for (final (id, state, purchased) in [
        ('VIP-A-B02', SeatAvailability.booked, true),
        ('VIP-A-A01', SeatAvailability.booked, false),
        ('VIP-A-B06', SeatAvailability.locked, false),
      ]) {
        final position = mockVenue.positions.firstWhere(
          (position) => position.id == id,
        );
        expect(restarted.availabilityOf(position), state);
        expect(restarted.isPurchased(id), purchased);
        restarted.toggle(id);
        restarted.remove(id);
      }
      expect(restarted.selectedIds, isEmpty);
      expect(
        mockVenue.positions
            .firstWhere((position) => position.id == 'VIP-A-B02')
            .availability,
        SeatAvailability.available,
      );
    },
  );

  test('Failed write preserves selection and reports no booking', () async {
    final selection = SeatSelectionController(
      mockVenue,
      BookingRepository(
        read: () async => null,
        write: (_) async => throw StateError('disk unavailable'),
      ),
    );
    addTearDown(selection.dispose);
    await selection.loadBookings();
    selection.toggle('VIP-A-B02');
    await expectLater(selection.bookSelected(), throwsStateError);
    expect(selection.selectedIds, ['VIP-A-B02']);
    expect(selection.totalPrice, 1400000);
    expect(selection.bookings, isEmpty);
    expect(selection.isPurchased('VIP-A-B02'), isFalse);
    expect(selection.saving, isFalse);
  });

  test('Missing and malformed storage is handled safely, future versions are protected', () async {
    String? stored;
    final repository = BookingRepository(
      read: () async => stored,
      write: (value) async => stored = value,
    );
    expect(await repository.load(), isEmpty);
    stored = '{invalid';
    expect(await repository.load(), isEmpty);
    stored = '{"version":1,"bookings":[{"id":"broken"},4]}';
    expect(await repository.load(), isEmpty);
    stored = '{"version":2,"bookings":[]}';
    await expectLater(repository.load(), throwsFormatException);
  });
}
