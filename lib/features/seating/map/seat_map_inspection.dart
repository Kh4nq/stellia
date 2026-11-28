import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/venue.dart';

class SeatMapInspection extends ChangeNotifier {
  SeatPosition? _hovered;
  SeatPosition? _details;
  Timer? _timer;

  SeatPosition? get hovered => _hovered;
  SeatPosition? get details => _details;

  void hover(SeatPosition? position) {
    if (identical(position, _hovered)) return;
    _timer?.cancel();
    _hovered = position;
    _details = null;
    if (position != null) {
      _timer = Timer(const Duration(milliseconds: 450), () {
        _details = position;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void showOnTouch(SeatPosition position) {
    _timer?.cancel();
    _hovered = null;
    _details = position;
    _timer = Timer(const Duration(seconds: 3), clear);
    notifyListeners();
  }

  void clearHover() {
    if (_hovered != null) clear();
  }

  void clear() {
    _timer?.cancel();
    if (_hovered == null && _details == null) return;
    _hovered = null;
    _details = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
