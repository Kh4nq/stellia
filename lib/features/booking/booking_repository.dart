import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'booking.dart';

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
  static const _version = 1;
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;

  Future<List<Booking>> load() async {
    final source = await _read();
    if (source == null) return [];
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      return [];
    }
    if (decoded case {'version': final int version}) {
      if (version != _version) {
        throw const FormatException('Unsupported booking storage version');
      }
    }
    if (decoded case {
      'version': _version,
      'bookings': final List<Object?> entries,
    }) {
      final records = <Booking>[];
      final bookingIds = <String>{};
      final seatIds = <String>{};
      for (final entry in entries) {
        final booking = Booking.fromJson(entry);
        if (booking == null ||
            bookingIds.contains(booking.id) ||
            booking.tickets.any((ticket) => seatIds.contains(ticket.seatId))) {
          continue;
        }
        bookingIds.add(booking.id);
        seatIds.addAll(booking.tickets.map((ticket) => ticket.seatId));
        records.add(booking);
      }
      return records;
    }
    return [];
  }

  Future<List<Booking>> save(Booking booking) async {
    final existing = await load();
    final requested = booking.tickets.map((ticket) => ticket.seatId).toSet();
    if (existing.any(
      (record) =>
          record.id == booking.id ||
          record.tickets.any((ticket) => requested.contains(ticket.seatId)),
    )) {
      throw const BookingConflict();
    }
    final updated = [...existing, booking];
    await _write(
      jsonEncode({
        'version': _version,
        'bookings': updated.map((record) => record.toJson()).toList(),
      }),
    );
    return updated;
  }
}

class BookingConflict implements Exception {
  const BookingConflict();
}
