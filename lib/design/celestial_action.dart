import 'package:material_ui/material_ui.dart';

import '../features/event/event_art.dart' show StelliaStar;
import 'stellia_style.dart';

class CelestialAction extends StatefulWidget {
  const CelestialAction({
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.compact = false,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool compact;

  @override
  State<CelestialAction> createState() => _CelestialActionState();
}

class _CelestialActionState extends State<CelestialAction>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 880),
  );
  bool _hover = false;
  bool _pressed = false;
  bool _entered = false;

  void _shine() {
    if (!widget.compact &&
        widget.onPressed != null &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled) {
      _sweep.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entered) return;
    _entered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _shine();
    });
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.onPressed != null;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 145);
    const corners = BorderRadius.all(Radius.circular(12));
    return MouseRegion(
      onEnter: (_) {
        setState(() => _hover = true);
        _shine();
      },
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (_) {
          if (active) setState(() => _pressed = true);
        },
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed && !reduce ? .981 : 1,
          duration: duration,
          child: AnimatedContainer(
            duration: duration,
            decoration: BoxDecoration(
              borderRadius: corners,
              gradient: active
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFF8E6FC),
                        Color(0xFFC9B5F2),
                        Color(0xFFEABBD7),
                      ],
                      stops: [0, .51, 1],
                    )
                  : null,
              color: active ? null : StelliaPalette.panel,
              border: Border.all(
                color: active ? const Color(0xFFF6DFFD) : StelliaPalette.border,
              ),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: const Color(0xFFDAB2EF)
                            .withValues(alpha: _hover ? .31 : .17),
                        blurRadius: _hover ? 25 : 17,
                        offset: Offset(0, _pressed ? 2 : 5),
                      ),
                      const BoxShadow(
                        color: Color(0x44000000),
                        blurRadius: 9,
                        offset: Offset(0, 5),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: corners,
              child: Stack(
                children: [
                  if (active && !reduce && !widget.compact)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: CustomPaint(painter: _Sweep(_sweep)),
                        ),
                      ),
                    ),
                  if (active && !widget.compact)
                    const Positioned(
                      top: 7,
                      right: 13,
                      child: IgnorePointer(
                        child: StelliaStar(size: 9, color: Color(0xCDFEF5FF)),
                      ),
                    ),
                  TextButton(
                    onPressed: widget.onPressed,
                    style: TextButton.styleFrom(
                      foregroundColor: StelliaPalette.ink,
                      disabledForegroundColor: StelliaPalette.secondaryText,
                      minimumSize: Size.fromHeight(widget.compact ? 42 : 50),
                      tapTargetSize: widget.compact
                          ? MaterialTapTargetSize.shrinkWrap
                          : null,
                      padding: EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: widget.compact ? 8 : 12,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: corners,
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            widget.label,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 9),
                        AnimatedSlide(
                          duration: duration,
                          offset: _hover && !reduce && active
                              ? const Offset(.22, 0)
                              : Offset.zero,
                          child: Icon(widget.icon, size: 17),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Sweep extends CustomPainter {
  _Sweep(this.phase) : super(repaint: phase);
  final Animation<double> phase;

  @override
  void paint(Canvas canvas, Size size) {
    if (phase.value <= 0 || phase.value >= 1) return;
    final x = (phase.value * 1.65 - .32) * size.width;
    final band = Rect.fromLTWH(x - 44, 0, 88, size.height);
    canvas.save();
    canvas.skew(-.24, 0);
    canvas.drawRect(
      band,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x89FFFFFF), Color(0x00FFFFFF)],
        ).createShader(band),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Sweep oldDelegate) => phase != oldDelegate.phase;
}
