import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:stellia/features/seating/map/seat_map_camera.dart';

void main() {
  const viewport = Size(360, 440);
  const focal = Offset(180, 220);

  testWidgets('deferred gestures compose immediately and notify per frame', (
    tester,
  ) async {
    final camera = SeatMapCamera(viewport);
    var notifications = 0;
    camera.addListener(() => notifications++);

    camera.moveFocalPoint(
      viewport,
      focal,
      focal,
      scaleBy: 2,
      deferNotification: true,
    );
    camera.moveFocalPoint(
      viewport,
      focal,
      focal,
      scaleBy: 1.2,
      deferNotification: true,
    );

    expect(camera.zoom, closeTo(2.4, 1e-9));
    expect(
      (camera.transformFor(viewport).viewportToWorld(focal) - focal).distance,
      closeTo(0, 1e-9),
    );
    expect(notifications, 0);
    await tester.pump();
    expect(notifications, 1);
    camera.dispose();
  });

  testWidgets('flushing delivers last pose and cancels pending callback', (
    tester,
  ) async {
    final camera = SeatMapCamera(viewport);
    var notifications = 0;
    camera.addListener(() => notifications++);
    camera.moveFocalPoint(
      viewport,
      focal,
      focal,
      scaleBy: 2,
      deferNotification: true,
    );
    camera.flushPendingNotification();
    expect(notifications, 1);
    await tester.pump();
    expect(notifications, 1);
    camera.dispose();
  });

  testWidgets('disposing camera cancels a scheduled notification', (
    tester,
  ) async {
    final camera = SeatMapCamera(viewport);
    var notifications = 0;
    camera.addListener(() => notifications++);
    camera.moveFocalPoint(
      viewport,
      focal,
      focal,
      scaleBy: 2,
      deferNotification: true,
    );
    camera.dispose();
    await tester.pump();
    expect(notifications, 0);
  });
}
