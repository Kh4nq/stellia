import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../booking/booking.dart';
import '../booking/booking_inventory.dart';
import '../booking/booking_repository.dart';
import 'data/venue.dart';

class SeatSelectionController extends ChangeNotifier {
  SeatSelectionController(this.venue, this._repository);

  final Venue venue;
  final BookingRepository _repository;
  late BookingInventory _inventory = BookingInventory(venue);
  final Set<String> _selected = {};
  final Map<String, int> _quantities = {};
  List<Booking> _bookings = const [];
  bool _loading = false;
  bool _ready = false;
  bool _saving = false;
  bool _disposed = false;
  String? _storageError;
  late final Set<String> selectedIds = UnmodifiableSetView(_selected);

  bool get loading => _loading;
  bool get ready => _ready;
  bool get saving => _saving;
  String? get storageError => _storageError;
  List<Booking> get bookings => _bookings;

  ArenaTarget? targetById(String id) => venue.byId[id];
  SeatPosition? positionById(String id) => switch (targetById(id)) {
    final SeatPosition seat => seat,
    _ => null,
  };
  String sectionOf(String id) => targetById(id)?.section ?? id;
  bool isPurchased(String id) => _inventory.ownsSeat(id);
  SeatAvailability availabilityOf(SeatPosition position) =>
      isPurchased(position.id)
      ? SeatAvailability.booked
      : position.availability;
  bool canSelect(SeatPosition position) =>
      ready &&
      !saving &&
      availabilityOf(position) == SeatAvailability.available;

  int ownedQuantity(AdmissionZone zone) => _inventory.ownedFor(zone.id);
  int quantityFor(AdmissionZone zone) => _quantities[zone.id] ?? 0;
  int maxQuantity(AdmissionZone zone) => _inventory.remaining(zone);
  int remaining(AdmissionZone zone) =>
      max(0, maxQuantity(zone) - quantityFor(zone));
  bool canEdit(AdmissionZone zone) =>
      ready && !saving && (maxQuantity(zone) > 0 || quantityFor(zone) > 0);

  int availableFor(SeatZone zone) => zone == SeatZone.standing
      ? venue.admissions.fold(0, (sum, floor) => sum + remaining(floor))
      : venue.positions
            .where(
              (seat) =>
                  seat.zone == zone &&
                  availabilityOf(seat) == SeatAvailability.available &&
                  !_selected.contains(seat.id),
            )
            .length;

  int get ticketCount =>
      _selected.length + _quantities.values.fold(0, (a, b) => a + b);
  int get lineCount => _selected.length + _quantities.length;
  Iterable<SeatPosition> get selectedPositions =>
      _selected.map((id) => positionById(id)!);
  Iterable<AdmissionZone> get selectedZones =>
      _quantities.keys.map((id) => venue.byId[id]! as AdmissionZone);
  Iterable<BookingTicket> get pendingTickets sync* {
    for (final zone in selectedZones) {
      yield AdmissionTicket(zone.id, quantityFor(zone), zone.zone.price);
    }
    for (final seat in selectedPositions) {
      yield NumberedTicket.fromPosition(seat);
    }
  }

  int get totalPrice =>
      pendingTickets.fold(0, (sum, line) => sum + line.subtotal);

  Future<void> loadBookings() async {
    if (_loading || _ready) return;
    _loading = true;
    _storageError = null;
    notifyListeners();
    try {
      _restore(await _repository.load());
      _ready = true;
    } on FormatException {
      _storageError = 'Dữ liệu vé không đọc được. Dữ liệu cũ đã được giữ lại.';
    } catch (_) {
      _storageError = 'Không thể tải vé đã lưu.';
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  bool setQuantity(AdmissionZone zone, int quantity) {
    if (!ready ||
        saving ||
        !identical(venue.byId[zone.id], zone) ||
        quantity < 0 ||
        quantity > maxQuantity(zone)) {
      return false;
    }
    if (quantity == quantityFor(zone)) return true;
    if (quantity == 0) {
      _quantities.remove(zone.id);
    } else {
      _quantities[zone.id] = quantity;
    }
    notifyListeners();
    return true;
  }

  void toggle(String id) {
    final position = positionById(id);
    if (position == null || !canSelect(position)) return;
    if (!_selected.remove(id)) _selected.add(id);
    notifyListeners();
  }

  void remove(String id) {
    if (_saving) return;
    if (_selected.remove(id) || _quantities.remove(id) != null) {
      notifyListeners();
    }
  }

  void clear() {
    if (_saving || lineCount == 0) return;
    _selected.clear();
    _quantities.clear();
    notifyListeners();
  }

  Future<Booking> bookSelected() async {
    if (!ready ||
        saving ||
        lineCount == 0 ||
        selectedPositions.any((seat) => !canSelect(seat)) ||
        selectedZones.any((zone) => quantityFor(zone) > maxQuantity(zone))) {
      throw const BookingConflict();
    }
    final now = DateTime.now().toUtc();
    final suffix = Random.secure().nextInt(1 << 30).toRadixString(36);
    final booking = Booking(
      id: 'ST-${now.microsecondsSinceEpoch.toRadixString(36)}-$suffix'
          .toUpperCase(),
      timestamp: now,
      tickets: pendingTickets,
    );
    _saving = true;
    notifyListeners();
    try {
      _restore(await _repository.save(booking, venue));
      _selected.clear();
      _quantities.clear();
      return booking;
    } on BookingConflict {
      // Another browser tab may have changed inventory. Keep this cart editable.
      _restore(await _repository.load());
      rethrow;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _restore(List<Booking> records) {
    _inventory = BookingInventory.restore(venue, records);
    _bookings = List.unmodifiable(records);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
