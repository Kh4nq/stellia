import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../booking/booking.dart';
import '../booking/booking_repository.dart';
import 'data/venue.dart';

class SeatSelectionController extends ChangeNotifier {
  SeatSelectionController(this.venue, this._repository)
    : _positionsById = {
        for (final position in venue.positions) position.id: position,
      } {
    for (final section in venue.sections) {
      final name = section.label.split(' · ').first;
      for (final position in section.positions) {
        _sections[position.id] = name;
      }
    }
  }

  final Venue venue;
  final BookingRepository _repository;
  final Map<String, SeatPosition> _positionsById;
  final _sections = <String, String>{};
  final Set<String> _selected = {};
  final _purchased = <String>{};
  List<Booking> _bookings = const [];
  bool _loading = false;
  bool _ready = false;
  bool _saving = false;
  bool _disposed = false;
  late final Set<String> selectedIds = UnmodifiableSetView(_selected);

  bool get loading => _loading;
  bool get ready => _ready;
  bool get saving => _saving;
  List<Booking> get bookings => _bookings;
  String sectionOf(String id) => _sections[id] ?? '';
  SeatPosition? positionById(String id) => _positionsById[id];
  bool isPurchased(String id) => _purchased.contains(id);
  SeatAvailability availabilityOf(SeatPosition position) =>
      isPurchased(position.id)
      ? SeatAvailability.booked
      : position.availability;
  bool canSelect(SeatPosition position) =>
      ready &&
      !saving &&
      availabilityOf(position) == SeatAvailability.available;

  Future<void> loadBookings() async {
    if (_loading || _ready) return;
    _loading = true;
    notifyListeners();
    try {
      _restore(await _repository.load());
      _ready = true;
    } catch (_) {
      // Keep selection disabled while ownership cannot be read.
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Iterable<SeatPosition> get selectedPositions =>
      _selected.map((id) => _positionsById[id]!);
  int get totalPrice =>
      selectedPositions.fold(0, (total, seat) => total + seat.zone.price);

  void toggle(String id) {
    final position = _positionsById[id];
    if (position == null || !canSelect(position)) return;
    if (!_selected.remove(id)) _selected.add(id);
    notifyListeners();
  }

  void remove(String id) {
    if (!_saving && _selected.remove(id)) notifyListeners();
  }

  void clear() {
    if (_saving || _selected.isEmpty) return;
    _selected.clear();
    notifyListeners();
  }

  Future<Booking> bookSelected() async {
    final positions = selectedPositions.toList();
    if (positions.isEmpty ||
        positions.any((position) => !canSelect(position))) {
      throw const BookingConflict();
    }
    final now = DateTime.now().toUtc();
    final suffix = Random.secure().nextInt(1 << 30).toRadixString(36);
    final booking = Booking(
      id: 'ST-${now.microsecondsSinceEpoch.toRadixString(36)}-$suffix'
          .toUpperCase(),
      timestamp: now,
      tickets: positions.map(BookingTicket.fromPosition),
    );
    _saving = true;
    notifyListeners();
    try {
      _restore(await _repository.save(booking));
      _selected.clear();
      return booking;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _restore(List<Booking> records) {
    _bookings = List.unmodifiable(
      records.where(
        (record) => record.tickets.every((ticket) {
          final position = _positionsById[ticket.seatId];
          return position?.zone == ticket.zone &&
              position?.availability == SeatAvailability.available;
        }),
      ),
    );
    _purchased
      ..clear()
      ..addAll(
        _bookings.expand(
          (record) => record.tickets.map((ticket) => ticket.seatId),
        ),
      );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
