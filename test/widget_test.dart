import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Tooltip;
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/map/seat_map_painter.dart';
import 'package:stellia/main.dart' as app;

void main() {
  final map = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is SeatMapPainter,
  );
  const resetLabel = 'Về góc nhìn tổng';
  final resetControl = find.byWidgetPredicate(
    (widget) => widget is Tooltip && widget.message == resetLabel,
  );
  bool resetIsAccessible(WidgetTester tester) => tester.semantics
      .simulatedAccessibilityTraversal()
      .any((node) => node.label == resetLabel);

  double resetOpacity(WidgetTester tester) {
    final opacity = find.ancestor(
      of: resetControl,
      matching: find.byType(AnimatedOpacity),
    );
    final fade = find.descendant(
      of: opacity,
      matching: find.byType(FadeTransition),
    );
    return tester.widget<FadeTransition>(fade.first).opacity.value;
  }

  Future<void> wheel(WidgetTester tester, Offset position, double delta) =>
      tester.sendEventToBinding(
        PointerScrollEvent(
          kind: PointerDeviceKind.mouse,
          position: position,
          scrollDelta: Offset(0, delta),
        ),
      );

  SeatMapPainter painter(WidgetTester tester) =>
      tester.widget<CustomPaint>(map).painter! as SeatMapPainter;

  Offset seatPoint(WidgetTester tester, String id) {
    final viewport = tester.getSize(map);
    final world = mockVenue.positions
        .firstWhere((seat) => seat.id == id)
        .bounds
        .center;
    return tester.getTopLeft(map) +
        painter(tester).camera.transformFor(viewport).worldToViewport(world);
  }

  Future<void> launch(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    app.main();
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Reset is hidden at fit, and the Canvas receives wheel input beneath it',
    (tester) async {
      await launch(tester);
      final camera = painter(tester).camera;
      final cursor = tester.getBottomRight(map) - const Offset(28, 28);

      expect(resetOpacity(tester), 0);
      expect(resetIsAccessible(tester), isFalse);
      expect(find.byTooltip('Phóng to'), findsNothing);
      expect(find.byTooltip('Thu nhỏ'), findsNothing);

      await wheel(tester, cursor, -150);
      expect(camera.zoom, greaterThan(1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(resetOpacity(tester), allOf(greaterThan(0), lessThan(1)));
      await tester.pumpAndSettle();
      expect(resetOpacity(tester), 1);
      expect(resetIsAccessible(tester), isTrue);
      expect(
        tester.getBottomRight(map) - tester.getBottomRight(resetControl),
        const Offset(8, 8),
      );

      await wheel(tester, tester.getCenter(map), 300);
      await tester.pumpAndSettle();
      expect(camera.zoom, 1);
      expect(resetOpacity(tester), 0);
      expect(resetIsAccessible(tester), isFalse);
    },
  );

  testWidgets(
    'Launches the venue with one map painter and an empty selection',
    (tester) async {
      await launch(tester);

      expect(find.text('Chọn vị trí'), findsOneWidget);
      expect(find.text('200 vị trí'), findsOneWidget);
      expect(find.text('Chưa chọn vị trí'), findsOneWidget);
      expect(find.text('0 ₫'), findsOneWidget);
      expect(map, findsOneWidget);
    },
  );

  testWidgets(
    'Taps toggle available seats, update totals, and ignore unavailable positions',
    (tester) async {
      await launch(tester);
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(find.text('01 vé đã chọn'), findsOneWidget);
      expect(find.text('1.400.000 ₫'), findsOneWidget);

      await tester.tapAt(seatPoint(tester, 'STANDING-A-A02'));
      await tester.pump();
      expect(find.text('02 vé đã chọn'), findsOneWidget);
      expect(find.text('2.390.000 ₫'), findsOneWidget);

      await tester.tapAt(seatPoint(tester, 'VIP-A-A01')); // Booked.
      await tester.tapAt(seatPoint(tester, 'VIP-A-B06')); // Locked.
      await tester.tapAt(tester.getCenter(map)); // Empty center aisle.
      await tester.pump();
      expect(
        painter(tester).selection.selectedIds,
        unorderedEquals(['VIP-A-B02', 'STANDING-A-A02']),
      );
      expect(find.text('2.390.000 ₫'), findsOneWidget);

      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(find.text('01 vé đã chọn'), findsOneWidget);
      expect(find.text('990.000 ₫'), findsOneWidget);
    },
  );

  testWidgets(
    'Pinch and pan avoid accidental taps, and animated reset preserves selection',
    (tester) async {
      await launch(tester);
      final camera = painter(tester).camera;
      final viewport = tester.getSize(map);
      final center = tester.getCenter(map);
      final leftStart = seatPoint(tester, 'VIP-A-B05');
      final rightStart = seatPoint(tester, 'VIP-B-B02');
      final left = await tester.startGesture(leftStart, pointer: 1);
      final right = await tester.startGesture(rightStart, pointer: 2);
      await left.moveBy(const Offset(-45, 0));
      await right.moveBy(const Offset(45, 0));
      await left.up();
      await right.up();
      await tester.pumpAndSettle();
      expect(camera.zoom, greaterThan(1));
      expect(resetIsAccessible(tester), isTrue);
      expect(painter(tester).selection.selectedIds, isEmpty);

      final beforePan = camera.transformFor(viewport).origin;
      await tester.dragFrom(center, const Offset(15, 45));
      await tester.pump();
      expect(
        camera.transformFor(viewport).origin.dy,
        greaterThan(beforePan.dy),
      );
      expect(painter(tester).selection.selectedIds, isEmpty);

      await tester.tapAt(seatPoint(tester, 'VIP-A-B05'));
      await tester.pump();
      expect(painter(tester).selection.selectedIds, ['VIP-A-B05']);

      final beforeReset = camera.zoom;
      expect(find.text('1.400.000 ₫'), findsOneWidget);
      await tester.tap(resetControl);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(camera.zoom, allOf(greaterThan(1), lessThan(beforeReset)));
      expect(resetOpacity(tester), 1);
      expect(resetIsAccessible(tester), isTrue);
      await tester.pump(const Duration(milliseconds: 201));
      expect(camera.zoom, 1);
      expect(resetIsAccessible(tester), isFalse);
      await tester.pump(const Duration(milliseconds: 75));
      expect(resetOpacity(tester), allOf(greaterThan(0), lessThan(1)));
      await tester.pumpAndSettle();
      expect(resetOpacity(tester), 0);
      expect(
        camera.transformFor(viewport).origin,
        offsetMoreOrLessEquals(Offset.zero),
      );
      await tester.tapAt(seatPoint(tester, 'VIP-A-A01')); // Booked.
      await tester.tapAt(seatPoint(tester, 'VIP-A-B06')); // Locked.
      await tester.pump();
      expect(painter(tester).selection.selectedIds, ['VIP-A-B05']);
      expect(find.text('01 vé đã chọn'), findsOneWidget);
      expect(find.text('1.400.000 ₫'), findsOneWidget);
    },
  );
}
