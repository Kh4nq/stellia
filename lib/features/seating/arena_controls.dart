import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../event/event_art.dart' show StelliaStar;
import '../event/stellia_event.dart';
import 'data/venue.dart';

class ArenaHeader extends StatelessWidget {
  const ArenaHeader({
    required this.onShowTickets,
    required this.wide,
    this.onBack,
    super.key,
  });

  final VoidCallback onShowTickets;
  final bool wide;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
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
        ),
        const SizedBox(height: 3),
        Text('Chọn vị trí', style: StelliaType.title(45)),
        const SizedBox(height: 5),
        const Text(
          StelliaEvent.name,
          style: TextStyle(fontSize: 12, color: StelliaPalette.secondaryText),
        ),
      ],
    );
  }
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
      duration: StelliaSurfaceTokens.transition,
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
                if (zone != null) ...[
                  ZoneGlyph(zone!),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    zone?.label ?? 'Tất cả',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
    return SizedBox(
      width: 13,
      height: 11,
      child: Center(
        child: Container(
          width: switch (zone) {
            SeatZone.standing => 12,
            SeatZone.vip => 12,
            SeatZone.standard => 9,
          },
          height: zone == SeatZone.vip ? 8.5 : 7,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              zone == SeatZone.vip ? 2.5 : 1.6,
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color,
                color,
                Color.lerp(color, StelliaPalette.ink, 0.34)!,
              ],
              stops: const [0, 0.49, 1],
            ),
          ),
        ),
      ),
    );
  }
}

class ArenaLegend extends StatelessWidget {
  const ArenaLegend({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 13,
        runSpacing: 5,
        children: [
          _LegendItem('Khu đứng tự do', ZoneGlyph(SeatZone.standing)),
          _LegendItem('Ghế VIP', ZoneGlyph(SeatZone.vip)),
          _LegendItem('Ghế phổ thông', ZoneGlyph(SeatZone.standard)),
        ],
      ),
      SizedBox(height: 5),
      Text(
        'Orbit · Viền hồng khi chọn, số vé hiển thị theo khu.',
        style: TextStyle(fontSize: 9.5, color: StelliaPalette.secondaryText),
      ),
      SizedBox(height: 7),
      Wrap(
        spacing: 10,
        runSpacing: 5,
        children: [
          _LegendItem('Còn trống', _StateMark(StelliaPalette.lavender)),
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
