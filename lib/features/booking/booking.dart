import '../seating/data/venue.dart';

sealed class BookingTicket {
  const BookingTicket(this.price);

  final int price;
  String get targetId;
  SeatZone get zone;
  int get quantity;
  int get subtotal => price * quantity;
  Map<String, Object> toJson();

  static BookingTicket? read(Object? json) => switch (json) {
    {
      'type': 'seat',
      'seatId': final String id,
      'category': final String category,
      'price': final int price,
    }
        when id.isNotEmpty &&
            price > 0 &&
            SeatZone.values.any(
              (zone) => zone != SeatZone.standing && zone.name == category,
            ) =>
      NumberedTicket(id, SeatZone.values.byName(category), price),
    {
      'type': 'admission',
      'zoneId': final String id,
      'quantity': final int quantity,
      'price': final int price,
    }
        when id.isNotEmpty && quantity > 0 && price > 0 =>
      AdmissionTicket(id, quantity, price),
    _ => null,
  };
}

class NumberedTicket extends BookingTicket {
  const NumberedTicket(this.targetId, this.zone, super.price);

  NumberedTicket.fromPosition(SeatPosition seat)
    : this(seat.id, seat.zone, seat.zone.price);

  @override
  final String targetId;
  @override
  final SeatZone zone;
  @override
  int get quantity => 1;

  @override
  Map<String, Object> toJson() => {
    'type': 'seat',
    'seatId': targetId,
    'category': zone.name,
    'price': price,
  };
}

class AdmissionTicket extends BookingTicket {
  const AdmissionTicket(this.targetId, this.quantity, super.price);

  @override
  final String targetId;
  @override
  final int quantity;
  @override
  SeatZone get zone => SeatZone.standing;

  @override
  Map<String, Object> toJson() => {
    'type': 'admission',
    'zoneId': targetId,
    'quantity': quantity,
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

  int get total => tickets.fold(0, (sum, ticket) => sum + ticket.subtotal);
  int get ticketCount =>
      tickets.fold(0, (sum, ticket) => sum + ticket.quantity);

  Map<String, Object> toJson() => {
    'id': id,
    'timestamp': timestamp.toUtc().toIso8601String(),
    'tickets': tickets.map((ticket) => ticket.toJson()).toList(),
    'total': total,
  };
}

class BookingConflict implements Exception {
  const BookingConflict();
}
