import 'package:material_ui/material_ui.dart';

import '../../design/celestial_action.dart';
import '../../design/stellia_style.dart';
import '../../design/ticket_material.dart';
import '../event/event_art.dart' show StelliaStar;
import '../event/event_controls.dart';
import '../event/stellia_event.dart';
import '../seating/seat_selection_controller.dart';
import 'booking.dart';
import 'ticket_format.dart';

Future<Booking?> showBookingConfirmation(
  BuildContext context,
  SeatSelectionController selection,
) => Navigator.of(context).push<Booking>(
  MaterialPageRoute(
    settings: const RouteSettings(name: '/checkout'),
    builder: (_) => CheckoutScreen(selection: selection),
  ),
);

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({required this.selection, super.key});
  final SeatSelectionController selection;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    if (_busy || widget.selection.ticketCount == 0) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final booking = await widget.selection.bookSelected();
      if (mounted) Navigator.pop(context, booking);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is BookingConflict
            ? 'Số vé còn lại đã thay đổi. Hãy kiểm tra lại giỏ vé.'
            : 'Không thể lưu vé. Giỏ vé vẫn được giữ, vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: StelliaPalette.atmosphere),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 940),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 5, 16, 9),
                child: ListenableBuilder(
                  listenable: widget.selection,
                  builder: (context, _) {
                    final selection = widget.selection;
                    final lines = selection.pendingTickets.toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        EventHeader(
                          onBack: _busy
                              ? null
                              : () => Navigator.maybePop(context),
                        ),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, viewport) {
                              final wide = viewport.maxWidth >= 720;
                              final footer = _summary(selection, lines.isEmpty);
                              final order = CustomScrollView(
                                key: const ValueKey('checkout-scroll'),
                                primary: false,
                                slivers: [
                                  if (!wide)
                                    const SliverToBoxAdapter(
                                      child: _OrderHeading(),
                                    ),
                                  const SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        top: 12,
                                        bottom: 6,
                                      ),
                                      child: _OrderTitle(),
                                    ),
                                  ),
                                  if (lines.isEmpty)
                                    const SliverToBoxAdapter(
                                      child: Text('Giỏ vé đang trống.'),
                                    ),
                                  SliverList.builder(
                                    itemCount: lines.length,
                                    itemBuilder: (context, index) {
                                      final line = lines[index];
                                      return _OrderLine(
                                        line: line,
                                        section: selection.sectionOf(
                                          line.targetId,
                                        ),
                                      );
                                    },
                                  ),
                                  if (lines.isNotEmpty)
                                    SliverToBoxAdapter(
                                      child: _Benefits(lines: lines),
                                    ),
                                  const SliverToBoxAdapter(
                                    child: SizedBox(height: 12),
                                  ),
                                ],
                              );
                              if (!wide) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(child: order),
                                    footer,
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const Expanded(
                                          child: SingleChildScrollView(
                                            child: _OrderHeading(),
                                          ),
                                        ),
                                        footer,
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 26),
                                  Expanded(flex: 6, child: order),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _summary(SeatSelectionController selection, bool empty) =>
      StelliaSurface(
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 9, 13, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 10,
                runSpacing: 4,
                children: [
                  Text(
                    '${selection.ticketCount} vé',
                    style: const TextStyle(
                      color: StelliaPalette.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    'Tổng cộng ${formatPrice(selection.totalPrice)}',
                    style: const TextStyle(
                      color: StelliaPalette.pink,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              const Text(
                'Đặt vé mô phỏng cho đồ án · Không thanh toán thật.',
                style: TextStyle(
                  color: StelliaPalette.secondaryText,
                  fontSize: 10,
                ),
              ),
              if (_error case final String error)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    error,
                    style: const TextStyle(
                      color: StelliaPalette.pink,
                      fontSize: 11,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              CelestialAction(
                key: const ValueKey('confirm-booking'),
                label: _busy ? 'Đang lưu…' : 'Xác nhận đặt vé',
                onPressed: _busy || !selection.ready || empty ? null : _confirm,
                icon: Icons.confirmation_number_outlined,
              ),
            ],
          ),
        ),
      );
}

class _OrderHeading extends StatelessWidget {
  const _OrderHeading();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 3, bottom: 12),
        child: Text('Xác nhận đặt vé', style: StelliaType.title(39)),
      ),
      const _EventOrderHeader(),
    ],
  );
}

class _OrderTitle extends StatelessWidget {
  const _OrderTitle();

  @override
  Widget build(BuildContext context) =>
      Text('Vé đã chọn', style: StelliaType.title(29));
}

class _EventOrderHeader extends StatelessWidget {
  const _EventOrderHeader();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(17),
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/event/among-the-stars.webp',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -.09),
            excludeFromSemantics: true,
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xF30D1020),
                  Color(0xDD0D1020),
                  Color(0x430D1020),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(StelliaEvent.tagline, style: StelliaType.caption),
              const SizedBox(height: 7),
              Text(StelliaEvent.name, style: StelliaType.title(30)),
              const SizedBox(height: 9),
              Text(
                '${StelliaEvent.weekdayLabel} · ${StelliaEvent.dateLabel} · ${StelliaEvent.timeLabel} ${StelliaEvent.offsetLabel}',
                style: const TextStyle(fontSize: 10.5),
              ),
              const SizedBox(height: 4),
              const Text(
                '${StelliaEvent.venue} · ${StelliaEvent.city}',
                style: TextStyle(
                  fontSize: 10.5,
                  color: StelliaPalette.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OrderLine extends StatelessWidget {
  const _OrderLine({required this.line, required this.section});
  final BookingTicket line;
  final String section;

  @override
  Widget build(BuildContext context) {
    final material = TicketMaterial.forZone(line.zone);
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: StelliaPalette.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: material.surface,
                borderRadius: BorderRadius.circular(7),
              ),
              child: StelliaStar(size: 13, color: material.accent),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 7,
                    runSpacing: 2,
                    children: [
                      Text(
                        line is AdmissionTicket
                            ? 'Khu đứng tự do'
                            : '${line.targetId} · ${line.zone.label}',
                        style: _lineCaption,
                      ),
                      if (line is AdmissionTicket)
                        Text(
                          '${line.quantity} vé × ${formatPrice(line.price)}',
                          style: _lineCaption,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 74),
              child: Text(
                formatPrice(line.subtotal),
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: material.accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _lineCaption = TextStyle(
    fontSize: 10.5,
    color: StelliaPalette.secondaryText,
  );
}

class _Benefits extends StatelessWidget {
  const _Benefits({required this.lines});
  final List<BookingTicket> lines;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: const Text('Quyền lợi theo hạng vé', style: TextStyle(fontSize: 12)),
    tilePadding: EdgeInsets.zero,
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final category in {for (final line in lines) line.zone}) ...[
        StelliaSurface(
          radius: 12,
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.nameOnMap,
                  style: StelliaType.caption.copyWith(
                    color: TicketMaterial.forZone(category).accent,
                  ),
                ),
                const SizedBox(height: 6),
                for (final benefit in category.benefits)
                  Text(
                    '•  $benefit',
                    style: const TextStyle(
                      color: StelliaPalette.secondaryText,
                      fontSize: 11,
                      height: 1.6,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 11),
      ],
    ],
  );
}
