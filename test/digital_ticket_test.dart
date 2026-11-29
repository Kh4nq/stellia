import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:stellia/app.dart';
import 'package:stellia/design/celestial_action.dart';
import 'package:stellia/design/ticket_material.dart';
import 'package:stellia/features/booking/booking.dart';
import 'package:stellia/features/booking/booking_repository.dart';
import 'package:stellia/features/booking/booking_screen.dart';
import 'package:stellia/features/booking/digital_ticket.dart';
import 'package:stellia/features/booking/floating_ticket.dart';
import 'package:stellia/features/booking/ticket_face.dart';
import 'package:stellia/features/booking/ticket_format.dart';
import 'package:stellia/features/booking/ticket_motion.dart';
import 'package:stellia/features/booking/ticket_viewer.dart';
import 'package:stellia/features/booking/ticket_wallet.dart';
import 'package:stellia/features/seating/data/mock_venue.dart';
import 'package:stellia/features/seating/data/venue.dart';
import 'package:stellia/features/seating/seat_selection_controller.dart';

void main() {
  final booking = Booking(
    id: 'ST-COLLECTION',
    timestamp: DateTime.utc(2026, 11, 28),
    tickets: const [
      AdmissionTicket('ORBIT-A', 3, 990000),
      NumberedTicket('VIP-A-B02', SeatZone.vip, 1400000),
      NumberedTicket('STANDARD-B-C03', SeatZone.standard, 690000),
    ],
  );

  test(
    'One pass per admission with distinct reference, price and material',
    () {
      final tickets = DigitalTicket.issue(booking);
      expect(tickets, hasLength(5));
      expect(tickets.map((pass) => pass.id).toSet(), hasLength(5));
      expect(
        tickets.take(3).map((pass) => pass.targetId),
        List.filled(3, 'ORBIT-A'),
      );
      expect(tickets.take(3).map((pass) => pass.seatId), [null, null, null]);
      expect(tickets.take(3).map((pass) => pass.admissionOrdinal), [1, 2, 3]);
      expect(tickets.skip(3).map((pass) => pass.seatId), [
        'VIP-A-B02',
        'STANDARD-B-C03',
      ]);
      expect(
        tickets.map((pass) => pass.price).reduce((a, b) => a + b),
        booking.total,
      );
      expect(
        tickets.map((pass) => TicketMaterial.forZone(pass.zone)).toSet(),
        TicketMaterial.values.toSet(),
      );
      expect(
        tickets.map((pass) => pass.qrPayload),
        everyElement(startsWith('STELLIA-DEMO:1:stellia-20261219:')),
      );
      expect(
        DigitalTicket.issue(booking).map((pass) => pass.id),
        tickets.map((pass) => pass.id),
      );
    },
  );

  test('Historical pass payloads survive migration without issuing or consuming twice', () async {
    var stored = jsonEncode({
      'version': 1,
      'bookings': [
        {
          'id': 'ST-PAST',
          'timestamp': '2026-11-27T08:30:00Z',
          'total': 3090000,
          'tickets': [
            {
              'seatId': 'STANDING-A-A02',
              'category': 'standing',
              'price': 790000,
            },
            {'seatId': 'VIP-A-B02', 'category': 'vip', 'price': 1400000},
            {
              'seatId': 'STANDING-A-A03',
              'category': 'standing',
              'price': 900000,
            },
          ],
        },
      ],
    });
    final repository = BookingRepository(
      read: () async => stored,
      write: (source) async => stored = source,
    );
    final before = (await repository.load()).single;
    final passes = DigitalTicket.issue(before);
    expect(
      passes
          .where((pass) => pass.seatId == null)
          .map((pass) => pass.admissionOrdinal),
      [1, 2],
    );
    expect(passes.map((pass) => pass.price), [1400000, 790000, 900000]);
    final venue = mockVenue;
    await repository
        .save(booking, venue)
        .then<void>(
          (_) => fail('The same numbered seat cannot be bought twice'),
          onError: (Object error) => expect(error, isA<BookingConflict>()),
        );
    await repository.save(
      Booking(
        id: 'ST-NEW',
        timestamp: DateTime.utc(2026, 11, 28),
        tickets: const [AdmissionTicket('ORBIT-B', 1, 990000)],
      ),
      venue,
    );
    final after = (await repository.load()).first;
    expect(
      DigitalTicket.issue(after).map((pass) => pass.qrPayload),
      passes.map((pass) => pass.qrPayload),
    );
    final session = SeatSelectionController(venue, repository);
    await session.loadBookings();
    expect(session.ownedQuantity(venue.admissions.first), 2);
    expect(session.ownedQuantity(venue.admissions.last), 1);
    expect(session.isPurchased('VIP-A-B02'), isTrue);
    for (var i = 0; i < 3; i++) {
      DigitalTicket.issue(after);
    }
    expect(session.ownedQuantity(venue.admissions.first), 2);
    session.dispose();
  });

  final surface = find.byKey(const ValueKey('tilt-surface'));
  final perspective = find.byKey(const ValueKey('ticket-perspective'));
  final index = find.byKey(const ValueKey('ticket-index'));

  void display(WidgetTester tester, Size size, {bool reduce = false}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduce);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Future<void> act(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Widget viewer(ValueChanged<String> locate) => MaterialApp(
    theme: stelliaTheme,
    home: TicketViewer(
      booking: booking,
      sectionOf: (target) => mockVenue.byId[target]!.section,
      onLocate: locate,
    ),
  );

  test(
    'Decorative previews show actual materials and at most three admissions',
    () {
      final one = Booking(
        id: 'ST-SINGLE',
        timestamp: booking.timestamp,
        tickets: const [NumberedTicket('VIP-A-B03', SeatZone.vip, 1400000)],
      );
      final group = Booking(
        id: 'ST-GROUP',
        timestamp: booking.timestamp,
        tickets: const [AdmissionTicket('ORBIT-B', 80, 990000)],
      );
      expect(FloatingTicketPreview.materialsFor(one), [TicketMaterial.lunar]);
      expect(
        FloatingTicketPreview.materialsFor(group),
        List.filled(3, TicketMaterial.orbit),
      );
      expect(FloatingTicketPreview.materialsFor(booking), [
        TicketMaterial.orbit,
        TicketMaterial.lunar,
        TicketMaterial.star,
      ]);
    },
  );

  testWidgets(
    'Floating motion pauses for a hold, backgrounding and a covered route',
    (tester) async {
      display(tester, const Size(390, 844));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      final hold = ValueNotifier(false);
      addTearDown(hold.dispose);
      const probe = ValueKey('floating-probe');
      final card = find.byKey(probe, skipOffstage: false);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: Center(
            child: FloatingTicket(
              held: hold,
              accent: const Color(0xFFF0C4E7),
              child: const SizedBox(key: probe, width: 172, height: 199),
            ),
          ),
        ),
      );
      final base = tester.getTopLeft(card);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(tester.getTopLeft(card).dy, lessThan(base.dy));
      hold.value = true;
      final held = tester.getTopLeft(card);
      await tester.pump(const Duration(milliseconds: 850));
      expect(tester.getTopLeft(card), held);
      hold.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(tester.getTopLeft(card), isNot(held));
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      final parked = tester.getTopLeft(card);
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.getTopLeft(card), parked);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      unawaited(
        navigator.currentState!.push(
          PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (_, _, _) => const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final covered = tester.getTopLeft(card);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(card), covered);
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.getTopLeft(card), isNot(covered));
    },
  );

  testWidgets('Wallet calculates admissions across separate stored purchases', (
    tester,
  ) async {
    display(tester, const Size(360, 640), reduce: true);
    final second = Booking(
      id: 'ST-SECOND',
      timestamp: booking.timestamp.add(const Duration(hours: 2)),
      tickets: const [NumberedTicket('VIP-A-B03', SeatZone.vip, 1400000)],
    );
    final selection = SeatSelectionController(
      mockVenue,
      BookingRepository(
        read: () async => jsonEncode({
          'version': 2,
          'bookings': [booking.toJson(), second.toJson()],
        }),
        write: (_) async {},
      ),
    );
    addTearDown(selection.dispose);
    await selection.loadBookings();
    Booking? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: stelliaTheme,
        home: MyTicketsScreen(
          selection: selection,
          onBook: () {},
          onOpen: (booking) => opened = booking,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('6 vé đã sở hữu'), findsOneWidget);
    expect(find.text('2 lượt đặt vé'), findsOneWidget);
    await act(tester, find.byKey(const ValueKey('wallet-ST-SECOND')));
    expect(opened?.id, second.id);
    final prior = find.byKey(const ValueKey('wallet-ST-COLLECTION'));
    final action = find.descendant(
      of: prior,
      matching: find.text('Mở vé điện tử'),
    );
    await tester.scrollUntilVisible(action, 160);
    await tester.pumpAndSettle();
    await act(tester, action);
    expect(opened?.id, booking.id);
  });

  testWidgets(
    'Long checkout scrolls at large type while total and action stay reachable',
    (tester) async {
      display(tester, const Size(320, 568), reduce: true);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final selection = SeatSelectionController(
        mockVenue,
        BookingRepository(read: () async => null, write: (_) async {}),
      );
      addTearDown(selection.dispose);
      await selection.loadBookings();
      final visibleTickets = mockVenue.positions
          .where((seat) => seat.availability == SeatAvailability.available)
          .take(28)
          .toList();
      for (final seat in visibleTickets) {
        selection.toggle(seat.id);
      }
      expect(selection.setQuantity(mockVenue.admissions.first, 27), isTrue);
      await tester.pumpWidget(
        MaterialApp(
          theme: stelliaTheme,
          home: CheckoutScreen(selection: selection),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Tổng cộng ${formatPrice(selection.totalPrice)}'),
        findsOneWidget,
      );
      final confirm = find.byKey(const ValueKey('confirm-booking'));
      expect(confirm.hitTestable(), findsOneWidget);
      final checkout = find.byKey(const ValueKey('checkout-scroll'));
      final list = find.descendant(
        of: checkout,
        matching: find.byType(Scrollable),
      );
      final unitPrice = find.text('27 vé × 990.000\u00a0₫');
      await tester.scrollUntilVisible(unitPrice, 100, scrollable: list);
      await tester.pumpAndSettle();
      expect(unitPrice, findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(
          '${visibleTickets.last.id} · ${visibleTickets.last.zone.label}',
        ),
        120,
        scrollable: list,
      );
      await tester.pumpAndSettle();
      expect(confirm.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(formatPrice(448000000), '448.000.000\u00a0₫');
    },
  );

  test(
    'Motion calibrates, filters jitter, wraps angles and remaps landscape',
    () {
      final filter = TicketMotionFilter();
      expect(filter.add(0, 179, 0), Offset.zero);
      expect(filter.add(0, -179, 0)!.dy, closeTo(.00465, .001));
      expect(filter.add(double.nan, 0, 0), isNull);
      expect(filter.add(14, 21, 90), Offset.zero);
      expect(filter.add(52, 21, 90)!.dy, closeTo(-.0884, .001));
      for (var i = 0; i < 45; i++) {
        filter.add(80, 21, 90);
      }
      expect(filter.add(80, 21, 90)!.dy, closeTo(-.52, .001));
    },
  );

  testWidgets('Idle sway drives reflection, yields to drag and QR stays flat', (
    tester,
  ) async {
    display(tester, const Size(403, 610));
    await tester.pumpWidget(viewer((_) {}));
    await tester.pump();
    Offset pose() =>
        tester.widget<TicketFace>(find.byType(TicketFace)).pose.value;
    final initial = pose();
    await tester.pump(const Duration(milliseconds: 950));
    expect(pose(), isNot(initial));
    expect(find.byTooltip('Vé tiếp theo').hitTestable(), findsOneWidget);
    expect(find.text('Lật mặt vé').hitTestable(), findsOneWidget);
    expect(find.text('Xem khu vực đứng').hitTestable(), findsOneWidget);
    final gesture = await tester.startGesture(tester.getCenter(surface));
    await gesture.moveBy(const Offset(75, 0));
    await gesture.moveBy(const Offset(28, 12));
    await tester.pump();
    final held = pose();
    expect(held.dx, greaterThan(.45));
    await tester.pump(const Duration(milliseconds: 500));
    expect(pose(), held);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect((pose() - held).distance, inExclusiveRange(0, held.distance + .2));
    await act(tester, find.text('Lật mặt vé'));
    expect(pose(), Offset.zero);
    await tester.pump(const Duration(seconds: 2));
    expect(pose(), Offset.zero);
    expect(find.byType(DemoQr), findsOneWidget);
    final qrBounds = tester.getRect(find.byType(DemoQr));
    expect(qrBounds.bottom, lessThan(tester.getBottomRight(surface).dy));
    expect(qrBounds.bottom, lessThan(610));
  });

  testWidgets('Opt-in sensor samples drive the face and unsubscribe for QR', (
    tester,
  ) async {
    display(tester, const Size(414, 864));
    const name = 'stellia/ticket_motion';
    const codec = StandardMethodCodec();
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(const MethodChannel(name), (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(const MethodChannel(name), null),
    );
    Future<void> sample(double x, double y) async {
      await messenger.handlePlatformMessage(
        name,
        codec.encodeSuccessEnvelope([x, y, 0]),
        (_) {},
      );
      await tester.pump(const Duration(milliseconds: 38));
    }

    await tester.pumpWidget(viewer((_) {}));
    expect(calls, isEmpty);
    await tester.tap(find.byTooltip('Bật hiệu ứng chuyển động'));
    await tester.pump();
    expect(calls, ['listen']);
    await sample(0, 0);
    for (var i = 0; i < 12; i++) {
      await sample(32, 21);
    }
    Offset pose() =>
        tester.widget<TicketFace>(find.byType(TicketFace)).pose.value;
    expect(pose().dx, greaterThan(.25));
    final gesture = await tester.startGesture(tester.getCenter(surface));
    await gesture.moveBy(const Offset(-80, 25));
    await gesture.moveBy(const Offset(-30, 15));
    final direct = pose();
    await sample(38, 10);
    expect(direct.dx, isNegative);
    expect(pose(), direct);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(pose().dx, greaterThan(.25));
    await act(tester, find.text('Lật mặt vé'));
    expect(calls, ['listen', 'cancel']);
    expect(pose(), Offset.zero);
  });

  testWidgets(
    'Tilt, equilibrium, flip, browse and locator each have distinct controls',
    (tester) async {
      display(tester, const Size(414, 864));
      String? target;
      await tester.pumpWidget(viewer((value) => target = value));
      await tester.pumpAndSettle();
      final neutral = tester
          .widget<Transform>(perspective)
          .transform
          .storage
          .toList();
      final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await pointer.addPointer(location: tester.getCenter(surface));
      await pointer.moveTo(tester.getCenter(surface) + const Offset(-88, 42));
      await tester.pump();
      final tilted = tester
          .widget<Transform>(perspective)
          .transform
          .storage
          .toList();
      expect(tilted, isNot(neutral));
      expect(tester.widget<Text>(index).data, '01 / 05');
      await pointer.moveTo(const Offset(1, 1));
      await pointer.removePointer();
      await tester.pumpAndSettle();
      expect(tester.widget<Transform>(perspective).transform.storage, neutral);
      await act(tester, find.text('Lật mặt vé'));
      expect(find.text('Thông tin vé'), findsOneWidget);
      expect(
        tester.widget<DemoQr>(find.byType(DemoQr)).payload,
        DigitalTicket.issue(booking).first.qrPayload,
      );
      expect(tester.widget<Transform>(perspective).transform.storage, neutral);
      await act(tester, find.text('Xem khu vực đứng'));
      expect(target, 'ORBIT-A');
      await tester.drag(
        find.byKey(const ValueKey('ticket-browse-strip')),
        const Offset(-105, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(index).data, '02 / 05');
      expect(find.byType(DemoQr), findsNothing);
      expect(find.text('Vé 02'), findsOneWidget);
      for (var step = 0; step < 4; step++) {
        await act(tester, find.byTooltip('Vé tiếp theo'));
      }
      expect(tester.widget<Text>(index).data, '05 / 05');
      expect(find.text('STANDARD-B-C03'), findsOneWidget);
      await act(tester, find.text('Xem vị trí ghế'));
      expect(target, 'STANDARD-B-C03');
    },
  );

  testWidgets(
    'Reduced motion keeps a flat QR and accessible controls on constrained viewports',
    (tester) async {
      display(tester, const Size(320, 650), reduce: true);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(viewer((_) {}));
      await tester.pumpAndSettle();
      final start = tester
          .widget<Transform>(perspective)
          .transform
          .storage
          .toList();
      await tester.drag(surface, const Offset(61, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<Transform>(perspective).transform.storage, start);
      await act(tester, find.text('Lật mặt vé'));
      for (final size in [
        const Size(320, 568),
        const Size(320, 650),
        const Size(360, 640),
        const Size(403, 610),
        const Size(844, 390),
        const Size(768, 1024),
        const Size(1440, 900),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size');
        await tester.ensureVisible(find.text('Xem mặt trước'));
        await tester.pumpAndSettle();
        expect(find.text('Xem mặt trước').hitTestable(), findsOneWidget);
        expect(find.byType(DemoQr), findsOneWidget);
      }
    },
  );

  testWidgets('Narrow phones reserve space for the full tilted face', (
    tester,
  ) async {
    display(tester, const Size(320, 568));
    await tester.pumpWidget(viewer((_) {}));
    await tester.pumpAndSettle();
    final card = tester.getSize(perspective);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(surface));
    for (final corner in [
      tester.getTopLeft(surface),
      tester.getTopRight(surface),
      tester.getBottomLeft(surface),
      tester.getBottomRight(surface),
    ]) {
      await mouse.moveTo(Offset.lerp(tester.getCenter(surface), corner, .97)!);
      await tester.pump();
      final pose = tester.widget<Transform>(perspective).transform;
      final projected = MatrixUtils.transformRect(
        pose,
        Rect.fromCenter(
          center: Offset.zero,
          width: card.width,
          height: card.height,
        ),
      ).shift(tester.getCenter(surface));
      expect(projected.left, greaterThan(4));
      expect(projected.right, lessThan(316));
      expect(
        projected.top,
        greaterThan(tester.getBottomLeft(find.text('Vé điện tử')).dy),
      );
    }
    await mouse.removePointer();
  });

  testWidgets(
    'Checkout disables empty and duplicate confirmation and retains the cart on write failure',
    (tester) async {
      display(tester, const Size(403, 610), reduce: true);
      final write = Completer<void>();
      var saves = 0;
      final repository = BookingRepository(
        read: () async => null,
        write: (_) {
          saves++;
          return write.future;
        },
      );
      final selection = SeatSelectionController(mockVenue, repository);
      addTearDown(selection.dispose);
      unawaited(selection.loadBookings());
      await tester.pumpWidget(
        MaterialApp(
          theme: stelliaTheme,
          home: CheckoutScreen(selection: selection),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.byKey(const ValueKey('confirm-booking'));
      expect(tester.widget<CelestialAction>(action).onPressed, isNull);
      selection.setQuantity(mockVenue.admissions.first, 3);
      selection.toggle('VIP-A-B02');
      await tester.pumpAndSettle();
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(tester.widget<CelestialAction>(action).onPressed, isNull);
      await tester.tap(action);
      expect(saves, 1);
      write.completeError(StateError('storage failure'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Giỏ vé vẫn được giữ'), findsOneWidget);
      expect(find.text('Đặt vé thành công'), findsNothing);
      expect(selection.ticketCount, 4);
      expect(selection.totalPrice, 4370000);
      expect(selection.bookings, isEmpty);
    },
  );
}
