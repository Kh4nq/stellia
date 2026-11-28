import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import '../../design/ticket_material.dart';
import '../booking/ticket_format.dart';
import '../seating/data/venue.dart';
import 'event_art.dart';
import 'event_controls.dart';
import 'stellia_event.dart';

class EventHome extends StatefulWidget {
  const EventHome({
    required this.reveal,
    required this.onBook,
    required this.onCategory,
    required this.onLineup,
    required this.onTickets,
    super.key,
  });

  final Animation<double> reveal;
  final VoidCallback onBook;
  final ValueChanged<SeatZone> onCategory;
  final ValueChanged<LineupArtist?> onLineup;
  final VoidCallback onTickets;

  @override
  State<EventHome> createState() => _EventHomeState();
}

class _EventHomeState extends State<EventHome> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, viewport) {
          if (viewport.biggest.isEmpty) return const SizedBox.shrink();
          final wide = viewport.maxWidth >= 760;
          final inset = wide ? 34.0 : 18.0;
          final artwork = EventArtwork(scroll: _scroll, reveal: widget.reveal);
          final introduction = _Introduction(
            wide: wide,
            reveal: widget.reveal,
            onBook: widget.onBook,
          );
          return SingleChildScrollView(
            key: const ValueKey('event-home-scroll'),
            controller: _scroll,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1260),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(inset, 8, inset, 8),
                      child: EventHeader(onTickets: widget.onTickets),
                    ),
                    if (wide)
                      Padding(
                        padding: EdgeInsets.fromLTRB(inset, 20, inset, 0),
                        child: Row(
                          children: [
                            Expanded(flex: 5, child: introduction),
                            const SizedBox(width: 38),
                            Expanded(
                              flex: 6,
                              child: SizedBox(
                                height: (viewport.maxWidth * .42)
                                    .clamp(305, 514)
                                    .toDouble(),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(21),
                                  child: artwork,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      SizedBox(
                        height: math.min(
                          360.0,
                          math.max(
                            204.0,
                            math.min(
                              viewport.maxWidth * .81,
                              viewport.maxHeight * .37,
                            ),
                          ),
                        ),
                        child: artwork,
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: inset),
                        child: introduction,
                      ),
                    ],
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        inset,
                        wide ? 46 : 37,
                        inset,
                        28,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HomeLineup(onSelect: widget.onLineup),
                          SizedBox(height: wide ? 50 : 40),
                          _Categories(onSelect: widget.onCategory),
                          const SizedBox(height: 32),
                          const Divider(
                            color: StelliaPalette.border,
                            height: 1,
                          ),
                          const SizedBox(height: 13),
                          const Text(
                            StelliaEvent.disclosure,
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.6,
                              color: StelliaPalette.secondaryText,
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
        },
      ),
    ),
  );
}

class _Introduction extends StatelessWidget {
  const _Introduction({
    required this.wide,
    required this.reveal,
    required this.onBook,
  });

