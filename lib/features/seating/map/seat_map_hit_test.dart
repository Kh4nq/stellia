import 'dart:ui';

import '../data/venue.dart';
import 'seat_map_camera.dart';

ArenaTarget? hitTestPosition(
  Venue venue,
  SeatMapTransform transform,
  Offset localPoint,
) {
  if (!(Offset.zero & transform.viewport).contains(localPoint)) return null;
  final worldPoint = transform.viewportToWorld(localPoint);
  ArenaTarget? hit;
  for (final target in venue.targets) {
    if (!target.contains(worldPoint)) continue;
    // Malformed overlapping layouts have no unambiguous hit.
    if (hit != null) return null;
    hit = target;
  }
  return hit;
}
