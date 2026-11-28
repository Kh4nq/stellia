import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../booking/booking.dart';
import '../booking/booking_repository.dart';
import '../booking/ticket_viewer.dart';
import '../booking/ticket_wallet.dart';
import '../seating/data/mock_venue.dart';
import '../seating/data/venue.dart';
import '../seating/seat_map_screen.dart';
import '../seating/seat_selection_controller.dart';
import 'event_home.dart';
import 'event_art.dart';
import 'lineup_screen.dart';
import 'stellia_event.dart';

class EventFlow extends StatefulWidget {
  const EventFlow({this.bookingRepository, super.key});

  final BookingRepository? bookingRepository;

  @override
  State<EventFlow> createState() => _EventFlowState();
}

class _EventFlowState extends State<EventFlow>
    with SingleTickerProviderStateMixin {
  late final _selection = SeatSelectionController(
    mockVenue,
    widget.bookingRepository ?? BookingRepository.local(),
  );
  final _filter = ValueNotifier<SeatZone?>(null);
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1420),
  );
  bool _started = false;
  bool _arenaOpen = false;
  PageRoute<void>? _walletRoute;

  @override
  void initState() {
    super.initState();
    unawaited(_selection.loadBookings());
  }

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

  PageRoute<T> _route<T>(String name, WidgetBuilder page) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 285);
    return PageRouteBuilder<T>(
      settings: RouteSettings(name: name),
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (context, _, _) => page(context),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
  }

  Future<void> _openArena({SeatZone? category, String? locate}) async {
    if (_arenaOpen || !mounted) return;
    _arenaOpen = true;
    if (category != null) _filter.value = category;
    final route = _route<ArenaExit>(
      '/arena',
      (_) => SeatMapScreen(
        selection: _selection,
        filter: _filter,
        initialTarget: locate,
        showBack: true,
      ),
    );
    ArenaExit? result;
    try {
      result = await Navigator.of(context).push(route);
      await route.completed;
    } finally {
      _arenaOpen = false;
    }
    if (!mounted || result == null) return;
    if (result.booking case final Booking booking) {
      _openSuccess(booking);
    } else {
      await _openTickets();
    }
  }

  void _openLineup(LineupArtist? artist) => Navigator.of(context).push(
    _route<void>(
      '/lineup',
      (_) => LineupScreen(
        initialArtist: artist ?? StelliaEvent.lineup.first,
        onBook: _openArena,
      ),
    ),
  );

  Future<void> _openTickets() async {
    final navigator = Navigator.of(context);
    if (_walletRoute case final PageRoute<void> wallet when wallet.isActive) {
      navigator.popUntil((route) => identical(route, wallet));
      return;
    }
    final route = _route<void>(
      '/tickets',
      (_) => MyTicketsScreen(
        selection: _selection,
        onBook: _openArena,
        onOpen: _openCollection,
      ),
    );
    _walletRoute = route;
    try {
      await navigator.push(route);
      await route.completed;
    } finally {
      if (identical(_walletRoute, route)) _walletRoute = null;
    }
  }

  void _openCollection(Booking booking) => Navigator.of(context).push(
    _route<void>(
      '/pass',
      (_) => TicketViewer(
        booking: booking,
        sectionOf: _selection.sectionOf,
        onLocate: (target) => _openArena(locate: target),
      ),
    ),
  );

  void _openSuccess(Booking booking) {
    final navigator = Navigator.of(context);
    navigator.pushAndRemoveUntil(
      _route<void>(
        '/success',
        (_) => BookingSuccessScreen(
          booking: booking,
          onOpen: () => _openCollection(booking),
          onHome: () => navigator.popUntil((route) => route.isFirst),
        ),
      ),
      (route) => route.isFirst,
    );
  }

  @override
  void dispose() {
    _reveal.dispose();
    _selection.dispose();
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      EventHome(
        reveal: _reveal,
        onBook: _openArena,
        onCategory: (category) => _openArena(category: category),
        onLineup: _openLineup,
        onTickets: _openTickets,
      ),
      IgnorePointer(
        child: ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _reveal,
            builder: (context, child) => _reveal.isCompleted
                ? const SizedBox.shrink()
                : Material(
                    type: MaterialType.transparency,
                    child: LaunchArtwork(progress: _reveal.value),
                  ),
          ),
        ),
      ),
    ],
  );
}
