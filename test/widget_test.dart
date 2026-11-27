import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Tooltip;
import 'package:stellia/app.dart';
import 'package:stellia/features/booking/booking_repository.dart';
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';
import 'package:stellia/features/seating/map/seat_map_painter.dart';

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

  Future<void> launch(
    WidgetTester tester, {
    BookingRepository? repository,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      StelliaApp(
        bookingRepository:
            repository ??
            BookingRepository(read: () async => null, write: (_) async {}),
      ),
    );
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
    'VIP filtering preserves selections and rejects taps outside the category',
    (tester) async {
      await launch(tester);
      await tester.tapAt(seatPoint(tester, 'STANDING-A-A02'));
      await tester.tap(find.text('VIP'));
      await tester.pumpAndSettle();
      expect(find.text('60 vị trí VIP'), findsOneWidget);
      expect(find.text('990.000 ₫'), findsOneWidget);
      expect(painter(tester).filter.value, SeatZone.vip);

      await tester.tapAt(seatPoint(tester, 'STANDING-A-A02'));
      await tester.tapAt(seatPoint(tester, 'STANDING-A-A03'));
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(
        painter(tester).selection.selectedIds,
        unorderedEquals(['STANDING-A-A02', 'VIP-A-B02']),
      );
      expect(find.text('2.390.000 ₫'), findsOneWidget);
      await tester.tap(find.text('Phổ thông'));
      await tester.pump();
      expect(find.text('100 vị trí Phổ thông'), findsOneWidget);
      await tester.tap(find.text('Tất cả'));
      await tester.pump();
      expect(find.text('200 vị trí'), findsOneWidget);
      expect(find.text('02 vé đã chọn'), findsOneWidget);
    },
  );

  testWidgets(
    'Hover after pan and zoom and a touch hold inspect the same seats without toggling',
    (tester) async {
      await launch(tester);
      final viewport = tester.getSize(map);
      final center = viewport.center(Offset.zero);
      final camera = painter(tester).camera;
      camera.moveFocalPoint(viewport, center, center, scaleBy: 1.6);
      camera.moveFocalPoint(viewport, center, center + const Offset(20, -22));
      await tester.pumpAndSettle();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(5, 5));
      await mouse.moveTo(seatPoint(tester, 'VIP-A-B05'));
      await tester.pump(const Duration(milliseconds: 449));
      expect(find.text('VIP-A-B05'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('VIP-A-B05'), findsOneWidget);
      expect(find.text('1.400.000 ₫ · Còn trống'), findsOneWidget);
      expect(painter(tester).inspection.hovered?.id, 'VIP-A-B05');

      camera.moveFocalPoint(viewport, center, center + const Offset(15, 15));
      await tester.pump();
      expect(find.text('VIP-A-B05'), findsNothing);
      await mouse.removePointer();
      await tester.longPressAt(seatPoint(tester, 'VIP-A-B05'));
      await tester.pump();
      expect(find.text('VIP-A-B05'), findsOneWidget);
      expect(painter(tester).selection.selectedIds, isEmpty);
      await tester.tap(find.text('Khu đứng'));
      await tester.pump();
      expect(find.text('VIP-A-B05'), findsNothing);
    },
  );

  testWidgets(
    'Dragging up opens the sheet and removals sync without resetting the view or filter',
    (tester) async {
      await launch(tester);
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.tapAt(seatPoint(tester, 'STANDING-A-A02'));
      await tester.tap(find.text('VIP'));
      await wheel(tester, tester.getCenter(map), -220);
      await tester.pumpAndSettle();
      final zoom = painter(tester).camera.zoom;
      await tester.drag(find.text('VỊ TRÍ CỦA BẠN'), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('selected-VIP-A-B02')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('selected-STANDING-A-A02')),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Bỏ VIP-A-B02'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('selected-VIP-A-B02')), findsNothing);
      expect(painter(tester).selection.selectedIds, ['STANDING-A-A02']);
      expect(painter(tester).selection.totalPrice, 990000);
      await tester.tap(find.text('Bỏ chọn tất cả'));
      await tester.pumpAndSettle();
      expect(painter(tester).selection.selectedIds, isEmpty);
      expect(painter(tester).selection.totalPrice, 0);
      await tester.tap(find.byTooltip('Thu gọn vé'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa chọn vị trí'), findsOneWidget);
      expect(painter(tester).camera.zoom, zoom);
      expect(painter(tester).filter.value, SeatZone.vip);

      await tester.drag(find.text('VỊ TRÍ CỦA BẠN'), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(find.text('Vé đã chọn'), findsOneWidget);
      await tester.drag(find.text('Vé đã chọn'), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('Tiếp tục đặt vé'), findsNothing);
    },
  );

  testWidgets(
    'Locate collapses the sheet, restores the overview, and pulses a filtered seat',
    (tester) async {
      await launch(tester);
      await tester.tapAt(seatPoint(tester, 'STANDING-A-A02'));
      await tester.tap(find.text('VIP'));
      await wheel(tester, tester.getCenter(map), -240);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem vé đã chọn'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('selected-STANDING-A-A02')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 380));
      expect(find.text('Tiếp tục đặt vé'), findsNothing);
      expect(painter(tester).camera.isAtFit(tester.getSize(map)), isTrue);
      expect(painter(tester).locatedId.value, 'STANDING-A-A02');
      expect(painter(tester).selection.selectedIds, ['STANDING-A-A02']);
      expect(painter(tester).filter.value, SeatZone.vip);
      await tester.pumpAndSettle();
      expect(painter(tester).locatedId.value, isNull);
    },
  );

  testWidgets(
    'Local checkout cancels safely, commits, and restores My Tickets on restart',
    (tester) async {
      String? stored;
      final repository = BookingRepository(
        read: () async => stored,
        write: (payload) async => stored = payload,
      );
      await launch(tester, repository: repository);
      await tester.tap(find.text('Vé của tôi'));
      await tester.pumpAndSettle();
      expect(find.text('Bạn chưa có vé nào'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pumpAndSettle();

      Future<void> openConfirmation() async {
        await tester.tap(find.text('Xem vé đã chọn'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tiếp tục đặt vé'));
        await tester.pumpAndSettle();
        expect(find.text('Xác nhận đặt vé'), findsOneWidget);
        expect(find.text('Tổng cộng 1.400.000 ₫'), findsOneWidget);
      }

      await openConfirmation();
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(find.text('01 vé đã chọn'), findsOneWidget);
      expect(stored, isNull);
      await openConfirmation();
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(find.text('Đặt vé thành công'), findsOneWidget);
      expect(stored, isNotNull);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa chọn vị trí'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(StelliaApp(bookingRepository: repository));
      await tester.pumpAndSettle();
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(find.text('Chưa chọn vị trí'), findsOneWidget);
      await tester.tap(find.text('Vé của tôi'));
      await tester.pumpAndSettle();
      final purchased = find.byKey(const ValueKey('purchased-VIP-A-B02'));
      expect(purchased, findsOneWidget);
      await tester.tap(purchased);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(painter(tester).locatedId.value, 'VIP-A-B02');
      expect(painter(tester).camera.zoom, 1);
      expect(painter(tester).selection.selectedIds, isEmpty);
      await tester.pumpAndSettle();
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
