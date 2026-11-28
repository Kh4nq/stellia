import 'dart:convert';

import '../event/stellia_event.dart';
import '../seating/data/venue.dart';
import 'booking.dart';

/// Issued passes are a read-only view of a committed booking ledger entry.
class DigitalTicket {
  DigitalTicket._(this.booking, this.line, this.admissionOrdinal, this.index);

  final Booking booking;
  final BookingTicket line;
  final int? admissionOrdinal;
  final int index;

  String get targetId => line.targetId;
  String? get seatId => line is NumberedTicket ? targetId : null;
  SeatZone get zone => line.zone;
  int get price => line.price;

  late final String id = _reference();

  String _reference() {
    final order = base64Url.encode(utf8.encode(booking.id)).replaceAll('=', '');
    return '$order.$targetId${admissionOrdinal == null ? '' : '.$admissionOrdinal'}';
  }

  late final String qrPayload = 'STELLIA-DEMO:1:${StelliaEvent.id}:$id';
  String get serial =>
      '${booking.id.split('-').last.toUpperCase()} / ${index.toString().padLeft(2, '0')}';

  static List<DigitalTicket> issue(Booking booking) {
    final zoneOrdinals = <String, int>{};
    final passes = <DigitalTicket>[];
    for (final line in booking.tickets) {
      for (var slot = 0; slot < line.quantity; slot++) {
        final ordinal = line is AdmissionTicket
            ? zoneOrdinals.update(
                line.targetId,
                (count) => count + 1,
                ifAbsent: () => 1,
              )
            : null;
        passes.add(DigitalTicket._(booking, line, ordinal, passes.length + 1));
      }
    }
    return List.unmodifiable(passes);
  }
}
