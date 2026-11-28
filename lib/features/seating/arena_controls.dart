import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../event/event_art.dart' show StelliaStar;
import '../event/stellia_event.dart';
import 'data/venue.dart';

class ArenaHeader extends StatelessWidget {
  const ArenaHeader({
    required this.onShowTickets,
    required this.wide,
    this.compact = false,
    this.navigationOnly = false,
    this.onBack,
    super.key,
  });

  final VoidCallback onShowTickets;
  final bool wide;
  final bool compact;
  final bool navigationOnly;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    const wordmark = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StelliaStar(size: 18),
        SizedBox(width: 8),
        Text(
          StelliaEvent.brand,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 4.0,
            color: StelliaPalette.text,
          ),
        ),
      ],
    );
    final back = onBack == null
        ? null
        : IconButton(
            onPressed: onBack,
            tooltip: 'Quay lại',
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.chevron_left_rounded, size: 23),
          );
    final tickets = TextButton(
      onPressed: onShowTickets,
      style: TextButton.styleFrom(
        foregroundColor: StelliaPalette.lavender,
        backgroundColor: const Color(0x78272640),
        side: const BorderSide(color: StelliaPalette.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 11),
        minimumSize: const Size(0, 37),
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.confirmation_number_outlined, size: 15),
          SizedBox(width: 6),
          Text('Vé của tôi'),
        ],
      ),
    );
    if (wide) {
      return Row(
        children: [
          ?back,
          wordmark,
          const SizedBox(width: 16),
          Container(width: 1, height: 20, color: StelliaPalette.border),
          const SizedBox(width: 16),
          Expanded(child: Text('Chọn vị trí', style: StelliaType.title(34))),
          tickets,
        ],
      );
    }
    final navigation = Row(
      children: [
        ?back,
        const Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(fit: BoxFit.scaleDown, child: wordmark),
          ),
        ),
        const SizedBox(width: 8),
        tickets,
      ],
    );
    if (navigationOnly) return navigation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        navigation,
        const SizedBox(height: 3),
        ArenaHeading(compact: compact),
      ],
    );
  }
}

class ArenaHeading extends StatelessWidget {
  const ArenaHeading({required this.compact, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Chọn vị trí', style: StelliaType.title(compact ? 35 : 45)),
      SizedBox(height: compact ? 2 : 5),
      const Text(
        StelliaEvent.name,
        style: TextStyle(fontSize: 12, color: StelliaPalette.secondaryText),
      ),
    ],
  );
}

class ArenaFilters extends StatelessWidget {
  const ArenaFilters({required this.active, required this.onChange, super.key});

  final SeatZone? active;
  final ValueChanged<SeatZone?> onChange;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 5,
    children: [
      for (final zone in [null, ...SeatZone.values])
        Expanded(
          flex: zone == SeatZone.standard
              ? 4
              : zone == SeatZone.standing
              ? 3
              : 2,
          child: _ZoneFilter(
            zone: zone,
            active: zone == active,
            onTap: () => onChange(zone),
          ),
        ),
    ],
  );
}

class _ZoneFilter extends StatelessWidget {
  const _ZoneFilter({
    required this.zone,
    required this.active,
    required this.onTap,
  });

  final SeatZone? zone;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: active,
    button: true,
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : StelliaSurfaceTokens.transition,
      decoration: BoxDecoration(
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF584667), Color(0xFF382E4F)],
              )
            : null,
        color: active ? null : const Color(0xA0191B31),
        boxShadow: active ? const [StelliaSurfaceTokens.shadow] : null,
        border: Border.all(
          color: active ? const Color(0xFFA38CCC) : StelliaPalette.border,
        ),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (zone != null &&
                    MediaQuery.sizeOf(context).width >= 340 &&
                    MediaQuery.textScalerOf(context).scale(12) < 17) ...[
                  ZoneGlyph(zone!),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    zone?.label ?? 'Tất cả',
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: active
                          ? StelliaPalette.text
                          : StelliaPalette.secondaryText,
                    ),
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

Color zoneColor(SeatZone zone) => switch (zone) {
  SeatZone.standing => StelliaPalette.moonlight,
  SeatZone.vip => StelliaPalette.lavender,
  SeatZone.standard => StelliaPalette.silverBlue,
};

