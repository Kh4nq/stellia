import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/celestial_action.dart';
import '../../design/stellia_style.dart';
import '../../design/ticket_material.dart';
import '../event/event_art.dart' show StelliaStar;
import '../event/event_controls.dart';
import '../event/stellia_event.dart';
import '../seating/data/venue.dart';
import '../seating/seat_selection_controller.dart';
import 'booking.dart';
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
                        return ListView.separated(
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: bookings.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final booking =
                                bookings[bookings.length - 1 - index];
                            return _BookingTile(
                              booking: booking,
                              onOpen: () => onOpen(booking),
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
  const _BookingTile({required this.booking, required this.onOpen});
  final Booking booking;
  final VoidCallback onOpen;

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
        child: Row(
          children: [
            SizedBox(
              width: 78,
              child: _PassStack(zones: counts.keys, height: 100),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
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
                        .map(
                          (entry) => '${entry.key.nameOnMap} × ${entry.value}',
                        )
                        .join(' · '),
                    style: const TextStyle(
                      color: StelliaPalette.lavender,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            const Icon(
              Icons.chevron_right_rounded,
              color: StelliaPalette.lavender,
              size: 21,
            ),
          ],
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
    duration: const Duration(milliseconds: 1620),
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 5, 18, 14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const EventHeader(),
                  AnimatedBuilder(
                    animation: _reveal,
                    builder: (context, _) =>
                        _CelestialGather(progress: _reveal.value),
                  ),
                  EventReveal(
                    progress: _reveal,
                    from: .35,
                    to: .77,
                    child: Center(
                      child: SizedBox(
                        width: 139,
                        child: _PassStack(
                          zones: widget.booking.tickets
                              .map((line) => line.zone)
                              .toSet(),
                          height: 134,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  EventReveal(
                    progress: _reveal,
                    from: .54,
                    to: .92,
                    child: Column(
                      children: [
                        const Text(
                          'Đặt vé thành công',
                          style: StelliaType.caption,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 9),
                        Text(
                          'Hẹn gặp bạn giữa những vì sao',
                          style: StelliaType.title(43),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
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
                  const SizedBox(height: 19),
                  CelestialAction(
                    label: 'Mở vé điện tử',
                    onPressed: widget.onOpen,
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: widget.onHome,
                    child: const Text('Về trang chủ'),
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

class _PassStack extends StatelessWidget {
  const _PassStack({required this.zones, required this.height});
  final Iterable<SeatZone> zones;
  final double height;

  @override
  Widget build(BuildContext context) {
    final materials = zones.map(TicketMaterial.forZone).toList();
    return SizedBox(
      height: height,
      child: ExcludeSemantics(
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (var index = 0; index < materials.length; index++)
              Transform.translate(
                offset: Offset(
                  (materials.length - index - 1) * 8,
                  -(materials.length - index - 1) * 4,
                ),
                child: Transform.rotate(
                  angle: (materials.length - index - 1) * .14,
                  child: Container(
                    width: height * .55,
                    height: height * .84,
                    decoration: BoxDecoration(
                      gradient: materials[index].surface,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: materials[index].accent.withValues(alpha: .63),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x67040813),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: TicketArtwork(material: materials[index]),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CelestialGather extends StatelessWidget {
  const _CelestialGather({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    final glow = Curves.easeOutCubic.transform(
      ((progress - .11) / .49).clamp(0, 1).toDouble(),
    );
    return SizedBox(
      height: 127,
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
                    padding: EdgeInsets.all(24),
                    child: StelliaStar(size: 54),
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
