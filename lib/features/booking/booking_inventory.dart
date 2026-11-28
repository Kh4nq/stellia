import '../seating/data/venue.dart';
import 'booking.dart';

/// Completed inventory only. Pending quantities are held by the selection.
class BookingInventory {
  BookingInventory(this.venue);

  factory BookingInventory.restore(Venue venue, Iterable<Booking> records) {
    final inventory = BookingInventory(venue);
    for (final booking in records) {
      if (!inventory.consume(booking.tickets)) {
        throw const FormatException(
          'Booking history conflicts with venue inventory',
        );
      }
    }
    return inventory;
  }

  final Venue venue;
  final _purchased = <String>{};
  final _admissions = <String, int>{};

  bool ownsSeat(String id) => _purchased.contains(id);
  int ownedFor(String id) => _admissions[id] ?? 0;
  int remaining(AdmissionZone zone) => zone.saleCapacity - ownedFor(zone.id);

  /// Validates the entire booking before changing either inventory pool.
  bool consume(Iterable<BookingTicket> tickets) {
    final seats = <String>{};
    final admissions = <String, int>{};
    for (final line in tickets) {
      if (line.price <= 0) return false;
      final target = venue.byId[line.targetId];
      switch ((line, target)) {
        case (NumberedTicket ticket, SeatPosition seat)
            when seat.zone == ticket.zone &&
                seat.availability == SeatAvailability.available &&
                !ownsSeat(seat.id) &&
                seats.add(seat.id):
          break;
        case (AdmissionTicket ticket, AdmissionZone zone)
            when ticket.quantity > 0:
          final next = (admissions[zone.id] ?? 0) + ticket.quantity;
          if (next > remaining(zone)) return false;
          admissions[zone.id] = next;
        default:
          return false;
      }
    }
    if (seats.isEmpty && admissions.isEmpty) return false;
    _purchased.addAll(seats);
    for (final entry in admissions.entries) {
      _admissions.update(
        entry.key,
        (quantity) => quantity + entry.value,
        ifAbsent: () => entry.value,
      );
    }
    return true;
  }
}
