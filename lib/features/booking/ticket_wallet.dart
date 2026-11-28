import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/celestial_action.dart';
import '../../design/stellia_style.dart';
import '../event/event_art.dart' show StelliaStar;
import '../event/event_controls.dart';
import '../event/stellia_event.dart';
import '../seating/data/venue.dart';
import '../seating/seat_selection_controller.dart';
import 'booking.dart';
import 'floating_ticket.dart';
import 'ticket_format.dart';

class MyTicketsScreen extends StatelessWidget {
  const MyTicketsScreen({
    required this.selection,
    required this.onBook,
    required this.onOpen,
    super.key,
  });
  final SeatSelectionController selection;
  final VoidCallback onBook;
  final ValueChanged<Booking> onOpen;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: StelliaPalette.atmosphere),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(17, 5, 17, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EventHeader(onBack: () => Navigator.maybePop(context)),
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 14),
                    child: Text('Vé của tôi', style: StelliaType.title(46)),
                  ),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: selection,
                      builder: (context, _) {
                        if (selection.loading) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (selection.storageError case final String message) {
                          return Center(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(message, textAlign: TextAlign.center),
                                  TextButton(
                                    onPressed: selection.loadBookings,
                                    child: const Text('Thử lại'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final bookings = selection.bookings;
                        if (bookings.isEmpty) {
                          return _EmptyWallet(onBook: onBook);
                        }
                        final admissionCount = bookings.fold<int>(
                          0,
                          (total, booking) => total + booking.ticketCount,
                        );
                        return ListView.separated(
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: bookings.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return _CollectionSummary(
                                admissions: admissionCount,
                                bookings: bookings.length,
                              );
                            }
                            final booking = bookings[bookings.length - index];
                            return _BookingTile(
                              booking: booking,
                              onOpen: () => onOpen(booking),
                              animate: index == 1,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CollectionSummary extends StatelessWidget {
  const _CollectionSummary({required this.admissions, required this.bookings});

  final int admissions;
  final int bookings;

  @override
  Widget build(BuildContext context) => StelliaSurface(
    radius: 15,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 18,
        runSpacing: 5,
        children: [
          Text(
            '$admissions vé đã sở hữu',
            style: const TextStyle(
              color: StelliaPalette.pink,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          Text(
            '$bookings lượt đặt vé',
            style: const TextStyle(
              color: StelliaPalette.secondaryText,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyWallet extends StatelessWidget {
  const _EmptyWallet({required this.onBook});
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 365),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const RepaintBoundary(child: _CelestialGather(progress: 1)),
            Text(
              'Bạn chưa có vé nào',
              textAlign: TextAlign.center,
              style: StelliaType.title(36),
            ),
            const SizedBox(height: 9),
            const Text(
              'Những chiếc vé bạn đặt sẽ xuất hiện trong bộ sưu tập này.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: StelliaPalette.secondaryText,
                fontSize: 12,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 19),
            EventBookButton(onPressed: onBook),
          ],
        ),
      ),
    ),
  );
}

class _BookingTile extends StatelessWidget {
  const _BookingTile({
    required this.booking,
    required this.onOpen,
    required this.animate,
  });
  final Booking booking;
  final VoidCallback onOpen;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final counts = <SeatZone, int>{};
    for (final line in booking.tickets) {
      counts.update(
        line.zone,
        (count) => count + line.quantity,
        ifAbsent: () => line.quantity,
      );
    }
    return StelliaSurface(
      radius: 19,
      child: TextButton(
        key: ValueKey('wallet-${booking.id}'),
        onPressed: onOpen,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          foregroundColor: StelliaPalette.text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 560;
            final preview = FloatingTicketPreview(
              booking: booking,
              height: wide ? 207 : 181,
              animate: false,
            );
            final details = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(StelliaEvent.name, style: StelliaType.title(26)),
                const SizedBox(height: 5),
                Text(
                  '${booking.ticketCount} vé · ${formatBookingTime(booking.timestamp)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: StelliaPalette.secondaryText,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  counts.entries
                      .map((entry) => '${entry.key.nameOnMap} × ${entry.value}')
                      .join(' · '),
                  style: const TextStyle(
                    color: StelliaPalette.lavender,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mở vé điện tử',
                        style: TextStyle(
                          color: StelliaPalette.pink,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: StelliaPalette.pink,
                    ),
                  ],
                ),
              ],
            );
            final entry = wide
                ? Row(
                    children: [
                      Expanded(child: preview),
                      const SizedBox(width: 22),
                      Expanded(child: details),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [preview, const SizedBox(height: 6), details],
                  );
            return TweenAnimationBuilder<double>(
              duration: animate && !MediaQuery.disableAnimationsOf(context)
                  ? const Duration(milliseconds: 370)
                  : Duration.zero,
              tween: Tween(begin: 0, end: 1),
              curve: Curves.easeOutCubic,
              child: entry,
              builder: (context, value, child) => Transform.translate(
                offset: Offset(0, (1 - value) * 9),
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

class BookingSuccessScreen extends StatefulWidget {
  const BookingSuccessScreen({
    required this.booking,
    required this.onOpen,
    required this.onHome,
    super.key,
  });
  final Booking booking;
  final VoidCallback onOpen;
  final VoidCallback onHome;

  @override
  State<BookingSuccessScreen> createState() => _BookingSuccessScreenState();
}

class _BookingSuccessScreenState extends State<BookingSuccessScreen>
    with SingleTickerProviderStateMixin {
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 970),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _reveal.value = 1;
    } else if (!_started) {
      _reveal.forward();
    }
    _started = true;
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: StelliaPalette.atmosphere),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final wide = viewport.maxWidth >= 720;
            final short = viewport.maxHeight < 650;
            final artwork = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _reveal,
                  builder: (context, _) => _CelestialGather(
                    progress: _reveal.value,
                    height: short ? 62 : 79,
                  ),
                ),
                EventReveal(
                  progress: _reveal,
                  from: .23,
                  to: .78,
                  child: FloatingTicketPreview(
                    booking: widget.booking,
                    height: wide ? (short ? 244 : 325) : (short ? 198 : 298),
                  ),
                ),
              ],
            );
            final details = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EventReveal(
                  progress: _reveal,
                  from: .48,
                  to: .92,
                  child: Column(
                    children: [
                      const Text(
                        'Đặt vé thành công',
                        style: StelliaType.caption,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Hẹn gặp bạn giữa những vì sao',
                        style: StelliaType.title(short ? 34 : 45),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${widget.booking.ticketCount} vé đã được lưu vào bộ sưu tập của bạn.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: StelliaPalette.secondaryText,
                          fontSize: 12,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: short ? 13 : 19),
                CelestialAction(
                  label: 'Mở vé điện tử',
                  onPressed: widget.onOpen,
                ),
                TextButton(
                  onPressed: widget.onHome,
                  child: const Text('Về trang chủ'),
                ),
              ],
            );
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 5, 18, 14),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 950 : 490),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const EventHeader(),
                      SizedBox(
                        height: wide
                            ? ((viewport.maxHeight - 430) * .19).clamp(
                                4.0,
                                69.0,
                              )
                            : short
                            ? 4
                            : 25,
                      ),
                      if (wide)
                        Row(
                          children: [
                            Expanded(flex: 6, child: artwork),
                            const SizedBox(width: 26),
                            Expanded(flex: 5, child: details),
                          ],
                        )
                      else ...[
                        artwork,
                        const SizedBox(height: 12),
                        details,
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _CelestialGather extends StatelessWidget {
  const _CelestialGather({required this.progress, this.height = 113});
  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    final glow = Curves.easeOutCubic.transform(
      ((progress - .11) / .49).clamp(0, 1).toDouble(),
    );
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _GatherParticles(progress)),
          ),
          Center(
            child: Opacity(
              opacity: .34 + glow * .66,
              child: Transform.scale(
                scale: .48 + glow * .52,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [Color(0x807451A5), Color(0x007451A5)],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: StelliaStar(size: 39),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GatherParticles extends CustomPainter {
  const _GatherParticles(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint();
    final contraction = Curves.easeInOut.transform(
      progress.clamp(0, 1).toDouble(),
    );
    for (var i = 0; i < 31; i++) {
      final phase = i * 2.39996 - contraction * .8;
      final radius = (33 + (i * 23 % 104)) * (1 - contraction) + 18;
      final p =
          center +
          Offset(math.cos(phase) * radius, math.sin(phase) * radius * .34);
      paint.color = (i % 3 == 0 ? StelliaPalette.pink : StelliaPalette.lavender)
          .withValues(
            alpha: .18 + (i % 4) * .09 + math.sin(progress * math.pi) * .22,
          );
      canvas.drawCircle(p, .6 + (i % 5) * .2, paint);
    }
  }

  @override
  bool shouldRepaint(_GatherParticles oldDelegate) =>
      progress != oldDelegate.progress;
}
