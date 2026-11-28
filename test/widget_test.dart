import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextButton, Tooltip;
import 'package:stellia/app.dart';
import 'package:stellia/design/stellia_style.dart';
import 'package:stellia/features/booking/booking.dart';
import 'package:stellia/features/booking/booking_repository.dart';
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';
import 'package:stellia/features/seating/map/interactive_seat_map.dart';
import 'package:stellia/features/seating/map/seat_info_bubble.dart';
import 'package:stellia/features/seating/map/seat_map_painter.dart';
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
    final world = mockVenue.positions
        .firstWhere((seat) => seat.id == id)
        .bounds
        .center;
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
    expect(seat.center, offsetMoreOrLessEquals(anchor));
    expect(visible.contains(body.topLeft), isTrue);
    expect(visible.contains(body.bottomRight), isTrue);
    expect(body.overlaps(seat), isFalse);
    final nearest = Offset(
      anchor.dx.clamp(body.left, body.right),
      anchor.dy.clamp(body.top, body.bottom),
    );
    expect((nearest - anchor).distance, lessThan(22));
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

  testWidgets('Desktop hover anchors to upper and lower seats', (tester) async {
    await launch(tester, size: const Size(1200, 720));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(5, 5));
    const upper = 'STANDING-A-A03';
    const lower = 'STANDARD-D-E05';
    for (final id in [upper, lower]) {
      await mouse.moveTo(seatPoint(tester, id));
      await tester.pump(const Duration(milliseconds: 450));
      expectAnchored(tester, id);
      expect(find.text(id), findsOneWidget);
    }
    await mouse.removePointer();
    await tester.pump();
    expect(bubble, findsNothing);
    await tester.tapAt(seatPoint(tester, upper), kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(painter(tester).selection.selectedIds, [upper]);
    expect(bubble, findsNothing);
    await tester.pump(const Duration(milliseconds: 450));
    expectAnchored(tester, upper);
    expect(find.text('990.000 ₫ · Đang chọn'), findsOneWidget);
  });

  testWidgets('Purchased STANDING-A-A03 hover stays by the standing section', (
    tester,
  ) async {
    const id = 'STANDING-A-A03';
    String? stored;
    final repository = BookingRepository(
      read: () async => stored,
      write: (value) async => stored = value,
    );
    await repository.save(
      Booking(
        id: 'standing-tooltip-review',
        timestamp: DateTime.utc(2026, 11, 28),
        tickets: [
          BookingTicket.fromPosition(
            mockVenue.positions.firstWhere((seat) => seat.id == id),
          ),
        ],
      ),
    );
    await launch(tester, repository: repository);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(5, 5));
    final target = seatPoint(tester, id);
    await mouse.moveTo(target);
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('990.000 ₫ · Đã đặt · Vé của bạn'), findsOneWidget);
    expect(
      (tester.getCenter(find.text(id)).dy - target.dy).abs(),
      lessThan(72),
    );
    expectAnchored(tester, id);
    await mouse.removePointer();
  });

  testWidgets('Touch taps inspect and toggle only available seats', (
    tester,
  ) async {
    await launch(tester, size: const Size(300, 490));
    const available = 'STANDARD-D-E05';
    final visible = Offset.zero & tester.view.physicalSize;
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    final viewportBottom = tester.getTopLeft(find.byType(TicketSummary)).dy;
    scroll.position.jumpTo(
      seatPoint(tester, available).dy - viewportBottom + 20,
    );
    await tester.pump();
    expect(visible.contains(seatPoint(tester, available)), isTrue);
    await tester.tapAt(seatPoint(tester, available));
    await tester.pump();
    expectAnchored(tester, available);
    final clippedCard = tester.getRect(card);
    expect(visible.contains(clippedCard.bottomRight), isTrue);
    expect(painter(tester).selection.selectedIds, [available]);
    expect(find.text('690.000 ₫ · Đang chọn'), findsOneWidget);

    await tester.tapAt(seatPoint(tester, available));
    await tester.pump();
    expectAnchored(tester, available);
    expect(find.text('690.000 ₫ · Còn trống'), findsOneWidget);
    expect(painter(tester).selection.selectedIds, isEmpty);

    const booked = 'VIP-A-A01';
    const locked = 'VIP-A-B06';
    for (final (id, status) in [(booked, 'Đã đặt'), (locked, 'Bị khóa')]) {
      await tester.tapAt(seatPoint(tester, id));
      await tester.pump();
      expectAnchored(tester, id);
      expect(find.text('1.400.000 ₫ · $status'), findsOneWidget);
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
      final panFrom = seatPoint(tester, id);
      await tester.tapAt(panFrom);
      await tester.pump();
      expectAnchored(tester, id);
      await tester.dragFrom(panFrom, const Offset(24, 26));
      await tester.pump();
      expect(bubble, findsNothing);
      expect(painter(tester).selection.selectedIds, [id]);

      final held = await tester.startGesture(panFrom);
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump();
      expectAnchored(tester, id);
      await held.moveBy(const Offset(1, 1));
      await held.up();
      await tester.pump();
      expectAnchored(tester, id);
      expect(painter(tester).selection.selectedIds, [id]);
      final left = await tester.startGesture(panFrom, pointer: 1);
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
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('STANDING-A-A02'), findsNothing);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tiếp tục đặt vé'), findsNothing);
      expect(painter(tester).camera.isAtFit(tester.getSize(map)), isTrue);
      expect(painter(tester).camera.zoom, lessThanOrEqualTo(1.3));
      expect(painter(tester).locatedId.value, 'STANDING-A-A02');
      expectAnchored(tester, 'STANDING-A-A02');
      expect(find.text('STANDING-A-A02'), findsOneWidget);
      expect(find.text('Orbit A · Khu đứng'), findsOneWidget);
      expect(find.text('990.000 ₫ · Đang chọn'), findsOneWidget);
      expect(painter(tester).selection.selectedIds, ['STANDING-A-A02']);
      expect(painter(tester).filter.value, SeatZone.vip);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('STANDING-A-A02'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 120));
      final fade = find.ancestor(
        of: find.text('STANDING-A-A02'),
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
      expect(find.text('STANDING-A-A02'), findsNothing);
    },
  );

  testWidgets(
    'Locator stays within the map, replaces its target and dismisses on interaction or navigation',
    (tester) async {
      await launch(tester);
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
      await tester.pageBack();
      await tester.pumpAndSettle();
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
      await launch(tester, repository: repository);
      await tester.tap(history);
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
      final renderer = painter(tester);
      final owned = renderer.selection.positionById('VIP-A-B02')!;
      final mockBooked = renderer.selection.positionById('VIP-A-A01')!;
      expect(renderer.selection.availabilityOf(owned), SeatAvailability.booked);
      expect(renderer.selection.isPurchased(owned.id), isTrue);
      expect(renderer.selection.isPurchased(mockBooked.id), isFalse);
      final canvas = TestRecordingCanvas();
      renderer.paint(canvas, tester.getSize(map));
      final seatColors = <RRect, Set<int>>{};
      for (final call in canvas.invocations) {
        final invocation = call.invocation;
        if (invocation.memberName != #drawRRect) continue;
        final bounds = invocation.positionalArguments[0] as RRect;
        final paint = invocation.positionalArguments[1] as Paint;
        (seatColors[bounds] ??= {}).add(paint.color.toARGB32());
      }
      final bookedColor = StelliaPalette.booked.toARGB32();
      final ownedColor = StelliaPalette.owned.toARGB32();
      final ownedBounds = owned.roundedBounds!;
      final mockBounds = mockBooked.roundedBounds!;
      expect(seatColors[ownedBounds], contains(bookedColor));
      expect(seatColors[mockBounds], contains(bookedColor));
      expect(seatColors[ownedBounds.inflate(1)], contains(ownedColor));
      expect(
        seatColors[mockBounds.inflate(1)] ?? {},
        isNot(contains(ownedColor)),
      );
      await tester.tapAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(find.text('Chưa chọn vị trí'), findsOneWidget);
      expectAnchored(tester, 'VIP-A-B02');
      expect(find.text('1.400.000 ₫ · Đã đặt · Vé của bạn'), findsOneWidget);
      await tester.longPressAt(seatPoint(tester, 'VIP-A-B02'));
      await tester.pump();
      expect(find.text('1.400.000 ₫ · Đã đặt · Vé của bạn'), findsOneWidget);
      await tester.tap(history);
      await tester.pumpAndSettle();
      final purchased = find.byKey(const ValueKey('purchased-VIP-A-B02'));
      expect(purchased, findsOneWidget);
      await tester.tap(purchased);
      for (
        var frame = 0;
        frame < 20 && renderer.locatedId.value == null;
        frame++
      ) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump();
      expect(renderer.locatedId.value, 'VIP-A-B02');
      expect(renderer.camera.zoom, 1);
      expect(renderer.selection.selectedIds, isEmpty);
      expectAnchored(tester, 'VIP-A-B02');
      expect(find.text('1.400.000 ₫ · Đã đặt · Vé của bạn'), findsOneWidget);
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
    'Mounts the arena when Android delivers its first window metrics',
    (tester) async {
      await launch(tester, size: Size.zero);
      expect(tester.takeException(), isNull);
      expect(map, findsNothing);

      tester.view.physicalSize = const Size(392, 840);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(map, findsOneWidget);
      expect(find.text('200 vị trí'), findsOneWidget);
    },
  );

  testWidgets(
    'Rotation keeps the map, filter and picks in the landscape panel',
    (tester) async {
      await launch(tester);
      const id = 'VIP-A-B02';
      await tester.tapAt(seatPoint(tester, id));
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
      expect(find.text('01 vé đã chọn'), findsOneWidget);
      final ticket = find.byKey(const ValueKey('panel-$id'));
      expect(ticket, findsOneWidget);
      await tester.ensureVisible(ticket);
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
      expect(find.text('60 vị trí VIP'), findsOneWidget);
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
        offsetMoreOrLessEquals(fittedOrigin),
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
