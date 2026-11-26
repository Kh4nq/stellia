import 'dart:collection';

import 'package:flutter/foundation.dart';

import 'data/venue.dart';

class SeatSelectionController extends ChangeNotifier {
  SeatSelectionController(this.venue)
    : _positionsById = {
        for (final position in venue.positions) position.id: position,
      };

  final Venue venue;
  final Map<String, SeatPosition> _positionsById;
  final Set<String> _selected = {};
  late final Set<String> selectedIds = UnmodifiableSetView(_selected);

  Iterable<SeatPosition> get selectedPositions =>
      _selected.map((id) => _positionsById[id]!);
  int get totalPrice =>
      selectedPositions.fold(0, (total, seat) => total + seat.zone.price);

  void toggle(String id) {
    final position = _positionsById[id];
    if (position?.availability != SeatAvailability.available) return;
    if (!_selected.remove(id)) _selected.add(id);
    notifyListeners();
  }
}
