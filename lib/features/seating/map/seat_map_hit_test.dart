import 'dart:ui';

import '../data/venue.dart';
import 'seat_map_camera.dart';

SeatPosition? hitTestPosition(
  Venue venue,
  SeatMapTransform transform,
  Offset localPoint,
) {
  if (!(Offset.zero & transform.viewport).contains(localPoint)) return null;
  final worldPoint = transform.viewportToWorld(localPoint);
  SeatPosition? hit;
  for (final position in venue.positions) {
    if (!position.contains(worldPoint)) continue;
    // A malformed layout with overlapping marks has no unambiguous hit here.
    if (hit != null) return null;
    hit = position;
  }
  return hit;
}
