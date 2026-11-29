import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, TextButton, Tooltip;
import 'package:stellia/app.dart';
import 'package:stellia/design/stellia_style.dart';
import 'package:stellia/features/booking/booking.dart';
import 'package:stellia/features/booking/booking_repository.dart';
import 'package:stellia/features/seating/arena_controls.dart' show ArenaLegend;
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';
import 'package:stellia/features/seating/map/interactive_seat_map.dart';
import 'package:stellia/features/seating/map/seat_info_bubble.dart';
import 'package:stellia/features/seating/map/seat_map_painter.dart';
import 'package:stellia/features/seating/seat_map_screen.dart';
import 'package:stellia/features/seating/seat_selection_controller.dart';
import 'package:stellia/features/seating/ticket_sheet.dart';

void main() {
  final map = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is SeatMapPainter,
  );
  final bubble = find.byType(SeatInfoBubble);
  final card = find.descendant(of: bubble, matching: find.byType(FittedBox));
  const resetLabel = 'Về góc nhìn tổng';
  final history = find.widgetWithText(TextButton, 'Vé của tôi');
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
    final world = mockVenue.byId[id]!.anchor;
    return tester.getTopLeft(map) +
        painter(tester).camera.transformFor(viewport).worldToViewport(world);
  }

  void expectAnchored(WidgetTester tester, String id) {
    expect(bubble, findsOneWidget);
    expect(tester.widget<SeatInfoBubble>(bubble).position.id, id);
    final body = tester.getRect(card);
    final anchor = seatPoint(tester, id);
    final widget = tester.widget<SeatInfoBubble>(bubble);
    final origin = tester.getTopLeft(map);
    final seat = widget.seat.shift(origin);
    final visible = widget.viewport.shift(origin);
    expect(seat.contains(anchor), isTrue);
    expect(visible.contains(body.topLeft), isTrue);
    expect(visible.contains(body.bottomRight), isTrue);
    expect(body.overlaps(seat), isFalse);
    final nearest = Offset(
      anchor.dx.clamp(body.left, body.right),
      anchor.dy.clamp(body.top, body.bottom),
    );
    expect(
      (nearest - anchor).distance,
      lessThan(
        widget.position is AdmissionZone ? seat.longestSide / 2 + 18 : 22,
      ),
    );
  }

  final orbit = mockVenue.admissions.first;
  Future<void> chooseOrbit(WidgetTester tester, {int quantity = 1}) async {
    await tester.tapAt(seatPoint(tester, orbit.id));
    await tester.pumpAndSettle();
    final selection = painter(tester).selection;
    for (var i = selection.quantityFor(orbit); i < quantity; i++) {
      await tester.tap(find.byTooltip('Tăng số vé'));
      await tester.pump();
    }
    await tester.tap(find.text('Lưu số lượng'));
    await tester.pumpAndSettle();
  }

  Future<void> mountArena(WidgetTester tester, BookingRepository? repository) {
    final filter = ValueNotifier<SeatZone?>(null);
    final selection = SeatSelectionController(
      mockVenue,
      repository ??
          BookingRepository(read: () async => null, write: (_) async {}),
    );
    addTearDown(filter.dispose);
    addTearDown(selection.dispose);
    unawaited(selection.loadBookings());
    return tester.pumpWidget(
      MaterialApp(
        theme: stelliaTheme,
        home: SeatMapScreen(selection: selection, filter: filter),
      ),
    );
  }

  Future<void> launch(
    WidgetTester tester, {
    BookingRepository? repository,
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mountArena(tester, repository);
    await tester.pumpAndSettle();
  }

  Future<void> enterArena(WidgetTester tester) async {
    final book = find.text('Đặt vé ngay');
    await tester.ensureVisible(book);
    await tester.tap(book);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Spotlight transitions without moving the map or losing mixed picks',
    (tester) async {
      await launch(tester);
      const lunar = 'VIP-A-B02';
      const star = 'STANDARD-C-C03';
      await tester.tapAt(seatPoint(tester, lunar));
      await tester.tapAt(seatPoint(tester, star));
      await chooseOrbit(tester);
      await wheel(tester, tester.getCenter(map), -140);
      await tester.pumpAndSettle();
      final renderer = painter(tester);
      final viewport = tester.getSize(map);
      final pose = renderer.camera.transformFor(viewport);
      await tester.tap(find.text('VIP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 85));
      expect(renderer.spotlight!.isAnimating, isTrue);
      expect(renderer.emphasis!(SeatZone.standard), inExclusiveRange(0, 1));
      expect(renderer.emphasis!(SeatZone.vip), 1);
      await tester.pumpAndSettle();
      expect(renderer.emphasis!(SeatZone.standing), 0);
      expect(renderer.camera.zoom, greaterThan(1));
      expect(renderer.camera.transformFor(viewport).origin, pose.origin);
      expect(renderer.selection.selectedIds, [lunar, star]);
      expect(renderer.selection.ticketCount, 3);
      expect(renderer.selection.totalPrice, 3080000);
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      expect(renderer.emphasis!(SeatZone.standard), 1);
    },
  );

  testWidgets('Adjacent Star segments remain independent after zoom and pan', (
    tester,
  ) async {
    await launch(tester);
    const first = 'STANDARD-C-C03';
    const next = 'STANDARD-C-C04';
    await tester.tap(find.text('Phổ thông'));
    await tester.pumpAndSettle();
    await wheel(tester, seatPoint(tester, first), -320);
    await tester.pumpAndSettle();
    await tester.drag(map, const Offset(14, -22));
    await tester.pumpAndSettle();
    await tester.tapAt(seatPoint(tester, first));
    await tester.pump();
    expectAnchored(tester, first);
    await tester.tapAt(seatPoint(tester, next));
    await tester.pumpAndSettle();
    expect(painter(tester).selection.selectedIds, [first, next]);
    expect(painter(tester).selection.totalPrice, 1380000);
    await tester.tapAt(seatPoint(tester, first));
    await tester.pumpAndSettle();
    expect(painter(tester).selection.selectedIds, [next]);
    expect(painter(tester).selection.totalPrice, 690000);
  });

  Future<void> launchAppArena(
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
    await enterArena(tester);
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
      await chooseOrbit(tester);
      await tester.tap(find.text('VIP'));
      await tester.pumpAndSettle();
      expect(find.text('Lunar · VIP'), findsOneWidget);
      expect(find.text('990.000\u00a0₫'), findsOneWidget);
      expect(painter(tester).filter.value, SeatZone.vip);

      await tester.tapAt(seatPoint(tester, 'ORBIT-A'));
      await tester.tapAt(seatPoint(tester, 'ORBIT-B'));
      expect(find.byTooltip('Tăng số vé'), findsNothing);
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(painter(tester).selection.selectedIds, ['VIP-A-B02']);
      expect(painter(tester).selection.quantityFor(orbit), 1);
      expect(find.text('2.390.000\u00a0₫'), findsOneWidget);
      await tester.tap(find.text('Phổ thông'));
      await tester.pump();
      expect(find.text('Star · Phổ thông'), findsOneWidget);
      await tester.tap(find.text('Tất cả'));
      await tester.pump();
      expect(find.text('320 khách'), findsOneWidget);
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
      expect(find.text('1.400.000\u00a0₫ · Còn trống'), findsOneWidget);
      expect(painter(tester).inspection.hovered?.id, 'VIP-A-B05');
      expectAnchored(tester, 'VIP-A-B05');

      camera.moveFocalPoint(viewport, center, center + const Offset(15, 15));
      await tester.pump();
      expect(find.text('VIP-A-B05'), findsNothing);
      await mouse.removePointer();
      await tester.longPressAt(seatPoint(tester, 'VIP-A-B05'));
      await tester.pump();
      expect(find.text('VIP-A-B05'), findsOneWidget);
      expectAnchored(tester, 'VIP-A-B05');
      expect(painter(tester).selection.selectedIds, isEmpty);
      await tester.tap(find.text('Khu đứng'));
      await tester.pump();
      expect(find.text('VIP-A-B05'), findsNothing);
    },
  );

  testWidgets(
    'Orbit editing is provisional and updates the category and cart together',
    (tester) async {
      await launch(tester);
      await tester.tap(find.text('Khu đứng'));
      await tester.pumpAndSettle();
      expect(find.text('153 / 160 vé còn'), findsOneWidget);
      await tester.tap(find.text('Quyền lợi'));
      await tester.pumpAndSettle();
      expect(find.text('2 photocard ngẫu nhiên'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng quyền lợi'));
      await tester.pumpAndSettle();
      await chooseOrbit(tester, quantity: 2);
      expect(find.text('151 / 160 vé còn'), findsOneWidget);
      expect(find.text('02 vé đã chọn'), findsOneWidget);
      await tester.tapAt(seatPoint(tester, orbit.id));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('admission-quantity'));
      expect(tester.widget<Text>(field).data, '2');
      await tester.tap(find.byTooltip('Tăng số vé'));
      await tester.pump();
      expect(tester.widget<Text>(field).data, '3');
      await tester.tap(find.byTooltip('Đóng chọn số lượng'));
      await tester.pumpAndSettle();
      expect(painter(tester).selection.quantityFor(orbit), 2);

      await tester.tap(find.text('Xem vé đã chọn'));
      await tester.pumpAndSettle();
      final edit = find.byTooltip('Sửa số lượng Orbit A');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Giảm số vé'));
      await tester.pump();
      await tester.tap(find.byTooltip('Giảm số vé'));
      await tester.pump();
      await tester.tap(find.text('Bỏ chọn khu'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('selected-ORBIT-A')), findsNothing);
      expect(painter(tester).selection.ticketCount, 0);
      await tester.tap(find.byTooltip('Thu gọn vé'));
      await tester.pumpAndSettle();
      expect(find.text('153 / 160 vé còn'), findsOneWidget);
    },
  );

  testWidgets(
    'Desktop hover anchors to the upper admission floor and lower seats',
    (tester) async {
      await launch(tester, size: const Size(1200, 720));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(5, 5));
      const upper = 'ORBIT-A';
      const lower = 'STANDARD-D-E05';
      for (final id in [upper, lower]) {
        await mouse.moveTo(seatPoint(tester, id));
        await tester.pump(const Duration(milliseconds: 450));
        expectAnchored(tester, id);
        expect(find.text(id == upper ? 'Orbit A' : id), findsOneWidget);
      }
      await mouse.removePointer();
      await tester.pump();
      expect(bubble, findsNothing);
      await tester.tapAt(
        seatPoint(tester, lower),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      expect(painter(tester).selection.selectedIds, [lower]);
      expect(bubble, findsNothing);
      await tester.pump(const Duration(milliseconds: 450));
      expectAnchored(tester, lower);
      expect(find.text('690.000\u00a0₫ · Đang chọn'), findsOneWidget);
    },
  );

  testWidgets(
    'Owned Orbit admission hover stays by the zone and includes availability',
    (tester) async {
      const id = 'ORBIT-A';
      String? stored;
      final repository = BookingRepository(
        read: () async => stored,
        write: (value) async => stored = value,
      );
      await repository.save(
        Booking(
          id: 'standing-tooltip-review',
          timestamp: DateTime.utc(2026, 11, 28),
          tickets: [const AdmissionTicket(id, 1, 990000)],
        ),
        mockVenue,
      );
      await launch(tester, repository: repository);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(5, 5));
      final target = seatPoint(tester, id);
      await mouse.moveTo(target);
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('990.000\u00a0₫ · 75 / 80 vé còn'), findsOneWidget);
      expect(find.text('1 vé của bạn'), findsOneWidget);
      expect(
        (tester.getCenter(find.text('Orbit A')).dy - target.dy).abs(),
        lessThan(95),
      );
      expectAnchored(tester, id);
      await mouse.removePointer();
    },
  );

  testWidgets('Touch taps inspect and toggle only available seats', (
    tester,
  ) async {
    await launch(tester, size: const Size(300, 490));
    const available = 'STANDARD-D-E05';
    final visible = Offset.zero & tester.view.physicalSize;
    if (map.evaluate().isEmpty) {
      await tester.scrollUntilVisible(map, 100);
      await tester.pumpAndSettle();
    }
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    final viewportBottom = tester.getTopLeft(find.byType(TicketSummary)).dy;
    scroll.position.jumpTo(
      (scroll.position.pixels +
              seatPoint(tester, available).dy -
              viewportBottom +
              20)
          .clamp(0, scroll.position.maxScrollExtent)
          .toDouble(),
    );
    await tester.pump();
    expect(visible.contains(seatPoint(tester, available)), isTrue);
    await tester.tapAt(seatPoint(tester, available));
    await tester.pump();
    expectAnchored(tester, available);
    final clippedCard = tester.getRect(card);
    expect(visible.contains(clippedCard.bottomRight), isTrue);
    expect(painter(tester).selection.selectedIds, [available]);
    expect(find.text('690.000\u00a0₫ · Đang chọn'), findsOneWidget);

    await tester.tapAt(seatPoint(tester, available));
    await tester.pump();
    expectAnchored(tester, available);
    expect(find.text('690.000\u00a0₫ · Còn trống'), findsOneWidget);
    expect(painter(tester).selection.selectedIds, isEmpty);

    const booked = 'VIP-A-A01';
    const locked = 'VIP-A-B06';
    for (final (id, status) in [(booked, 'Đã đặt'), (locked, 'Bị khóa')]) {
      await tester.tapAt(seatPoint(tester, id));
      await tester.pump();
      expectAnchored(tester, id);
      expect(find.text('1.400.000\u00a0₫ · $status'), findsOneWidget);
      expect(painter(tester).selection.selectedIds, isEmpty);
    }

    await tester.longPressAt(seatPoint(tester, available));
    await tester.pump();
    expectAnchored(tester, available);
    expect(painter(tester).selection.selectedIds, isEmpty);
    await tester.tapAt(seatPoint(tester, available));
    await tester.tapAt(tester.getCenter(map));
    await tester.pump();
    expect(bubble, findsNothing);
    expect(painter(tester).selection.selectedIds, [available]);
  });

  testWidgets(
    'Pan and pinch dismiss touch information without toggling seats',
    (tester) async {
      await launch(tester);
      const id = 'VIP-A-B05';
      await tester.tapAt(seatPoint(tester, id));
      await tester.pump();
      expectAnchored(tester, id);
      await tester.dragFrom(seatPoint(tester, id), const Offset(24, 26));
      await tester.pump();
      expect(bubble, findsNothing);
      expect(painter(tester).selection.selectedIds, [id]);

      final held = await tester.startGesture(seatPoint(tester, id));
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump();
      expectAnchored(tester, id);
      await held.moveBy(const Offset(1, 1));
      await held.up();
      await tester.pump();
      expectAnchored(tester, id);
      expect(painter(tester).selection.selectedIds, [id]);
      final left = await tester.startGesture(seatPoint(tester, id), pointer: 1);
      final right = await tester.startGesture(
        seatPoint(tester, 'VIP-B-B02'),
        pointer: 2,
      );
      await left.moveBy(const Offset(-30, 0));
      await right.moveBy(const Offset(30, 0));
      await left.up();
      await right.up();
      await tester.pump(const Duration(milliseconds: 550));
      expect(bubble, findsNothing);
      expect(painter(tester).camera.zoom, greaterThan(1));
      expect(painter(tester).selection.selectedIds, [id]);
    },
  );

  testWidgets(
    'Dragging up opens the sheet and removals sync without resetting the view or filter',
    (tester) async {
      await launch(tester);
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await chooseOrbit(tester);
      await tester.tap(find.text('VIP'));
      await wheel(tester, tester.getCenter(map), -220);
      await tester.pumpAndSettle();
      final zoom = painter(tester).camera.zoom;
      final grip = find.descendant(
        of: find.byType(TicketSummary),
        matching: find.byType(StelliaGrip),
      );
      await tester.drag(grip, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('selected-VIP-A-B02')), findsOneWidget);
      expect(find.byKey(const ValueKey('selected-ORBIT-A')), findsOneWidget);

      await tester.tap(find.byTooltip('Bỏ VIP-A-B02'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('selected-VIP-A-B02')), findsNothing);
      expect(painter(tester).selection.selectedIds, isEmpty);
      expect(painter(tester).selection.quantityFor(orbit), 1);
      expect(painter(tester).selection.totalPrice, 990000);
      await tester.tap(find.text('Bỏ chọn tất cả'));
      await tester.pumpAndSettle();
      expect(painter(tester).selection.selectedIds, isEmpty);
      expect(painter(tester).selection.totalPrice, 0);
      await tester.tap(find.byTooltip('Thu gọn vé'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa chọn vé'), findsOneWidget);
      expect(painter(tester).camera.zoom, zoom);
      expect(painter(tester).filter.value, SeatZone.vip);

      await tester.drag(grip, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(find.text('Vé đã chọn'), findsOneWidget);
      await tester.drag(find.text('Vé đã chọn'), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('Tiếp tục đặt vé'), findsNothing);
    },
  );

  testWidgets(
    'Locate closes the sheet, restores the overview and pulses a filtered Orbit zone',
    (tester) async {
      await launch(tester);
      await chooseOrbit(tester);
      await tester.tap(find.text('VIP'));
      await tester.pumpAndSettle();
      await wheel(tester, tester.getCenter(map), -240);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem vé đã chọn'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('selected-ORBIT-A')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Orbit A'), findsNothing);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tiếp tục đặt vé'), findsNothing);
      expect(painter(tester).camera.isAtFit(tester.getSize(map)), isTrue);
      expect(painter(tester).camera.zoom, lessThanOrEqualTo(1.3));
      expect(painter(tester).locatedId.value, 'ORBIT-A');
      expectAnchored(tester, 'ORBIT-A');
      expect(find.text('Orbit A'), findsOneWidget);
      expect(find.text('Khu đứng tự do · Cổng Orbit'), findsOneWidget);
      expect(find.text('1 vé đang chọn'), findsOneWidget);
      expect(painter(tester).selection.quantityFor(orbit), 1);
      expect(painter(tester).filter.value, SeatZone.vip);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Orbit A'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 120));
      final fade = find.ancestor(
        of: find.text('Orbit A'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is FadeTransition && widget.child is SeatInfoBubble,
        ),
      );
      expect(
        tester.widget<FadeTransition>(fade).opacity.value,
        allOf(greaterThan(0), lessThan(1)),
      );
      await tester.pumpAndSettle();
      expect(painter(tester).locatedId.value, isNull);
      expect(find.text('Orbit A'), findsNothing);
    },
  );

  testWidgets(
    'Locator stays within the map, replaces its target and dismisses on interaction or navigation',
    (tester) async {
      await launchAppArena(tester);
      final state = tester.state<InteractiveSeatMapState>(
        find.byType(InteractiveSeatMap),
      );
      final renderer = painter(tester);
      final initial = renderer.camera.transformFor(tester.getSize(map));
      state.locate('STANDARD-D-E05');
      await tester.pump();
      final bubble = find.ancestor(
        of: find.text('STANDARD-D-E05'),
        matching: find.byType(FittedBox),
      );
      final bubbleRect = tester.getRect(bubble);
      final mapRect = tester.getRect(map);
      expect(mapRect.contains(bubbleRect.topLeft), isTrue);
      expect(mapRect.contains(bubbleRect.bottomRight), isTrue);
      expect(bubbleRect.contains(seatPoint(tester, 'STANDARD-D-E05')), isFalse);
      expect(renderer.camera.zoom, 1);
      expect(
        renderer.camera.transformFor(tester.getSize(map)).origin,
        initial.origin,
      );

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: seatPoint(tester, 'VIP-A-B02'));
      await mouse.moveTo(seatPoint(tester, 'VIP-A-B03'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('VIP-A-B03'), findsNothing);
      await mouse.removePointer();
      state.locate('VIP-A-B05');
      await tester.pump();
      expect(find.text('STANDARD-D-E05'), findsNothing);
      expect(find.text('VIP-A-B05'), findsOneWidget);

      final nextBubble = find.ancestor(
        of: find.text('VIP-A-B05'),
        matching: find.byType(FittedBox),
      );
      await wheel(tester, tester.getCenter(nextBubble), -180);
      await tester.pump();
      expect(renderer.camera.zoom, greaterThan(1));
      expect(renderer.locatedId.value, isNull);
      expect(find.text('VIP-A-B05'), findsNothing);

      state.locate('VIP-A-B02');
      await tester.pump();
      await tester.tap(history);
      await tester.pumpAndSettle();
      expect(find.text('Bạn chưa có vé nào'), findsOneWidget);
      expect(renderer.locatedId.value, isNull);
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      await enterArena(tester);
      expect(find.text('VIP-A-B02'), findsNothing);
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
      await launchAppArena(tester, repository: repository);
      await tester.tap(history);
      await tester.pumpAndSettle();
      expect(find.text('Bạn chưa có vé nào'), findsOneWidget);
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      await enterArena(tester);
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pumpAndSettle();
      await chooseOrbit(tester, quantity: 3);

      Future<void> openConfirmation() async {
        await tester.tap(find.text('Xem vé đã chọn'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tiếp tục đặt vé'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('confirm-booking')), findsOneWidget);
        expect(find.text('Tổng cộng 4.370.000\u00a0₫'), findsOneWidget);
      }

      await openConfirmation();
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      expect(find.text('04 vé đã chọn'), findsOneWidget);
      expect(stored, isNull);
      await openConfirmation();
      await tester.tap(find.byKey(const ValueKey('confirm-booking')));
      await tester.pumpAndSettle();
      expect(find.text('Đặt vé thành công'), findsOneWidget);
      expect(stored, isNotNull);
      await tester.tap(find.text('Mở vé điện tử'));
      await tester.pumpAndSettle();
      expect(find.text('01 / 04'), findsOneWidget);
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Về trang chủ'));
      await tester.pumpAndSettle();
      await enterArena(tester);
      expect(find.text('Chưa chọn vé'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await launchAppArena(tester, repository: repository);
      final renderer = painter(tester);
      final owned = renderer.selection.positionById('VIP-A-B02')!;
      final mockBooked = renderer.selection.positionById('VIP-A-A01')!;
      expect(renderer.selection.availabilityOf(owned), SeatAvailability.booked);
      expect(renderer.selection.isPurchased(owned.id), isTrue);
      expect(renderer.selection.isPurchased(mockBooked.id), isFalse);
      expect(renderer.selection.ownedQuantity(orbit), 3);
      final canvas = TestRecordingCanvas();
      renderer.paint(canvas, tester.getSize(map));
      final seatColors = <String, Set<int>>{};
      for (final call in canvas.invocations) {
        final invocation = call.invocation;
        if (invocation.memberName != #drawPath) continue;
        final bounds = (invocation.positionalArguments[0] as Path).getBounds();
        final paint = invocation.positionalArguments[1] as Paint;
        for (final seat in [owned, mockBooked]) {
          if ((bounds.center - seat.anchor).distance < 0.05) {
            (seatColors[seat.id] ??= {}).add(paint.color.toARGB32());
          }
        }
      }
      final bookedColor = StelliaPalette.booked.toARGB32();
      final ownedColor = StelliaPalette.owned.toARGB32();
      expect(seatColors[owned.id], containsAll([bookedColor, ownedColor]));
      expect(seatColors[mockBooked.id], contains(bookedColor));
      expect(seatColors[mockBooked.id], isNot(contains(ownedColor)));
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(find.text('Chưa chọn vé'), findsOneWidget);
      expectAnchored(tester, 'VIP-A-B02');
      expect(
        find.text('1.400.000\u00a0₫ · Đã đặt · Vé của bạn'),
        findsOneWidget,
      );
      await tester.longPressAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(
        find.text('1.400.000\u00a0₫ · Đã đặt · Vé của bạn'),
        findsOneWidget,
      );
      await tester.tap(history);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Orbit × 3 · Lunar × 1'));
      await tester.pumpAndSettle();
      expect(find.text('Orbit A'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Vé tiếp theo'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Xem vị trí ghế'));
      for (
        var frame = 0;
        frame < 20 &&
            (map.evaluate().isEmpty || painter(tester).locatedId.value == null);
        frame++
      ) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump();
      final located = painter(tester);
      expect(located.locatedId.value, 'VIP-A-B02');
      expect(located.camera.zoom, 1);
      expect(located.selection.selectedIds, isEmpty);
      expectAnchored(tester, 'VIP-A-B02');
      expect(
        find.text('1.400.000\u00a0₫ · Đã đặt · Vé của bạn'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Vé trước'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Xem khu vực đứng'));
      for (
        var frame = 0;
        frame < 20 &&
            (map.evaluate().isEmpty ||
                painter(tester).locatedId.value != orbit.id);
        frame++
      ) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump();
      expect(painter(tester).locatedId.value, orbit.id);
      expectAnchored(tester, orbit.id);
      expect(find.text('3 vé của bạn'), findsOneWidget);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Launches the venue with one map painter and an empty selection',
    (tester) async {
      await launch(tester);

      expect(find.text('Chọn vị trí'), findsOneWidget);
      expect(find.text('320 khách'), findsOneWidget);
      expect(find.text('Chưa chọn vé'), findsOneWidget);
      expect(find.text('0\u00a0₫'), findsOneWidget);
      expect(map, findsOneWidget);
    },
  );

  testWidgets(
    'Mounts the arena when Android delivers its first window metrics',
    (tester) async {
      await launch(tester, size: Size.zero);
      expect(tester.takeException(), isNull);
      expect(map, findsNothing);

      tester.view.physicalSize = const Size(392, 840);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(map, findsOneWidget);
      expect(find.text('320 khách'), findsOneWidget);
    },
  );

  testWidgets(
    'Responsive arena keeps the controls reachable with larger text',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(tester, size: const Size(320, 650));
      for (final size in [
        const Size(320, 568),
        const Size(360, 640),
        const Size(390, 844),
        const Size(403, 610),
        const Size(414, 864),
        const Size(320, 650),
        const Size(768, 1024),
        const Size(1024, 768),
        const Size(1440, 900),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size');
        if (map.evaluate().isEmpty) {
          await tester.scrollUntilVisible(map, 100);
          await tester.pumpAndSettle();
        }
        expect(map, findsOneWidget);
        expect(find.text('320 khách'), findsOneWidget);
        expect(
          tester.getSize(map).shortestSide,
          greaterThan(size.height < 600 ? 190 : 235),
          reason: '$size',
        );
      }
    },
  );

  testWidgets(
    'Portrait safe areas leave the whole legend visible above the cart',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 31, bottom: 26);
      addTearDown(tester.view.resetPadding);
      await launch(tester, size: const Size(393, 873));
      await chooseOrbit(tester);

      for (final (size, padding, category) in [
        (
          const Size(393, 873),
          const FakeViewPadding(top: 31, bottom: 26),
          'Tất cả',
        ),
        (
          const Size(393, 873),
          const FakeViewPadding(top: 31, bottom: 26),
          'VIP',
        ),
        (const Size(330, 711), const FakeViewPadding(), 'Khu đứng'),
      ]) {
        tester.view.padding = padding;
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(category));
        await tester.tap(find.text(category));
        await tester.pumpAndSettle();
        final legend = find.byType(ArenaLegend);
        await tester.scrollUntilVisible(legend, 65);
        await tester.ensureVisible(find.text('Bị khóa'));
        await tester.pumpAndSettle();
        expect(find.text('Bị khóa').hitTestable(), findsOneWidget);
        expect(
          tester.getBottomRight(map).dy,
          lessThan(tester.getTopLeft(legend).dy),
        );
      }
    },
  );

  testWidgets(
    'Rotation keeps the map, filter and picks in the landscape panel',
    (tester) async {
      await launch(tester);
      const id = 'VIP-A-B02';
      await tester.tapAt(seatPoint(tester, id));
      await chooseOrbit(tester);
      await tester.tap(find.text('VIP'));
      await tester.pumpAndSettle();
      final renderer = painter(tester);

      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(map, findsOneWidget);
      expect(painter(tester).selection, same(renderer.selection));
      expect(renderer.filter.value, SeatZone.vip);
      expect(renderer.selection.selectedIds, [id]);
      expect(find.byType(ArenaTicketPanel), findsOneWidget);
      expect(find.text('02 vé đã chọn'), findsOneWidget);
      final ticket = find.byKey(const ValueKey('panel-$id'));
      await tester.scrollUntilVisible(
        ticket,
        70,
        scrollable: find.descendant(
          of: find.byType(ArenaTicketPanel),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(ticket);
      await tester.pump();
      expect(renderer.locatedId.value, id);
      expectAnchored(tester, id);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(find.byType(ArenaTicketPanel), findsNothing);
      expect(renderer.filter.value, SeatZone.vip);
      expect(renderer.selection.selectedIds, [id]);
      expect(renderer.selection.quantityFor(orbit), 1);
      expect(find.text('Lunar · VIP'), findsOneWidget);
    },
  );

  testWidgets(
    'Short filtered Arena keeps navigation pinned while the legend scrolls',
    (tester) async {
      await launchAppArena(tester);
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      await tester.tap(find.text('VIP'));
      await tester.pumpAndSettle();
      expect(find.text('Cổng Lunar VIP'), findsOneWidget);
      await tester.dragFrom(const Offset(16, 390), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Bị khóa'));
      await tester.pumpAndSettle();
      expect(find.text('Bị khóa').hitTestable(), findsOneWidget);
      expect(find.byTooltip('Quay lại').hitTestable(), findsOneWidget);
      expect(history.hitTestable(), findsOneWidget);
      expect(find.text('Chưa chọn vé').hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'Taps toggle available seats, update totals, and ignore unavailable positions',
    (tester) async {
      await launch(tester);
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(find.text('01 vé đã chọn'), findsOneWidget);
      expect(find.text('1.400.000\u00a0₫'), findsOneWidget);

      await chooseOrbit(tester);
      await tester.pump();
      expect(find.text('02 vé đã chọn'), findsOneWidget);
      expect(find.text('2.390.000\u00a0₫'), findsOneWidget);

      await tester.tapAt(seatPoint(tester, 'VIP-A-A01')); // Booked.
      await tester.tapAt(seatPoint(tester, 'VIP-A-B06')); // Locked.
      await tester.tapAt(tester.getCenter(map)); // Empty center aisle.
      await tester.pump();
      expect(painter(tester).selection.selectedIds, ['VIP-A-B02']);
      expect(painter(tester).selection.quantityFor(orbit), 1);
      expect(find.text('2.390.000\u00a0₫'), findsOneWidget);

      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(find.text('01 vé đã chọn'), findsOneWidget);
      expect(find.text('990.000\u00a0₫'), findsOneWidget);
    },
  );

  testWidgets(
    'Pinch and pan avoid accidental taps, and animated reset preserves selection',
    (tester) async {
      await launch(tester);
      final camera = painter(tester).camera;
      final viewport = tester.getSize(map);
      final center = tester.getCenter(map);
      final fittedOrigin = camera.transformFor(viewport).origin;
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
      expect(find.text('1.400.000\u00a0₫'), findsOneWidget);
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
        offsetMoreOrLessEquals(fittedOrigin),
      );
      await tester.tapAt(seatPoint(tester, 'VIP-A-A01')); // Booked.
      await tester.tapAt(seatPoint(tester, 'VIP-A-B06')); // Locked.
      await tester.pump();
      expect(painter(tester).selection.selectedIds, ['VIP-A-B05']);
      expect(find.text('01 vé đã chọn'), findsOneWidget);
      expect(find.text('1.400.000\u00a0₫'), findsOneWidget);
    },
  );
}