class ZoneGlyph extends StatelessWidget {
  const ZoneGlyph(this.zone, {super.key});

  final SeatZone zone;

  @override
  Widget build(BuildContext context) {
    final color = zoneColor(zone);
    return CustomPaint(
      size: const Size(14, 11),
      painter: _ZoneMark(zone, color),
    );
  }
}

class _ZoneMark extends CustomPainter {
  const _ZoneMark(this.zone, this.color);

  final SeatZone zone;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    switch (zone) {
      case SeatZone.standing:
        final floor = Path()
          ..moveTo(1, 9)
          ..lineTo(3.5, 2)
          ..quadraticBezierTo(7, 0, 10.5, 2)
          ..lineTo(13, 9)
          ..quadraticBezierTo(7, 10.5, 1, 9)
          ..close();
        paint.style = PaintingStyle.stroke;
        canvas.drawPath(floor, paint);
      case SeatZone.vip:
        canvas.drawRRect(
          RRect.fromLTRBR(1, 2, 13, 10, const Radius.circular(2)),
          paint,
        );
        paint.color = StelliaPalette.ink;
        canvas.drawRRect(
          RRect.fromLTRBR(4, 3.1, 10, 7, const Radius.circular(1)),
          paint,
        );
      case SeatZone.standard:
        final row = Path()
          ..moveTo(1, 6)
          ..quadraticBezierTo(7, 10, 13, 6);
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        canvas.drawPath(row, paint);
        paint
          ..color = StelliaPalette.ink
          ..strokeWidth = 0.72;
        for (final x in [5.0, 9.0]) {
          canvas.drawLine(Offset(x, 5), Offset(x, 10), paint);
        }
    }
  }

  @override
  bool shouldRepaint(_ZoneMark oldDelegate) =>
      oldDelegate.zone != zone || oldDelegate.color != color;
}

class ArenaLegend extends StatelessWidget {
  const ArenaLegend({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 9,
        runSpacing: 5,
        children: [
          _LegendItem('Khu đứng tự do', ZoneGlyph(SeatZone.standing)),
          _LegendItem('Ghế VIP', ZoneGlyph(SeatZone.vip)),
          _LegendItem('Băng ghế Star', ZoneGlyph(SeatZone.standard)),
        ],
      ),
      SizedBox(height: 6),
      Wrap(
        spacing: 7,
        runSpacing: 5,
        children: [
          _LegendItem(
            'Còn trống',
            Tooltip(
              message: 'Xanh trăng Orbit, tím Lunar, xanh bạc Star',
              child: _AvailableSwatch(),
            ),
          ),
          _LegendItem(
            'Đang chọn',
            _StateMark(StelliaPalette.pink, icon: Icons.check),
          ),
          _LegendItem('Đã đặt', _StateMark(StelliaPalette.booked)),
          _LegendItem(
            'Bị khóa',
            _StateMark(StelliaPalette.locked, icon: Icons.close),
          ),
          _LegendItem(
            'Vé của tôi',
            _StateMark(StelliaPalette.booked, owned: true),
          ),
        ],
      ),
    ],
  );
}

class _AvailableSwatch extends StatelessWidget {
  const _AvailableSwatch();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(2),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final zone in SeatZone.values)
          SizedBox(
            width: 5,
            height: 9,
            child: ColoredBox(color: zoneColor(zone)),
          ),
      ],
    ),
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.label, this.mark);

  final String label;
  final Widget mark;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      mark,
      const SizedBox(width: 4),
      Text(
        label,
        style: const TextStyle(
          fontSize: 9.5,
          color: StelliaPalette.secondaryText,
        ),
      ),
    ],
  );
}

class _StateMark extends StatelessWidget {
  const _StateMark(this.color, {this.icon, this.owned = false});

  final Color color;
  final IconData? icon;
  final bool owned;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 9,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
      border: owned
          ? Border.all(color: StelliaPalette.owned, width: 1.2)
          : null,
    ),
    child: icon == null ? null : Icon(icon, color: StelliaPalette.ink, size: 8),
  );
}
