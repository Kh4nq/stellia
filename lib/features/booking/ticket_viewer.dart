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
  final _dragPose = ValueNotifier(Offset.zero);
  final _held = ValueNotifier(false);
  late final _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 510),
  );
  late final AnimationController _settle =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 360),
      )..addListener(
        () => _dragPose.value = Offset.lerp(
          _returnFrom,
          Offset.zero,
          Curves.easeOutCubic.transform(_settle.value),
        )!,
      );
  Offset _returnFrom = Offset.zero;
  double _pageSwipe = 0;
  int _index = 0;
  bool _reverse = false;

  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  void _tilt(Offset point, Size size) {
    if (_reduce || _reverse || _flip.isAnimating) return;
    _settle.stop();
    _held.value = true;
    _dragPose.value = Offset(
      (point.dx / size.width * 2 - 1).clamp(-1, 1).toDouble(),
      (point.dy / size.height * 2 - 1).clamp(-1, 1).toDouble(),
    );
  }

  void _rest() {
    _held.value = false;
    if (_dragPose.value == Offset.zero) return;
    if (_reduce) {
      _dragPose.value = Offset.zero;
      return;
    }
    _returnFrom = _dragPose.value;
    _settle.forward(from: 0);
  }

  void _changeFace() {
    if (_flip.isAnimating) return;
    _settle.stop();
    _held.value = true;
    _dragPose.value = Offset.zero;
    setState(() => _reverse = !_reverse);
    final endpoint = _reverse ? 1.0 : 0.0;
    if (_reduce) {
      _flip.value = endpoint;
      _held.value = false;
    } else {
      _flip
          .animateTo(endpoint, curve: Curves.easeInOutCubic)
          .whenCompleteOrCancel(() {
            if (mounted) _held.value = false;
          });
    }
  }

  void _navigate(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= _passes.length) return;
    _settle.stop();
    _held.value = false;
    _dragPose.value = Offset.zero;
    _flip.value = 0;
    setState(() {
      _index = next;
      _reverse = false;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduce) {
      _settle.stop();
      _dragPose.value = Offset.zero;
      _flip.value = _reverse ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _settle.dispose();
    _flip.dispose();
    _dragPose.dispose();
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
              final field = wide
                  ? math.min(viewport.maxWidth * .46, 415.0)
                  : viewport.maxWidth - 62;
              final width = wide && viewport.maxHeight < 520
                  ? field.clamp(206, 272).toDouble()
                  : field.clamp(206, 372).toDouble();
              final typeScale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final height =
                  math.max(
                    _reverse ? 424.0 : 361.0,
                    width * (_reverse ? 1.26 : 1.27),
                  ) +
                  math.max(0.0, typeScale - 1) * 240;
              final card = Center(child: _card(ticket, Size(width, height)));
              final controls = _controls(ticket, wide: wide);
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
                            EventHeader(
                              onBack: () => Navigator.maybePop(context),
                            ),
                            SizedBox(height: wide ? 21 : 13),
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
                                  style: StelliaType.title(34),
                                ),
                              ),
                              const SizedBox(height: 23),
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

  Widget _card(DigitalTicket ticket, Size size) {
    final section = widget.sectionOf(ticket.targetId);
    return FloatingTicket(
      key: ValueKey(ticket.id),
      accent: TicketMaterial.forZone(ticket.zone).accent,
      pose: _dragPose,
      held: _held,
      flat: _reverse,
      groundGap: 33,
      child: SizedBox.fromSize(
        key: const ValueKey('tilt-surface'),
        size: size,
        child: Semantics(
          container: true,
          label: 'Mặt vé',
          child: MouseRegion(
            onHover: (event) => _tilt(event.localPosition, size),
            onExit: (_) => _rest(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: _reverse || _reduce
                  ? null
                  : (event) => _tilt(event.localPosition, size),
              onPanUpdate: _reverse || _reduce
                  ? null
                  : (event) => _tilt(event.localPosition, size),
              onPanEnd: _reverse || _reduce ? null : (_) => _rest(),
              onPanCancel: _reverse || _reduce ? null : _rest,
              child: AnimatedBuilder(
                animation: Listenable.merge([_flip, _dragPose]),
                child: AnimatedBuilder(
                  animation: _flip,
                  builder: (context, _) => TicketFace(
                    key: ValueKey('${ticket.id}-${_flip.value >= .5}'),
                    ticket: ticket,
                    section: section,
                    reverse: _flip.value >= .5,
                    pose: _dragPose,
                  ),
                ),
                builder: (context, child) {
                  final pose = _dragPose.value;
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

  Widget _controls(DigitalTicket ticket, {required bool wide}) => Column(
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
      if (!_reduce && !_reverse)
        const Text(
          'Kéo trên vé để nghiêng · Vuốt thanh số để đổi vé',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: StelliaPalette.secondaryText),
        ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 9,
        runSpacing: 5,
        alignment: WrapAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: _changeFace,
            icon: const Icon(Icons.flip_camera_android_outlined, size: 16),
            label: Text(_reverse ? 'Xem mặt trước' : 'Lật mặt vé'),
          ),
          OutlinedButton.icon(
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
}
