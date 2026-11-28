import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import 'stellia_event.dart';

class StelliaStar extends StatelessWidget {
  const StelliaStar({
    this.size = 20,
    this.color = StelliaPalette.pink,
    super.key,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _StarMark(color));
}

class _StarMark extends CustomPainter {
  const _StarMark(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final y = size.height / 2;
    final mark = Path()
      ..moveTo(x, 0)
      ..quadraticBezierTo(x * 1.17, y * .77, x * 2, y)
      ..quadraticBezierTo(x * 1.17, y * 1.23, x, y * 2)
      ..quadraticBezierTo(x * .83, y * 1.23, 0, y)
      ..quadraticBezierTo(x * .83, y * .77, x, 0)
      ..close();
    canvas.drawPath(mark, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarMark oldDelegate) => color != oldDelegate.color;
}

class LaunchArtwork extends StatelessWidget {
  const LaunchArtwork({required this.progress, super.key});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final glow = _phase(.04, .52);
    final wordmark = _phase(.25, .65);
    return Opacity(
      key: const ValueKey('stellia-launch'),
      opacity: 1 - _phase(.58, 1),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            radius: .72,
            colors: [Color(0xFF25203D), StelliaPalette.midnight],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _Stars(phase: progress)),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: glow,
                    child: Transform.scale(
                      scale: .48 + glow * .52,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [Color(0x556E4B92), Color(0x006E4B92)],
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: StelliaStar(
                            size: 76,
                            color: Color(0xFFF4D9F3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: wordmark,
                    child: Column(
                      children: [
                        Text(
                          StelliaEvent.brand,
                          style: StelliaType.title(38)
                              .copyWith(letterSpacing: 8),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          StelliaEvent.tagline,
                          style: StelliaType.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _phase(double start, double end) => Curves.easeOutCubic.transform(
    ((progress - start) / (end - start)).clamp(0, 1).toDouble(),
  );
}

class EventArtwork extends StatefulWidget {
  const EventArtwork({required this.scroll, required this.reveal, super.key});

  final ScrollController scroll;
  final Animation<double> reveal;

  @override
  State<EventArtwork> createState() => _EventArtworkState();
}

class _EventArtworkState extends State<EventArtwork> {
  final _pointer = ValueNotifier(Offset.zero);
  late final Listenable _motion = Listenable.merge([
    _pointer,
    widget.scroll,
    widget.reveal,
  ]);

  @override
  void dispose() {
    _pointer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size.isEmpty) return const SizedBox.shrink();
        return ExcludeSemantics(
          child: MouseRegion(
            onHover: reduce
                ? null
                : (event) {
                    final p = event.localPosition;
                    _pointer.value = Offset(
                      p.dx / size.width - .5,
                      p.dy / size.height - .5,
                    );
                  },
            onExit: (_) => _pointer.value = Offset.zero,
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _motion,
                      child: const _CampaignImage(),
                      builder: (context, child) {
                        final offset = reduce ? Offset.zero : _parallax;
                        return Transform.translate(
                          offset: offset,
                          child: Transform.scale(
                            scale: 1.045,
                            alignment: Alignment.topCenter,
                            child: child,
                          ),
                        );
                      },
                    ),
                  ),
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _motion,
                        builder: (context, _) => CustomPaint(
                          painter: _Stars(
                            phase: reduce ? 1 : widget.reveal.value,
                            shift: reduce ? Offset.zero : _parallax * -.55,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x210B0D19),
                          Color(0x000B0D19),
                          Color(0x260B0D19),
                          Color(0xC80B0D19),
                          StelliaPalette.midnight,
                        ],
                        stops: [0, .37, .61, .88, 1],
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xC00B0D19),
                          Color(0x000B0D19),
                          Color(0x000B0D19),
                          Color(0xC00B0D19),
                        ],
                        stops: [0, .16, .84, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Offset get _parallax {
    final scroll = widget.scroll.hasClients ? widget.scroll.offset : 0.0;
    return _pointer.value * 11 + Offset(0, scroll.clamp(0, 300) * .037);
  }
}

class _CampaignImage extends StatelessWidget {
  const _CampaignImage();

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/event/among-the-stars.webp',
    fit: BoxFit.cover,
    alignment: Alignment.topCenter,
    frameBuilder: (_, child, frame, synchronous) => frame != null || synchronous
        ? child
        : const _FallbackArt(StelliaPalette.pink),
    errorBuilder: (_, _, _) => const _FallbackArt(StelliaPalette.pink),
  );
}

class ArtistArtwork extends StatelessWidget {
  const ArtistArtwork({required this.artist, super.key});

  final LineupArtist artist;

  static Color accent(LineupArtist artist) => switch (artist) {
    LineupArtist.quangHung => StelliaPalette.lavender,
    LineupArtist.duongDomic => StelliaPalette.moonlight,
    LineupArtist.congb => StelliaPalette.pink,
    LineupArtist.captainBoy => const Color(0xFFC8B5F1),
  };

  @override
  Widget build(BuildContext context) {
    final fallback = _FallbackArt(accent(artist));
    final artwork = Image.asset(
      artist.artworkAsset,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      frameBuilder: (_, child, frame, synchronous) =>
          frame != null || synchronous ? child : fallback,
      errorBuilder: (_, _, _) => fallback,
    );
    return Hero(
      tag: 'artist-${artist.name}',
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(80),
          bottom: Radius.circular(9),
        ),
        child: switch (artist.portraitAsset) {
          final String portrait => Image.asset(
            portrait,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
            frameBuilder: (_, child, frame, synchronous) =>
                frame != null || synchronous ? child : artwork,
            errorBuilder: (_, _, _) => artwork,
          ),
          null => artwork,
        },
      ),
    );
  }
}

class _FallbackArt extends StatelessWidget {
  const _FallbackArt(this.accent);

  final Color accent;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        radius: .68,
        colors: [
          accent.withValues(alpha: .39),
          const Color(0xFF14152A),
          StelliaPalette.midnight,
        ],
      ),
    ),
    child: Center(child: StelliaStar(size: 68, color: accent)),
  );
}

class _Stars extends CustomPainter {
  _Stars({required this.phase, this.shift = Offset.zero});

  static final _points = _sampleStars();
  final double phase;
  final Offset shift;

  static List<(double, double, double)> _sampleStars() {
    final random = math.Random(247);
    return List.generate(
      34,
      (_) => (random.nextDouble(), random.nextDouble(), random.nextDouble()),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final (x, y, glow) in _points) {
      paint.color = StelliaPalette.text.withValues(
        alpha: .10 + glow * (.19 + .08 * math.sin(phase * 3 + glow * 4)),
      );
      canvas.drawCircle(
        Offset(x * size.width, y * size.height) + shift * (1 + glow),
        .4 + glow * .9,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Stars oldDelegate) =>
      phase != oldDelegate.phase || shift != oldDelegate.shift;
}
