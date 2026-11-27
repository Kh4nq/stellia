import '../seating/data/venue.dart';

class BookingTicket {
  const BookingTicket({
    required this.seatId,
    required this.zone,
    required this.price,
  });

  BookingTicket.fromPosition(SeatPosition position)
    : seatId = position.id,
      zone = position.zone,
      price = position.zone.price;

  final String seatId;
  final SeatZone zone;
  final int price;

  static BookingTicket? fromJson(Object? value) {
    if (value case {
      'seatId': final String id,
      'category': final String category,
      'price': final int price,
    }) {
      for (final zone in SeatZone.values) {
        if (zone.name == category && id.isNotEmpty && price > 0) {
          return BookingTicket(seatId: id, zone: zone, price: price);
        }
      }
    }
    return null;
  }

  Map<String, Object> toJson() => {
    'seatId': seatId,
    'category': zone.name,
    'price': price,
  };
}

class Booking {
  Booking({
    required this.id,
    required this.timestamp,
    required Iterable<BookingTicket> tickets,
  }) : tickets = List.unmodifiable(tickets);

  final String id;
  final DateTime timestamp;
  final List<BookingTicket> tickets;

  int get total => tickets.fold(0, (sum, ticket) => sum + ticket.price);

  static Booking? fromJson(Object? value) {
    if (value case {
      'id': final String id,
      'timestamp': final String time,
      'tickets': final List<Object?> entries,
      'total': final int total,
    }) {
      final timestamp = DateTime.tryParse(time);
      if (id.isEmpty || timestamp == null || entries.isEmpty) return null;
      final tickets = <BookingTicket>[];
      final ids = <String>{};
      for (final entry in entries) {
        final ticket = BookingTicket.fromJson(entry);
        if (ticket == null || !ids.add(ticket.seatId)) return null;
        tickets.add(ticket);
      }
      final booking = Booking(id: id, timestamp: timestamp, tickets: tickets);
      if (booking.total == total) return booking;
    }
    return null;
  }

  Map<String, Object> toJson() => {
    'id': id,
    'timestamp': timestamp.toUtc().toIso8601String(),
    'tickets': tickets.map((ticket) => ticket.toJson()).toList(),
    'total': total,
  };
}
