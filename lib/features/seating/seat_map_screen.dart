import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../booking/booking_repository.dart';
import '../booking/booking_screen.dart';
import 'arena_controls.dart';
import 'data/mock_venue.dart';
import 'data/venue.dart';
import 'map/interactive_seat_map.dart';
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
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: StelliaPalette.atmosphere),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Android can mount the Flutter view before its first window metrics.
            if (constraints.biggest.isEmpty) return const SizedBox.shrink();
            return constraints.maxWidth >= 670
                ? _landscape(constraints)
                : _portrait();
          },
        ),
      ),
    ),
  );

  Widget _filters() => ValueListenableBuilder<SeatZone?>(
    valueListenable: _filter,
    builder: (context, active, _) =>
        ArenaFilters(active: active, onChange: (zone) => _filter.value = zone),
  );

  Widget _arenaFrame({required Widget map}) => StelliaSurface(
    radius: 17,
    gradient: const RadialGradient(
      center: Alignment(0, -0.9),
      radius: 1.05,
      colors: [Color(0xFF292340), Color(0xFF16182D), Color(0xFF111427)],
      stops: [0, 0.52, 1],
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
            child: Row(
              children: [
                const Icon(
                  Icons.brightness_5_rounded,
                  size: 12,
                  color: StelliaPalette.lavender,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text('Stellia Arena', style: StelliaType.caption),
                ),
                ValueListenableBuilder<SeatZone?>(
                  valueListenable: _filter,
                  builder: (context, active, _) => Text(
                    active == null
                        ? '${mockVenue.positions.length} vị trí'
                        : '${_zoneCounts[active]} vị trí ${active.label}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: StelliaPalette.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          map,
        ],
      ),
    ),
  );

  Widget _map() =>
      InteractiveSeatMap(key: _mapKey, selection: _selection, filter: _filter);

  Widget _summary() => TicketSummary(selection: _selection, onExpand: _expand);

  Widget _portrait() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 5, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final naturalHeight =
                      math.max(0.0, constraints.maxWidth - 16) /
                      mockVenue.size.aspectRatio;
                  final mapHeight = (constraints.maxHeight - 251)
                      .clamp(math.min(naturalHeight, 285), naturalHeight)
                      .toDouble();
                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ArenaHeader(wide: false, onShowTickets: _showTickets),
                        const SizedBox(height: 13),
                        _filters(),
                        const SizedBox(height: 9),
                        _arenaFrame(
                          map: SizedBox(height: mapHeight, child: _map()),
                        ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(3, 9, 0, 13),
                          child: ArenaLegend(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            _summary(),
          ],
        ),
      ),
    ),
  );

  Widget _landscape(BoxConstraints constraints) {
    final compact = constraints.maxHeight < 500;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            compact ? 2 : 14,
            16,
            compact ? 6 : 15,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ArenaHeader(wide: true, onShowTickets: _showTickets),
              SizedBox(height: compact ? 4 : 14),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _filters(),
                          const SizedBox(height: 6),
                          Expanded(
                            child: _arenaFrame(map: Expanded(child: _map())),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: compact ? 258 : 295,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ArenaTicketPanel(
                              selection: _selection,
                              onLocate: _locate,
                              compact: compact,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _summary(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
