import 'package:material_ui/material_ui.dart';

import '../../design/celestial_action.dart';
import '../../design/stellia_style.dart';
import 'event_art.dart';
import 'stellia_event.dart';

class EventHeader extends StatelessWidget {
  const EventHeader({this.onBack, this.onTickets, super.key});

  final VoidCallback? onBack;
  final VoidCallback? onTickets;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (onBack != null)
        IconButton(
          tooltip: 'Quay lại',
          onPressed: onBack,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
      const Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StelliaStar(size: 21),
                SizedBox(width: 10),
                Text(
                  StelliaEvent.brand,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      if (onTickets != null)
        TextButton.icon(
          onPressed: onTickets,
          icon: const Icon(Icons.confirmation_number_outlined, size: 16),
          label: const Text('Vé của tôi'),
          style: TextButton.styleFrom(
            foregroundColor: StelliaPalette.lavender,
            backgroundColor: const Color(0xFF19192E),
            side: const BorderSide(color: StelliaPalette.border),
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
    ],
  );
}

class EventBookButton extends StatelessWidget {
  const EventBookButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 51,
    child: CelestialAction(
      label: 'Đặt vé ngay',
      icon: Icons.arrow_forward_rounded,
      onPressed: onPressed,
    ),
  );
}

class EventReveal extends StatelessWidget {
  const EventReveal({
    required this.progress,
    required this.from,
    required this.to,
    required this.child,
    super.key,
  });

  final Animation<double> progress;
  final double from;
  final double to;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    child: child,
    builder: (context, child) {
      final phase = Interval(
        from,
        to,
        curve: Curves.easeOutCubic,
      ).transform(progress.value);
      return Transform.translate(
        offset: Offset(0, 8 * (1 - phase)),
        child: Opacity(opacity: .62 + .38 * phase, child: child),
      );
    },
  );
}
