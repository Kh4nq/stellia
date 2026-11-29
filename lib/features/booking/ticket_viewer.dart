import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../../design/ticket_material.dart';
import '../event/event_controls.dart';
import 'booking.dart';
import 'digital_ticket.dart';
import 'floating_ticket.dart';
import 'ticket_face.dart';
import 'ticket_motion.dart';

class TicketViewer extends StatefulWidget {
  const TicketViewer({
    required this.booking,
    required this.sectionOf,
    required this.onLocate,
    super.key,
  });
  final Booking booking;
  final String Function(String) sectionOf;
  final ValueChanged<String> onLocate;

  @override
  State<TicketViewer> createState() => _TicketViewerState();
}

class _TicketViewerState extends State<TicketViewer>
    with TickerProviderStateMixin {
  late final _passes = DigitalTicket.issue(widget.booking);
  final _pose = ValueNotifier(Offset.zero);
  final _held = ValueNotifier(false);
  late final _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 510),
  );
  late final _settle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  )..addListener(_updatePose);
  late final _sway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 12600),
  )..addListener(_updatePose);
  late final AppLifecycleListener _lifecycle;
  final _motionFilter = TicketMotionFilter();
  StreamSubscription<(double, double, int)>? _motionSubscription;
  Offset? _sensorPose;
  bool _motionEnabled = false;
  bool _requestingMotion = false;
  bool _routeActive = false;
  bool _reduce = false;
  Offset _returnFrom = Offset.zero;
  double _pageSwipe = 0;
  int _index = 0;
  bool _reverse = false;
  bool _panActive = false;

  bool get _canMove =>
      _routeActive &&
      !_reduce &&
      !_reverse &&
      !_flip.isAnimating &&
      (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) ==
          AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _syncMotion());
  }

  void _updatePose() {
    if (!_canMove || _held.value) return;
    final phase = _sway.value * math.pi * 6;
    final ease = math.min(1.0, math.min(_sway.value, 1 - _sway.value) * 16);
    final resting =
        _sensorPose ??
        Offset(math.sin(phase) * .215, math.sin(phase + .92) * .245) * ease;
    _pose.value = _settle.isAnimating
        ? Offset.lerp(
            _returnFrom,
            resting,
            Curves.easeOutCubic.transform(_settle.value),
          )!
        : resting;
  }

  void _syncMotion({bool restartSway = false}) {
    if (!_canMove || !_motionEnabled) {
      unawaited(_motionSubscription?.cancel());
      _motionSubscription = null;
      _motionFilter.reset();
      _sensorPose = null;
    } else {
      _motionSubscription ??= ticketMotionSamples.listen(
        (sample) {
          if (!_canMove) return;
          final (x, y, rotation) = sample;
          final filtered = _motionFilter.add(x, y, rotation);
          if (filtered == null) return;
          final firstSample = _sensorPose == null;
          _sensorPose = filtered;
          _sway.stop();
          if (firstSample && !_held.value) {
            _returnFrom = _pose.value;
            _settle.forward(from: 0);
          }
          _updatePose();
        },
        onError: (Object _) {
          if (!mounted) return;
          setState(() => _motionEnabled = false);
          _syncMotion(restartSway: true);
        },
      );
    }
    if (!_canMove) {
      _settle.stop();
      _sway.stop();
      _panActive = false;
      _held.value = false;
      _pose.value = Offset.zero;
    } else if (!_held.value && _sensorPose == null) {
      if (restartSway && _sway.isCompleted) _sway.value = 0;
      if (!_sway.isAnimating && !_sway.isCompleted) _sway.forward();
    }
  }

  Future<void> _toggleMotion() async {
    if (_motionEnabled) {
      _returnFrom = _pose.value;
      setState(() => _motionEnabled = false);
      _syncMotion(restartSway: true);
      if (_canMove) _settle.forward(from: 0);
      return;
    }
    if (_requestingMotion) return;
    _requestingMotion = true;
    final allowed = await requestTicketMotion();
    _requestingMotion = false;
    if (!mounted) return;
    setState(() => _motionEnabled = allowed);
    _syncMotion();
  }

  void _tilt(Offset point, Size size) {
    if (!_canMove) return;
    _settle.stop();
    _sway.stop();
    _held.value = true;
    _pose.value = Offset(
      (point.dx / size.width * 2 - 1).clamp(-1, 1).toDouble(),
      (point.dy / size.height * 2 - 1).clamp(-1, 1).toDouble(),
    );
  }

  void _rest() {
    if (!_held.value || !_canMove) return;
    _returnFrom = _pose.value;
    _held.value = false;
    _settle.forward(from: 0);
    _syncMotion(restartSway: true);
  }

  void _changeFace() {
    if (_flip.isAnimating) return;
    setState(() => _reverse = !_reverse);
    final endpoint = _reverse ? 1.0 : 0.0;
    if (_reduce) {
      _flip.value = endpoint;
      _syncMotion();
    } else {
      _flip.animateTo(endpoint, curve: Curves.easeInOutCubic).then<void>((_) {
        if (!mounted) return;
        setState(() {});
        _syncMotion(restartSway: true);
      });
      _syncMotion();
    }
  }

  void _navigate(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= _passes.length) return;
    _settle.stop();
    _sway.value = 0;
    _held.value = false;
    _pose.value = Offset.zero;
    setState(() {
      _index = next;
      _reverse = false;
    });
    _flip.value = 0;
    _syncMotion();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasActive = _routeActive;
    _routeActive =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce) _flip.value = _reverse ? 1 : 0;
    _syncMotion(restartSway: !wasActive);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_motionSubscription?.cancel());
    _sway.dispose();
    _settle.dispose();
    _flip.dispose();
    _pose.dispose();
    _held.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_passes.isEmpty) {
      return const Scaffold(body: Center(child: Text('Bạn chưa có vé nào')));
    }
    final ticket = _passes[_index];
    final material = TicketMaterial.forZone(ticket.zone);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.28),
            radius: .75,
            colors: [
              Color.alphaBlend(
                material.metal.withValues(alpha: .44),
                StelliaPalette.midnight,
              ),
              StelliaPalette.midnight,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewport) {
              if (viewport.biggest.isEmpty) return const SizedBox.shrink();
              final wide = viewport.maxWidth >= 690;
              final compact = !wide && viewport.maxHeight < 675;
              final field = wide
                  ? math.min(viewport.maxWidth * .46, 415.0)
                  : viewport.maxWidth - 62;
              final width = compact
                  ? math
                        .min(field, (viewport.maxHeight - 250) / 1.19)
                        .clamp(206.0, 330.0)
                        .toDouble()
                  : wide && viewport.maxHeight < 520
                  ? field.clamp(206, 272).toDouble()
                  : field.clamp(206, 372).toDouble();
              final typeScale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final height =
                  math.max(
                    compact
                        ? (_reverse ? 464.0 : 333.0)
                        : (_reverse ? 424.0 : 361.0),
                    width * (compact ? 1.18 : (_reverse ? 1.26 : 1.27)),
                  ) +
                  math.max(0.0, typeScale - 1) * 240;
              final card = Center(
                child: _card(ticket, Size(width, height), compact: compact),
              );
              final controls = _controls(ticket, wide: wide, compact: compact);
              return CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                      _navigate(-1),
                  const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                      _navigate(1),
                },
                child: Focus(
                  autofocus: true,
                  child: SingleChildScrollView(
                    key: const ValueKey('ticket-scroll'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1040),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: EventHeader(
                                    onBack: () => Navigator.maybePop(context),
                                  ),
                                ),
                                if (!_reduce &&
                                    !_reverse &&
                                    ticketMotionAvailable)
                                  IconButton(
                                    tooltip: _motionEnabled
                                        ? 'Tắt hiệu ứng chuyển động'
                                        : 'Bật hiệu ứng chuyển động',
                                    onPressed: _toggleMotion,
                                    isSelected: _motionEnabled,
                                    icon: const Icon(
                                      Icons.screen_rotation_outlined,
                                      size: 20,
                                    ),
                                  ),
                              ],
                            ),
                            SizedBox(
                              height: wide
                                  ? 21
                                  : compact
                                  ? 2
                                  : 13,
                            ),
                            if (wide)
                              Row(
                                children: [
                                  Expanded(flex: 6, child: card),
                                  const SizedBox(width: 25),
                                  Expanded(flex: 4, child: controls),
                                ],
                              )
                            else ...[
                              Center(
                                child: Text(
                                  'Vé điện tử',
                                  style: StelliaType.title(compact ? 29 : 34),
                                ),
                              ),
                              SizedBox(height: compact ? 17 : 23),
                              card,
                              const SizedBox(height: 3),
                              controls,
                            ],
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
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

  Widget _card(DigitalTicket ticket, Size size, {required bool compact}) {
    final section = widget.sectionOf(ticket.targetId);
    return FloatingTicket(
      key: ValueKey(ticket.id),
      accent: TicketMaterial.forZone(ticket.zone).accent,
      pose: _pose,
      held: _held,
      flat: _reverse || _flip.isAnimating,
      groundGap: compact ? 21 : 33,
      child: SizedBox.fromSize(
        key: const ValueKey('tilt-surface'),
        size: size,
        child: Semantics(
          container: true,
          label: 'Mặt vé',
          child: MouseRegion(
            onHover: (event) {
              if (!_panActive) _tilt(event.localPosition, size);
            },
            onExit: (_) {
              if (!_panActive) _rest();
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: _reverse || _reduce
                  ? null
                  : (event) {
                      _panActive = true;
                      _tilt(event.localPosition, size);
                    },
              onPanUpdate: _reverse || _reduce
                  ? null
                  : (event) => _tilt(event.localPosition, size),
              onPanEnd: _reverse || _reduce ? null : (_) => _endPan(),
              onPanCancel: _reverse || _reduce ? null : _endPan,
              child: AnimatedBuilder(
                animation: Listenable.merge([_flip, _pose]),
                child: AnimatedBuilder(
                  animation: _flip,
                  builder: (context, _) => TicketFace(
                    key: ValueKey('${ticket.id}-${_flip.value >= .5}'),
                    ticket: ticket,
                    section: section,
                    reverse: _flip.value >= .5,
                    pose: _pose,
                  ),
                ),
                builder: (context, child) {
                  final pose = _pose.value;
                  final halfTurn = _flip.value >= .5
                      ? _flip.value - 1
                      : _flip.value;
                  final flipAngle = halfTurn * math.pi;
                  final fit =
                      1 -
                      math.sin(flipAngle).abs() * .083 -
                      pose.distance * .019;
                  return Transform(
                    key: const ValueKey('ticket-perspective'),
                    alignment: Alignment.center,
                    transformHitTests: false,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .00125)
                      ..rotateX(-pose.dy * .20)
                      ..rotateY(flipAngle + pose.dx * .28)
                      ..scaleByDouble(fit, fit, 1, 1),
                    child: child,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _endPan() {
    _panActive = false;
    _rest();
  }

  Widget _controls(
    DigitalTicket ticket, {
    required bool wide,
    required bool compact,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (wide) ...[
        Text('Vé điện tử', style: StelliaType.title(52)),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.only(bottom: 11),
          child: Text(
            widget.sectionOf(ticket.targetId),
            style: const TextStyle(
              fontSize: 15,
              color: StelliaPalette.lavender,
            ),
          ),
        ),
      ],
      GestureDetector(
        key: const ValueKey('ticket-browse-strip'),
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _pageSwipe = 0,
        onHorizontalDragUpdate: (event) =>
            _pageSwipe += event.primaryDelta ?? 0,
        onHorizontalDragEnd: (_) {
          if (_pageSwipe.abs() > 26) _navigate(_pageSwipe.isNegative ? 1 : -1);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Vé trước',
              onPressed: _index > 0 ? () => _navigate(-1) : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Flexible(
              child: Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    '${(_index + 1).toString().padLeft(2, '0')} / ${_passes.length.toString().padLeft(2, '0')}',
                    key: const ValueKey('ticket-index'),
                    textAlign: TextAlign.center,
                    style: StelliaType.caption.copyWith(fontSize: 13),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Vé tiếp theo',
              onPressed: _index + 1 < _passes.length
                  ? () => _navigate(1)
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
      if (!compact && !_reduce && !_reverse)
        const Text(
          'Kéo trên vé để nghiêng · Vuốt thanh số để đổi vé',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: StelliaPalette.secondaryText),
        ),
      SizedBox(height: compact ? 1 : 8),
      Wrap(
        spacing: 9,
        runSpacing: 5,
        alignment: WrapAlignment.center,
        children: [
          OutlinedButton.icon(
            style: compact ? _compactAction : null,
            onPressed: _changeFace,
            icon: const Icon(Icons.flip_camera_android_outlined, size: 16),
            label: Text(_reverse ? 'Xem mặt trước' : 'Lật mặt vé'),
          ),
          OutlinedButton.icon(
            style: compact ? _compactAction : null,
            onPressed: () {
              _rest();
              widget.onLocate(ticket.targetId);
            },
            icon: const Icon(Icons.my_location_rounded, size: 16),
            label: Text(
              ticket.seatId == null ? 'Xem khu vực đứng' : 'Xem vị trí ghế',
            ),
          ),
        ],
      ),
    ],
  );

  static final _compactAction = OutlinedButton.styleFrom(
    minimumSize: const Size(0, 44),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    textStyle: const TextStyle(fontSize: 12),
  );
}
