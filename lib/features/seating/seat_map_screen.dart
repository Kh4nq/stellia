import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../booking/booking.dart';
import '../booking/booking_screen.dart';
import '../event/stellia_event.dart';
import 'admission_editor.dart';
import 'arena_controls.dart';
import 'category_info.dart';
import 'data/venue.dart';
import 'map/interactive_seat_map.dart';
import 'seat_selection_controller.dart';
import 'ticket_sheet.dart';

class ArenaExit {
  const ArenaExit.wallet() : booking = null;
  const ArenaExit.booked(Booking this.booking);
  final Booking? booking;
}

class SeatMapScreen extends StatefulWidget {
  const SeatMapScreen({
    required this.selection,
    required this.filter,
    this.initialTarget,
    this.showBack = false,
    super.key,
  });

  final SeatSelectionController selection;
  final ValueNotifier<SeatZone?> filter;
  final String? initialTarget;
  final bool showBack;

  @override
  State<SeatMapScreen> createState() => _SeatMapScreenState();
}

class _SeatMapScreenState extends State<SeatMapScreen> {
  SeatSelectionController get _selection => widget.selection;
  ValueNotifier<SeatZone?> get _filter => widget.filter;
  final _mapKey = GlobalKey<InteractiveSeatMapState>();
  final _portraitScroll = ScrollController();
  Animation<double>? _entryTransition;
  bool _handledInitialTarget = false;
  bool _sheetOpen = false;
  bool _editorOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.initialTarget == null || _handledInitialTarget) return;
    _entryTransition?.removeStatusListener(_onEntry);
    _entryTransition = ModalRoute.of(context)?.animation;
    if (_entryTransition?.isCompleted ?? true) {
      _onEntry(AnimationStatus.completed);
    } else {
      _entryTransition!.addStatusListener(_onEntry);
    }
  }

  void _onEntry(AnimationStatus status) {
    if (status != AnimationStatus.completed || _handledInitialTarget) return;
    _handledInitialTarget = true;
    _entryTransition?.removeStatusListener(_onEntry);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_locate(widget.initialTarget!));
    });
  }

  Future<void> _locate(String seatId) async {
    if (_mapKey.currentState == null && _portraitScroll.hasClients) {
      _portraitScroll.jumpTo(_portraitScroll.position.maxScrollExtent);
      await WidgetsBinding.instance.endOfFrame;
    }
    final map = _mapKey.currentState;
    if (!mounted || map == null) return;
    await Scrollable.ensureVisible(
      map.context,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      duration: const Duration(milliseconds: 220),
    );
    if (mounted && map.mounted) map.locate(seatId);
  }

  void _showTickets() {
    if (!_selection.ready) return;
    _mapKey.currentState?.dismissInformation();
    Navigator.pop(context, const ArenaExit.wallet());
  }

  Future<void> _editAdmission(AdmissionZone zone) async {
    if (_editorOpen || !_selection.canEdit(zone)) return;
    _editorOpen = true;
    _mapKey.currentState?.dismissInformation();
    try {
      await showAdmissionEditor(context, _selection, zone);
    } finally {
      _editorOpen = false;
    }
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
        Navigator.pop(context, ArenaExit.booked(booking));
      }
    } finally {
      _sheetOpen = false;
    }
  }

  @override
  void dispose() {
    _entryTransition?.removeStatusListener(_onEntry);
    _portraitScroll.dispose();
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
            final sidePanel =
                constraints.maxHeight >= 285 &&
                (constraints.maxWidth >= 860 ||
                    constraints.maxWidth >= 670 &&
                        constraints.maxWidth > constraints.maxHeight);
            return sidePanel
                ? _landscape(constraints)
                : _portrait(height: constraints.maxHeight);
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

  Widget _category({required bool expanded}) =>
      ValueListenableBuilder<SeatZone?>(
        valueListenable: _filter,
        builder: (context, active, _) => CategoryInfo(
          selection: _selection,
          category: active,
          expanded: expanded,
        ),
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
                  child: Text(StelliaEvent.venue, style: StelliaType.caption),
                ),
                Text(
                  '${_selection.venue.capacity} khách',
                  style: const TextStyle(
                    fontSize: 10,
                    color: StelliaPalette.secondaryText,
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

  Widget _map() => InteractiveSeatMap(
    key: _mapKey,
    selection: _selection,
    filter: _filter,
    onEditAdmission: _editAdmission,
  );

  Widget _summary() => TicketSummary(selection: _selection, onExpand: _expand);

  Widget _header({
    required bool wide,
    bool compact = false,
    bool navigationOnly = false,
  }) => ArenaHeader(
    wide: wide,
    compact: compact,
    navigationOnly: navigationOnly,
    onShowTickets: _showTickets,
    onBack: widget.showBack ? () => Navigator.maybePop(context) : null,
  );

  Widget _portrait({required double height}) {
    final compact = height < 700;
    final pinNavigation = height < 600;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 5, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (pinNavigation) _header(wide: false, navigationOnly: true),
              Expanded(
                child: CustomScrollView(
                  controller: _portraitScroll,
                  key: const PageStorageKey('arena-portrait-scroll'),
                  slivers: [
                    SliverToBoxAdapter(
                      child: ValueListenableBuilder<SeatZone?>(
                        valueListenable: _filter,
                        builder: (context, active, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (pinNavigation)
                              const ArenaHeading(compact: true)
                            else
                              _header(wide: false, compact: compact),
                            SizedBox(height: compact ? 7 : 13),
                            _filters(),
                            const SizedBox(height: 9),
                            if (active != null) ...[
                              _category(expanded: false),
                              const SizedBox(height: 7),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final naturalHeight =
                            math.max(0.0, constraints.crossAxisExtent - 16) /
                            _selection.venue.size.aspectRatio;
                        final availableHeight =
                            constraints.viewportMainAxisExtent -
                            constraints.precedingScrollExtent -
                            46;
                        final frameHeight = availableHeight
                            .clamp(
                              math.min(
                                naturalHeight + 32,
                                height < 600 ? 248 : 300,
                              ),
                              naturalHeight + 47,
                            )
                            .toDouble();
                        return SliverToBoxAdapter(
                          child: SizedBox(
                            height: frameHeight,
                            child: _arenaFrame(map: Expanded(child: _map())),
                          ),
                        );
                      },
                    ),
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(3, 8, 0, 9),
                        child: ArenaLegend(),
                      ),
                    ),
                  ],
                ),
              ),
              _summary(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _landscape(BoxConstraints constraints) {
    final compact = constraints.maxHeight < 500;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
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
              _header(wide: true),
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
                      width: compact ? 268 : 318,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ArenaTicketPanel(
                              selection: _selection,
                              onLocate: _locate,
                              compact: compact,
                              category: _category(expanded: true),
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
