import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../../design/ticket_material.dart';
import '../event/event_art.dart' show StelliaStar;
import 'booking.dart';

/// A separate ground plane and a presentation transform around a cached face.
class FloatingTicket extends StatefulWidget {
  const FloatingTicket({
    required this.child,
    required this.accent,
    this.animate = true,
    this.flat = false,
    this.pose,
    this.held,
    this.groundGap = 31,
    super.key,
  });

  final Widget child;
  final Color accent;
  final bool animate;
  final bool flat;
  final ValueNotifier<Offset>? pose;
  final ValueNotifier<bool>? held;
  final double groundGap;

  @override
  State<FloatingTicket> createState() => _FloatingTicketState();
}

class _FloatingTicketState extends State<FloatingTicket>
    with SingleTickerProviderStateMixin {
  static const _cycles = 3;
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200 * _cycles),
  );
  late final AppLifecycleListener _lifecycle;
  late _GroundInk _ground;
  bool _routeActive = false;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeActive =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _sync());
    _ground = _GroundInk(widget.accent);
    widget.held?.addListener(_sync);
  }

  @override
  void didUpdateWidget(FloatingTicket oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accent != widget.accent) _ground = _GroundInk(widget.accent);
    if (oldWidget.held != widget.held) {
      oldWidget.held?.removeListener(_sync);
      widget.held?.addListener(_sync);
    }
    _sync();
  }

  void _sync() {
    final foreground = WidgetsBinding.instance.lifecycleState;
    if (widget.animate &&
        !widget.flat &&
        !_reduceMotion &&
        _routeActive &&
        (foreground == null || foreground == AppLifecycleState.resumed) &&
        !(widget.held?.value ?? false)) {
      if (!_drift.isAnimating && !_drift.isCompleted) _drift.forward();
    } else {
      _drift.stop();
    }
  }

  @override
  void dispose() {
    widget.held?.removeListener(_sync);
    _lifecycle.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_drift, widget.pose]),
    child: RepaintBoundary(child: widget.child),
    builder: (context, child) {
      final lift = widget.flat || _reduceMotion
          ? 0.0
          : (1 - math.cos(_drift.value * 2 * math.pi * _cycles)) * 3.5;
      return Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: widget.groundGap,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _GroundShadow(
                  _ground,
                  lift,
                  widget.flat ? 0 : widget.pose?.value.dx ?? 0,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: widget.groundGap),
            child: Transform.translate(offset: Offset(0, -lift), child: child),
          ),
        ],
      );
    },
  );
}

class _GroundInk {
  _GroundInk(Color accent)
    : paint = (Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xE8050610),
            accent.withValues(alpha: .24),
            accent.withValues(alpha: 0),
          ],
          stops: const [0, .49, 1],
        ).createShader(const Rect.fromLTRB(-1, -1, 1, 1)));

  final Paint paint;
}

class _GroundShadow extends CustomPainter {
  const _GroundShadow(this.ink, this.lift, this.tilt);

  final _GroundInk ink;
  final double lift;
  final double tilt;

  @override
  void paint(Canvas canvas, Size size) {
    final spot = Rect.fromCenter(
      center: Offset(size.width / 2 + tilt * 9, size.height * .61),
      width: size.width * (.72 + lift * .021),
      height: size.height * (.57 + lift * .024),
    );
    ink.paint.color = Colors.white.withValues(alpha: 1 - lift * .037);
    canvas
      ..save()
      ..translate(spot.center.dx, spot.center.dy)
      ..scale(spot.width / 2, spot.height / 2)
      ..drawCircle(Offset.zero, 1, ink.paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_GroundShadow oldDelegate) =>
      ink != oldDelegate.ink ||
      lift != oldDelegate.lift ||
      tilt != oldDelegate.tilt;
}

class FloatingTicketPreview extends StatelessWidget {
  const FloatingTicketPreview({
    required this.booking,
    required this.height,
    this.animate = true,
    super.key,
  });

  final Booking booking;
  final double height;
  final bool animate;

  /// Show at most three admissions. Represent each purchased material first.
  static List<TicketMaterial> materialsFor(Booking booking) {
    final counts = <TicketMaterial, int>{};
    for (final line in booking.tickets) {
      final material = TicketMaterial.forZone(line.zone);
      counts.update(
        material,
        (value) => value + line.quantity,
        ifAbsent: () => line.quantity,
      );
    }
    final materials = counts.keys.toList();
    for (final entry in counts.entries) {
      for (var copy = 1; copy < entry.value && materials.length < 3; copy++) {
        materials.add(entry.key);
      }
    }
    return materials;
  }

  @override
  Widget build(BuildContext context) {
    final materials = materialsFor(booking);
    if (materials.isEmpty) return SizedBox(height: height);
    return LayoutBuilder(
      builder: (context, constraints) {
        final fan = materials.length > 1;
        final width = math.min(
          constraints.maxWidth,
          height * (fan ? 1.62 : 1.22),
        );
        final cardWidth = math.min(
          height * (fan ? .67 : .62),
          width * (fan ? .49 : .87),
        );
        return Center(
          child: ExcludeSemantics(
            child: FloatingTicket(
              accent: materials.first.accent,
              animate: animate,
              groundGap: height * .15,
              child: SizedBox(
                width: width,
                height: height * .85,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    for (var index = materials.length - 1; index >= 0; index--)
                      _previewCard(index, materials, cardWidth, height),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _previewCard(
    int index,
    List<TicketMaterial> materials,
    double cardWidth,
    double height,
  ) {
    final lateral = switch (index) {
      1 => -1.0,
      2 => 1.0,
      _ => 0.0,
    };
    final material = materials[index];
    return Transform.translate(
      offset: Offset(lateral * cardWidth * .46, index == 0 ? 1 : -height * .09),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .0011)
          ..rotateX(-.12)
          ..rotateY(lateral * -.21)
          ..rotateZ(lateral * .19 - .035),
        child: SizedBox(
          width: cardWidth,
          height: height * .74,
          child: _CollectiblePreview(material: material),
        ),
      ),
    );
  }
}

class _CollectiblePreview extends StatelessWidget {
  const _CollectiblePreview({required this.material});
  final TicketMaterial material;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(13),
      boxShadow: [
        BoxShadow(color: material.metal, offset: const Offset(1, 3)),
        const BoxShadow(color: Color(0xB8080914), offset: Offset(1, 5)),
      ],
      border: Border.all(color: material.accent.withValues(alpha: .76)),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(decoration: BoxDecoration(gradient: material.surface)),
          TicketArtwork(material: material),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x900B0E20),
                  Color(0x000B0E20),
                  Color(0xED0B0E20),
                ],
                stops: [0, .40, 1],
              ),
            ),
          ),
          Positioned(
            top: 9,
            left: 9,
            right: 7,
            child: Row(
              children: [
                StelliaStar(size: 10, color: material.accent),
                const SizedBox(width: 4),
                const Flexible(
                  child: Text(
                    'STELLIA',
                    maxLines: 1,
                    style: TextStyle(fontSize: 8, letterSpacing: 1.7),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 10,
            left: 8,
            right: 8,
            child: Text(
              material.finish.toUpperCase(),
              maxLines: 2,
              style: StelliaType.caption.copyWith(
                fontSize: 7.5,
                color: material.accent,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
