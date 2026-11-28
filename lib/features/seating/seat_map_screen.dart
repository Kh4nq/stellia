import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../booking/booking_repository.dart';
import '../booking/booking_screen.dart';
import 'data/mock_venue.dart';
import 'data/venue.dart';
import 'map/interactive_seat_map.dart';
import 'map/seat_map_painter.dart';
import 'seat_selection_controller.dart';
import 'ticket_sheet.dart';

class SeatMapScreen extends StatefulWidget {
  const SeatMapScreen({this.bookingRepository, super.key});

  final BookingRepository? bookingRepository;

  @override
  State<SeatMapScreen> createState() => _SeatMapScreenState();
}

class _SeatMapScreenState extends State<SeatMapScreen> {
  late final _selection = SeatSelectionController(
    mockVenue,
    widget.bookingRepository ?? BookingRepository.local(),
  );
  final _filter = ValueNotifier<SeatZone?>(null);
  final _mapKey = GlobalKey<InteractiveSeatMapState>();
  final _zoneCounts = {
    for (final zone in SeatZone.values)
      zone: mockVenue.positions
          .where((position) => position.zone == zone)
          .length,
  };
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    unawaited(_selection.loadBookings());
  }

  Future<void> _locate(String seatId) async {
    final map = _mapKey.currentState;
    if (map == null) return;
    await Scrollable.ensureVisible(
      map.context,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      duration: const Duration(milliseconds: 220),
    );
    if (mounted && map.mounted) map.locate(seatId);
  }

  Future<void> _showTickets() async {
    if (!_selection.ready) return;
    _mapKey.currentState?.dismissInformation();
    final route = MaterialPageRoute<String>(
      builder: (context) => MyTicketsScreen(selection: _selection),
    );
    final seatId = await Navigator.of(context).push(route);
    if (seatId == null) return;
    await route.completed;
    if (mounted) await _locate(seatId);
  }

  Future<void> _expand() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    _mapKey.currentState?.dismissInformation();
    try {
      final action = await showTicketSheet(context, _selection);
      if (!mounted || action == null) return;
      if (action.seatId case final String seatId) {
        await _locate(seatId);
        return;
      }
      if (action.checkout) {
        final booking = await showBookingConfirmation(context, _selection);
        if (!mounted || booking == null) return;
        final showHistory = await showBookingSuccess(context, booking);
        if (mounted && showHistory == true) await _showTickets();
      }
    } finally {
      _sheetOpen = false;
    }
  }

  @override
  void dispose() {
    _selection.dispose();
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subtitleStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: SeatMapColors.secondaryText);
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Chọn vị trí',
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 34,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _showTickets,
                              child: const Text('Vé của tôi'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ValueListenableBuilder<SeatZone?>(
                          valueListenable: _filter,
                          builder: (context, active, _) => Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Stellia Arena',
                                      style: subtitleStyle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    flex: 2,
                                    child: Text(
                                      active == null
                                          ? '${mockVenue.positions.length} vị trí'
                                          : '${_zoneCounts[active]} vị trí ${active.label}',
                                      style: subtitleStyle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                spacing: 8,
                                children: [
                                  for (final zone in [null, ...SeatZone.values])
                                    Expanded(
                                      child: _ZoneLabel(
                                        zone?.label ?? 'Tất cả',
                                        active: active == zone,
                                        onTap: () => _filter.value = zone,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        InteractiveSeatMap(
                          key: _mapKey,
                          selection: _selection,
                          filter: _filter,
                        ),
                        const SizedBox(height: 9),
                        const Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            _LegendItem('Còn trống', SeatMapColors.lavender),
                            _LegendItem('Đang chọn', SeatMapColors.pink),
                            _LegendItem('Đã đặt', SeatMapColors.booked),
                            _LegendItem('Bị khóa', SeatMapColors.locked),
                            _LegendItem(
                              'Vé của tôi',
                              SeatMapColors.booked,
                              outline: SeatMapColors.owned,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  TicketSummary(selection: _selection, onExpand: _expand),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoneLabel extends StatelessWidget {
  const _ZoneLabel(this.label, {required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      side: BorderSide(
        color: active ? SeatMapColors.lavender : SeatMapColors.border,
      ),
      borderRadius: BorderRadius.circular(24),
    );
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? SeatMapColors.lavender : SeatMapColors.panel,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: active ? const Color(0xFF16182B) : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.label, this.color, {this.outline});

  final String label;
  final Color color;
  final Color? outline;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          border: outline == null
              ? null
              : Border.all(color: outline!, width: 1.5),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          color: SeatMapColors.secondaryText,
        ),
      ),
    ],
  );
}
