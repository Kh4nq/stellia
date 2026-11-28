import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../seating/data/venue.dart';
import 'booking.dart';
import 'booking_inventory.dart';
import 'booking_lock.dart' if (dart.library.js_interop) 'booking_lock_web.dart';

export 'booking.dart' show BookingConflict;

class BookingRepository {
  const BookingRepository({required this._read, required this._write});

  factory BookingRepository.local() {
    final preferences = SharedPreferencesAsync();
    return BookingRepository(
      read: () => preferences.getString(storageKey),
      write: (value) => preferences.setString(storageKey, value),
    );
  }

  static const storageKey = 'stellia.bookings';
  static const _version = 2;
  static final _legacyStanding = RegExp(r'^STANDING-([AB])-([A-D])0([1-5])$');
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;

  Future<List<Booking>> load() async {
    final source = await _read();
    if (source == null) return [];
    final decoded = jsonDecode(source);
    if (decoded
        case {
          'version': final int version,
          'bookings': final List<Object?> entries,
        }
        when version == 1 || version == _version) {
      final ids = <String>{};
      final legacyIds = <String>{};
      final records = <Booking>[];
      for (final entry in entries) {
        final booking = _readBooking(entry, version, legacyIds);
        if (booking == null || !ids.add(booking.id)) {
          throw const FormatException(
            'Invalid or duplicate booking in stored history',
          );
        }
        records.add(booking);
      }
      return records;
    }
    throw const FormatException('Unsupported or malformed booking storage');
  }

  Future<List<Booking>> save(Booking booking, Venue venue) =>
      runBookingTransaction(() async {
        final existing = await load();
        final inventory = BookingInventory.restore(venue, existing);
        if (existing.any((record) => record.id == booking.id) ||
            !inventory.consume(booking.tickets)) {
          throw const BookingConflict();
        }
        final updated = [...existing, booking];
        // v1 is decoded on read. A successful purchase writes the whole ledger as v2.
        await _write(
          jsonEncode({
            'version': _version,
            'bookings': updated.map((record) => record.toJson()).toList(),
          }),
        );
        return updated;
      });

  static Booking? _readBooking(
    Object? entry,
    int version,
    Set<String> legacyIds,
  ) {
    if (entry case {
      'id': final String id,
      'timestamp': final String time,
      'tickets': final List<Object?> entries,
      'total': final int total,
    }) {
      final timestamp = DateTime.tryParse(time);
      if (id.isEmpty || timestamp == null || entries.isEmpty) return null;
      final tickets = <BookingTicket>[];
      final admissionCounts = <(String, int), int>{};
      for (final value in entries) {
        if (version == 1) {
          if (value
              case {
                'seatId': final String seat,
                'category': final String category,
                'price': final int price,
              }
              when seat.isNotEmpty && price > 0 && legacyIds.add(seat)) {
            if (category == 'standing') {
              final match = _legacyStanding.firstMatch(seat);
              if (match == null) return null;
              final section = match[1]!.codeUnitAt(0) - 65;
              final row = match[2]!.codeUnitAt(0) - 65;
              final column = int.parse(match[3]!) - 1;
              final pattern = (row * 5 + column + section * 4) % 19;
              if (pattern == 0 || pattern == 11 || pattern == 14) return null;
              final key = ('ORBIT-${match[1]}', price);
              admissionCounts.update(
                key,
                (quantity) => quantity + 1,
                ifAbsent: () => 1,
              );
            } else if (category == 'vip' || category == 'standard') {
              tickets.add(
                NumberedTicket(seat, SeatZone.values.byName(category), price),
              );
            } else {
              return null;
            }
          } else {
            return null;
          }
        } else {
          final ticket = BookingTicket.read(value);
          if (ticket == null) return null;
          tickets.add(ticket);
        }
      }
      for (final entry in admissionCounts.entries) {
        final (zone, price) = entry.key;
        tickets.add(AdmissionTicket(zone, entry.value, price));
      }
      final booking = Booking(id: id, timestamp: timestamp, tickets: tickets);
      if (booking.total == total) return booking;
    }
    return null;
  }
}
