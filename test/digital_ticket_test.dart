import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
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
import 'package:stellia/features/booking/ticket_face.dart';
import 'package:stellia/features/booking/ticket_viewer.dart';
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
        const Size(320, 650),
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