  final bool wide;
  final Animation<double> reveal;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final fontSize = wide
          ? (constraints.maxWidth * .143).clamp(46, 82).toDouble()
          : (constraints.maxWidth * .15).clamp(43, 63).toDouble();
      return Column(
        crossAxisAlignment: wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.stretch,
        children: [
          EventReveal(
            progress: reveal,
            from: .46,
            to: .86,
            child: Column(
              crossAxisAlignment: wide
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                Semantics(
                  header: true,
                  label: StelliaEvent.name,
                  excludeSemantics: true,
                  child: Text.rich(
                    const TextSpan(
                      children: [
                        TextSpan(text: '${StelliaEvent.titleLead}\n'),
                        TextSpan(
                          text: StelliaEvent.titleEnd,
                          style: TextStyle(
                            color: StelliaPalette.pink,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                    textAlign: wide ? TextAlign.left : TextAlign.center,
                    style: StelliaType.title(fontSize),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  StelliaEvent.tagline,
                  textAlign: wide ? TextAlign.left : TextAlign.center,
                  style: const TextStyle(
                    color: StelliaPalette.lavender,
                    fontSize: 12,
                    letterSpacing: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 19),
          EventReveal(
            progress: reveal,
            from: .55,
            to: .93,
            child: const _EventDetails(),
          ),
          const SizedBox(height: 14),
          EventReveal(
            progress: reveal,
            from: .62,
            to: 1,
            child: EventBookButton(onPressed: onBook),
          ),
        ],
      );
    },
  );
}

class _EventDetails extends StatelessWidget {
  const _EventDetails();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border.symmetric(
        horizontal: BorderSide(color: StelliaPalette.border),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: _Detail(
              Icons.calendar_today_outlined,
              '${StelliaEvent.weekdayLabel} · ${StelliaEvent.dateLabel}',
              '${StelliaEvent.timeLabel} · ${StelliaEvent.offsetLabel}',
            ),
          ),
          Container(width: 1, height: 28, color: StelliaPalette.border),
          const SizedBox(width: 12),
          const Expanded(
            child: _Detail(
              Icons.location_on_outlined,
              StelliaEvent.venue,
              StelliaEvent.city,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail(this.icon, this.title, this.subtitle);

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 15, color: StelliaPalette.lavender),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 10,
                color: StelliaPalette.secondaryText,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _HomeLineup extends StatelessWidget {
  const _HomeLineup({required this.onSelect});

  final ValueChanged<LineupArtist?> onSelect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: 12,
        runSpacing: 4,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Dàn nghệ sĩ', style: StelliaType.title(40)),
          TextButton.icon(
            onPressed: () => onSelect(null),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_outward_rounded, size: 15),
            label: const Text('Khám phá dàn nghệ sĩ'),
            style: TextButton.styleFrom(
              foregroundColor: StelliaPalette.lavender,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              textStyle: const TextStyle(fontSize: 11),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: constraints.maxWidth > 550 ? 14 : 7,
          children: [
            for (final artist in StelliaEvent.lineup)
              Expanded(
                child: TextButton(
                  key: ValueKey('preview-${artist.name}'),
                  onPressed: () => onSelect(artist),
                  style: TextButton.styleFrom(
                    foregroundColor: StelliaPalette.text,
                    padding: const EdgeInsets.only(bottom: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 203),
                        child: AspectRatio(
                          aspectRatio: .84,
                          child: ArtistArtwork(artist: artist),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        artist.displayName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: constraints.maxWidth > 550 ? 13 : 10.5,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _Categories extends StatelessWidget {
  const _Categories({required this.onSelect});

  final ValueChanged<SeatZone> onSelect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Hạng vé', style: StelliaType.title(40)),
      const SizedBox(height: 15),
      LayoutBuilder(
        builder: (context, constraints) {
          final tiles = [
            for (final zone in StelliaEvent.categories)
              _CategoryTile(zone, () => onSelect(zone)),
          ];
          return constraints.maxWidth >= 760
              ? Row(
                  spacing: 13,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: tiles.map((tile) => Expanded(child: tile)).toList(),
                )
              : Column(
                  spacing: 9,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: tiles,
                );
        },
      ),
    ],
  );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile(this.zone, this.onTap);

  final SeatZone zone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final material = TicketMaterial.forZone(zone);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: material.accent.withValues(alpha: .44)),
        gradient: material.surface,
        boxShadow: [
          BoxShadow(
            color: material.metal.withValues(alpha: .22),
            blurRadius: 13,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                widthFactor: .61,
                alignment: Alignment.centerRight,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Color(0x00FFFFFF),
                      Color(0x42FFFFFF),
                      Colors.white,
                      Color(0xD0FFFFFF),
                    ],
                    stops: [0, .34, .7, 1],
                  ).createShader(bounds),
                  child: TicketArtwork(material: material),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFA0E1324),
                      Color(0xE80E1324),
                      Color(0x8B0E1324),
                      Color(0x270E1324),
                    ],
                    stops: [0, .40, .69, 1],
                  ),
                ),
              ),
            ),
            TextButton(
              key: ValueKey('explore-${zone.name}'),
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: StelliaPalette.text,
                padding: const EdgeInsets.fromLTRB(16, 13, 11, 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          material.finish.toUpperCase(),
                          style: StelliaType.caption.copyWith(
                            color: material.accent,
                            fontSize: 8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${zone.nameOnMap} · ${zone.label}',
                          style: StelliaType.title(26),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatPrice(zone.price),
                          style: TextStyle(
                            color: material.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          zone.description,
                          style: const TextStyle(
                            color: StelliaPalette.secondaryText,
                            fontSize: 10.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_outward_rounded,
                    color: material.accent,
                    size: 18,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
