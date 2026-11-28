import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show CircularProgressIndicator, MaterialApp;
import 'package:stellia/app.dart';
import 'package:stellia/features/booking/booking_repository.dart';
import 'package:stellia/features/booking/ticket_wallet.dart';
import 'package:stellia/features/event/event_art.dart';
import 'package:stellia/features/event/event_home.dart';
import 'package:stellia/features/event/lineup_screen.dart';
import 'package:stellia/features/event/stellia_event.dart';
import 'package:stellia/features/seating/data/venue.dart';
import 'package:stellia/features/seating/map/seat_map_painter.dart';

void main() {
  final arena = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is SeatMapPainter,
  );
  final home = find.byType(EventHome);
  final name = find.byKey(const ValueKey('active-artist'));
  final launch = find.byType(LaunchArtwork);
  final book = find.text('Đặt vé ngay');

  BookingRepository emptyRepository() =>
      BookingRepository(read: () async => null, write: (_) async {});

  void setup(
    WidgetTester tester, {
    Size size = const Size(414, 864),
    bool reduce = true,
  }) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduce);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Future<void> activate(WidgetTester tester, Finder control) async {
    await tester.ensureVisible(control);
    await tester.pumpAndSettle();
    await tester.tap(control);
    await tester.pumpAndSettle();
  }

  SeatMapPainter renderer(WidgetTester tester) =>
      tester.widget<CustomPaint>(arena).painter! as SeatMapPainter;

  Offset aim(WidgetTester tester, String id) {
    final painter = renderer(tester);
    return tester.getTopLeft(arena) +
        painter.camera
            .transformFor(tester.getSize(arena))
            .worldToViewport(painter.venue.byId[id]!.anchor);
  }

  test(
    'The event instant, artists, venue and ticket prices are authoritative',
    () {
      expect(StelliaEvent.startsAt, DateTime.utc(2026, 12, 19, 12));
      expect(StelliaEvent.timeZone, 'Asia/Ho_Chi_Minh');
      expect(StelliaEvent.dateLabel, '19.12.2026');
      expect(StelliaEvent.weekdayLabel, 'Thứ Bảy');
      expect(StelliaEvent.timeLabel, '19:00');
      expect(StelliaEvent.offsetLabel, 'UTC+07:00');
      expect(StelliaEvent.venue, 'Stellia Arena');
      expect(StelliaEvent.city, 'TP. Hồ Chí Minh');
      expect(StelliaEvent.capacity, 320);
      expect(StelliaEvent.categories.map((zone) => zone.price), [
        990000,
        1400000,
        690000,
      ]);
      expect(StelliaEvent.startingPrice, 690000);
      expect(StelliaEvent.lineup.map((artist) => artist.displayName), [
        'Quang Hùng MasterD',
        'Dương Domic',
        'CONGB',
        'Captain Boy',
      ]);
    },
  );

  testWidgets(
    'Launch reveals Home once and a booking action is already usable',
    (tester) async {
      setup(tester, reduce: false, size: const Size(430, 900));
      await tester.pumpWidget(StelliaApp(bookingRepository: emptyRepository()));
      expect(launch, findsOneWidget);
      expect(home, findsOneWidget);
      final launchWordmark = find.descendant(
        of: launch,
        matching: find.text(StelliaEvent.brand),
      );
      expect(
        DefaultTextStyle.of(tester.element(launchWordmark)).style.decoration,
        isNot(TextDecoration.underline),
      );
      await tester.pump(const Duration(milliseconds: 800));
      await tester.ensureVisible(book);
      await tester.tap(book);
      await tester.pumpAndSettle();
      expect(arena, findsOneWidget);
      await activate(tester, find.byTooltip('Quay lại'));
      expect(home, findsOneWidget);
      expect(launch, findsNothing);
      tester.view.physicalSize = const Size(895, 430);
      await tester.pumpAndSettle();
      expect(launch, findsNothing);
    },
  );

  testWidgets(
    'Reduced motion skips the launch artwork and keeps all four artist entries',
    (tester) async {
      setup(tester);
      await tester.pumpWidget(StelliaApp(bookingRepository: emptyRepository()));
      await tester.pumpAndSettle();
      expect(launch, findsNothing);
      expect(home, findsOneWidget);
      expect(find.textContaining('19:00'), findsOneWidget);
      for (final artist in StelliaEvent.lineup) {
        expect(find.byKey(ValueKey('preview-${artist.name}')), findsOneWidget);
      }
    },
  );

  testWidgets(
    'Home deep links to the fourth artist and Lineup swipes, pages and opens Arena',
    (tester) async {
      setup(tester, reduce: false);
      await tester.pumpWidget(StelliaApp(bookingRepository: emptyRepository()));
      await tester.pumpAndSettle();
      await activate(tester, find.byKey(const ValueKey('preview-captainBoy')));
      expect(find.byType(LineupScreen), findsOneWidget);
      expect(tester.widget<Text>(name).data, 'Captain Boy');
      await activate(tester, find.byTooltip('Nghệ sĩ trước'));
      expect(tester.widget<Text>(name).data, 'CONGB');
      await tester.drag(
        find.byKey(const ValueKey('artist-carousel')),
        const Offset(260, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(name).data, 'Dương Domic');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(name).data, 'Quang Hùng MasterD');
      for (final size in [
        const Size(923, 420),
        const Size(1440, 900),
        const Size(414, 864),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.widget<Text>(name).data, 'Quang Hùng MasterD');
      }
      await activate(tester, book);
      expect(arena, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(name).data, 'Quang Hùng MasterD');
      await activate(tester, find.byTooltip('Quay lại'));
      expect(home, findsOneWidget);
    },
  );

  testWidgets(
    'The same cart and filter survive Home, Lineup and category routes',
    (tester) async {
      setup(tester);
      await tester.pumpWidget(StelliaApp(bookingRepository: emptyRepository()));
      await tester.pumpAndSettle();
      await activate(tester, book);
      final session = renderer(tester).selection;
      const seatId = 'VIP-A-B02';
      await tester.tapAt(aim(tester, seatId));
      await tester.pumpAndSettle();
      await tester.tapAt(aim(tester, 'ORBIT-A'));
      await tester.pumpAndSettle();
      await activate(tester, find.byTooltip('Tăng số vé'));
      await activate(tester, find.byTooltip('Tăng số vé'));
      await activate(tester, find.text('Lưu số lượng'));
      expect(session.selectedIds, [seatId]);
      expect(session.ticketCount, 3);
      expect(session.totalPrice, 3380000);

      await activate(tester, find.text('VIP'));
      await activate(tester, find.byTooltip('Quay lại'));
      await activate(tester, find.text('Khám phá dàn nghệ sĩ'));
      await activate(tester, book);
      expect(renderer(tester).selection, same(session));
      expect(renderer(tester).filter.value, SeatZone.vip);
      expect(find.text('03 vé đã chọn'), findsOneWidget);
      await activate(tester, find.byTooltip('Quay lại'));
      await activate(tester, find.byTooltip('Quay lại'));
      await activate(tester, find.byKey(const ValueKey('explore-standard')));
      expect(arena, findsOneWidget);
      expect(renderer(tester).selection, same(session));
      expect(renderer(tester).filter.value, SeatZone.standard);
      expect(session.totalPrice, 3380000);
      expect(session.remaining(session.venue.admissions.first), 74);
    },
  );

  for (final target in ['VIP-A-B02', 'ORBIT-B']) {
    testWidgets(
      'My Tickets waits for restoration and locates $target from Home',
      (tester) async {
        setup(tester);
        final restore = Completer<String?>();
        final repository = BookingRepository(
          read: () => restore.future,
          write: (_) async {},
        );
        await tester.pumpWidget(StelliaApp(bookingRepository: repository));
        await tester.tap(find.text('Vé của tôi'));
        await tester.pump();
        expect(find.byType(MyTicketsScreen), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        restore.complete(
          jsonEncode({
            'version': 1,
            'bookings': [
              {
                'id': 'ST-PREVIOUS',
                'timestamp': '2026-11-28T10:00:00Z',
                'total': 2390000,
                'tickets': [
                  {'seatId': 'VIP-A-B02', 'category': 'vip', 'price': 1400000},
                  {
                    'seatId': 'STANDING-B-A01',
                    'category': 'standing',
                    'price': 990000,
                  },
                ],
              },
            ],
          }),
        );
        await tester.pumpAndSettle();
        expect(find.text('Lunar × 1 · Orbit × 1'), findsOneWidget);
        await activate(
          tester,
          find.byKey(const ValueKey('wallet-ST-PREVIOUS')),
        );
        expect(find.text('VIP-A-B02'), findsOneWidget);
        if (target == 'ORBIT-B') {
          await activate(tester, find.byTooltip('Vé tiếp theo'));
        }
        await tester.tap(
          find.text(
            target == 'ORBIT-B' ? 'Xem khu vực đứng' : 'Xem vị trí ghế',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 450));
        expect(arena, findsOneWidget);
        expect(renderer(tester).locatedId.value, target);
        expect(renderer(tester).selection.isPurchased('VIP-A-B02'), isTrue);
        expect(
          renderer(tester).selection
              .ownedQuantity(renderer(tester).venue.admissions.last),
          1,
        );
        expect(renderer(tester).selection.ticketCount, 0);
        await tester.pumpAndSettle();
        await activate(tester, find.byTooltip('Quay lại'));
        expect(
          find.text(target == 'ORBIT-B' ? '02 / 02' : '01 / 02'),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets(
    'Home and Lineup controls stay reachable on compact, tablet and wide layouts',
    (tester) async {
      setup(tester, size: const Size(320, 650));
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(StelliaApp(bookingRepository: emptyRepository()));
      await tester.pumpAndSettle();
      for (final size in [
        const Size(320, 650),
        const Size(844, 390),
        const Size(768, 1024),
        const Size(1440, 900),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size');
        await activate(tester, find.text('Khám phá dàn nghệ sĩ'));
        await tester.ensureVisible(book);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size');
        expect(book.hitTestable(), findsOneWidget);
        await activate(tester, find.byTooltip('Quay lại'));
      }
    },
  );

  testWidgets(
    'An unavailable artwork falls back to the original Stellia mark',
    (tester) async {
      setup(tester);
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _MissingEventArtwork(),
          child: const MaterialApp(
            home: Center(
              child: SizedBox(
                width: 80,
                height: 90,
                child: ArtistArtwork(artist: LineupArtist.congb),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(StelliaStar), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _MissingEventArtwork extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => key.startsWith('assets/event/')
      ? Future.error(StateError('Artwork unavailable'))
      : rootBundle.load(key);
}
