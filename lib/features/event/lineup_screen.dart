import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/stellia_style.dart';
import 'event_art.dart';
import 'event_controls.dart';
import 'stellia_event.dart';

class LineupScreen extends StatefulWidget {
  const LineupScreen({
    required this.initialArtist,
    required this.onBook,
    super.key,
  });

  final LineupArtist initialArtist;
  final VoidCallback onBook;

  @override
  State<LineupScreen> createState() => _LineupScreenState();
}

class _LineupScreenState extends State<LineupScreen> {
  final _galleryKey = GlobalKey();
  late int _active = widget.initialArtist.index;
  late final PageController _pages = PageController(
    initialPage: _active,
    viewportFraction: .78,
  );

  void _go(int page) {
    if (page < 0 ||
        page >= StelliaEvent.lineup.length ||
        _pages.positions.length != 1) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: StelliaPalette.atmosphere),
      child: SafeArea(
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                _go(_active - 1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                _go(_active + 1),
          },
          child: Focus(
            autofocus: true,
            child: LayoutBuilder(
              builder: (context, viewport) {
                if (viewport.biggest.isEmpty) return const SizedBox.shrink();
                final wide = viewport.maxWidth >= 760;
                final height = wide
                    ? (viewport.maxHeight - 96).clamp(218, 560).toDouble()
                    : math.min(
                        500.0,
                        math.max(
                          210.0,
                          math.min(
                            viewport.maxWidth * .98,
                            viewport.maxHeight * .53,
                          ),
                        ),
                      );
                return SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1160),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 26 : 11,
                          7,
                          wide ? 26 : 11,
                          20,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            EventHeader(
                              onBack: () => Navigator.maybePop(context),
                            ),
                            SizedBox(height: wide ? 16 : 10),
                            if (wide)
                              Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        18,
                                        10,
                                        0,
                                        0,
                                      ),
                                      child: _caption(withHeading: true),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(flex: 7, child: _gallery(height)),
                                ],
                              )
                            else ...[
                              Text(
                                'Dàn nghệ sĩ',
                                textAlign: TextAlign.center,
                                style: StelliaType.title(
                                  viewport.maxHeight < 640 ? 39 : 47,
                                ),
                              ),
                              SizedBox(
                                height: viewport.maxHeight < 640 ? 9 : 16,
                              ),
                              _gallery(height),
                              const SizedBox(height: 13),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: _caption(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _gallery(double height) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      key: _galleryKey,
      height: height,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
        ),
        child: PageView.builder(
          key: const ValueKey('artist-carousel'),
          controller: _pages,
          itemCount: StelliaEvent.lineup.length,
          onPageChanged: (page) => setState(() => _active = page),
          allowImplicitScrolling: true,
          itemBuilder: (context, index) {
            final artist = StelliaEvent.lineup[index];
            return AnimatedBuilder(
              animation: _pages,
              child: Semantics(
                label: artist.displayName,
                button: true,
                onTap: () => _go(index),
                child: GestureDetector(
                  onTap: () => _go(index),
                  excludeFromSemantics: true,
                  child: RepaintBoundary(child: _ArtFrame(artist: artist)),
                ),
              ),
              builder: (context, child) {
                final current =
                    _pages.positions.length == 1 &&
                        _pages.position.hasContentDimensions
                    ? _pages.page ?? _active.toDouble()
                    : _active.toDouble();
                final difference = index - current;
                final distance = difference.abs().clamp(0, 1).toDouble();
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 6,
                    ),
                    child: AspectRatio(
                      aspectRatio: .70,
                      child: Transform.translate(
                        offset: Offset(
                          reduce ? 0 : difference.clamp(-1, 1) * 12,
                          0,
                        ),
                        child: Transform.scale(
                          scale: reduce ? 1 : 1 - distance * .15,
                          child: Opacity(
                            opacity: 1 - .42 * distance,
                            child: child,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _caption({bool withHeading = false}) {
    final artist = StelliaEvent.lineup[_active];
    return Column(
      crossAxisAlignment: withHeading
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      children: [
        if (withHeading) ...[
          Text('Dàn nghệ sĩ', style: StelliaType.title(56)),
          const SizedBox(height: 23),
        ],
        Text(
          '${(_active + 1).toString().padLeft(2, '0')} / ${StelliaEvent.lineup.length.toString().padLeft(2, '0')}',
          key: const ValueKey('artist-page'),
          textAlign: withHeading ? TextAlign.left : TextAlign.center,
          style: StelliaType.caption.copyWith(
            color: ArtistArtwork.accent(artist),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          child: Text(
            artist.displayName,
            key: const ValueKey('active-artist'),
            textAlign: withHeading ? TextAlign.left : TextAlign.center,
            style: StelliaType.title(withHeading ? 40 : 38),
          ),
        ),
        const SizedBox(height: 9),
        Align(
          alignment: withHeading ? Alignment.centerLeft : Alignment.center,
          child: _controls(),
        ),
        const SizedBox(height: 12),
        EventBookButton(onPressed: widget.onBook),
      ],
    );
  }

  Widget _controls() => Wrap(
    spacing: 2,
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      IconButton(
        tooltip: 'Nghệ sĩ trước',
        onPressed: _active <= 0 ? null : () => _go(_active - 1),
        icon: const Icon(Icons.chevron_left_rounded, size: 23),
      ),
      for (final artist in StelliaEvent.lineup)
        Semantics(
          label: 'Đến ${artist.displayName}',
          selected: _active == artist.index,
          child: IconButton(
            onPressed: () => _go(artist.index),
            visualDensity: VisualDensity.compact,
            icon: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: _active == artist.index
                    ? ArtistArtwork.accent(artist)
                    : StelliaPalette.locked,
              ),
              child: SizedBox(
                width: _active == artist.index ? 18 : 6,
                height: 6,
              ),
            ),
          ),
        ),
      IconButton(
        tooltip: 'Nghệ sĩ tiếp theo',
        onPressed: _active >= StelliaEvent.lineup.length - 1
            ? null
            : () => _go(_active + 1),
        icon: const Icon(Icons.chevron_right_rounded, size: 23),
      ),
    ],
  );
}

class _ArtFrame extends StatelessWidget {
  const _ArtFrame({required this.artist});

  final LineupArtist artist;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(94),
        bottom: Radius.circular(13),
      ),
      border: Border.all(
        color: ArtistArtwork.accent(artist).withValues(alpha: .48),
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x50040410),
          offset: Offset(0, 8),
          blurRadius: 17,
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: ArtistArtwork(artist: artist),
    ),
  );
}
