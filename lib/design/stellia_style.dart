import 'package:material_ui/material_ui.dart';

abstract final class StelliaPalette {
  static const midnight = Color(0xFF0B0D19);
  static const panel = Color(0xFF191B30);
  static const border = Color(0xFF35344E);
  static const text = Color(0xFFF3ECFA);
  static const secondaryText = Color(0xFFB9B8D0);
  static const ink = Color(0xFF221A35);
  static const lavender = Color(0xFFC2B0F4);
  static const moonlight = Color(0xFF9DC9F5);
  static const silverBlue = Color(0xFF98AECC);
  static const pink = Color(0xFFF3BFD7);
  static const owned = Color(0xFFE6AC9D);
  static const booked = Color(0xFF505771);
  static const locked = Color(0xFF79839B);

  static const atmosphere = RadialGradient(
    center: Alignment(-0.65, -1),
    radius: 1.12,
    colors: [Color(0xFF25203B), Color(0xFF111326), midnight],
    stops: [0, 0.46, 1],
  );
  static const surface = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1D1D34), Color(0xFF121528)],
  );
  static const action = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFDDCEF9), Color(0xFFBFAAF2)],
  );
}

abstract final class StelliaType {
  static const sans = 'Be Vietnam Pro';
  static const display = 'Cormorant Garamond';

  static TextStyle title(double size) => TextStyle(
    fontFamily: display,
    fontVariations: const [FontVariation.weight(600)],
    fontSize: size,
    height: 0.98,
    color: StelliaPalette.text,
  );

  static const caption = TextStyle(
    fontSize: 10,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.55,
    color: StelliaPalette.lavender,
  );
}

class StelliaSurface extends StatelessWidget {
  const StelliaSurface({
    required this.child,
    this.gradient,
    this.radius = 20,
    super.key,
  });

  final Widget child;
  final Gradient? gradient;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: gradient ?? StelliaPalette.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: StelliaPalette.border),
    ),
    child: child,
  );
}

class StelliaAction extends StatelessWidget {
  const StelliaAction({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: enabled ? null : const Color(0xFF24253D),
        gradient: enabled ? StelliaPalette.action : null,
        borderRadius: BorderRadius.circular(11),
      ),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: StelliaPalette.ink,
          disabledForegroundColor: StelliaPalette.secondaryText,
          minimumSize: const Size.fromHeight(43),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: Text(label, textAlign: TextAlign.center)),
            if (icon != null && enabled) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 15),
            ],
          ],
        ),
      ),
    );
  }
}
