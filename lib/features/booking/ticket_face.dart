import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../design/stellia_style.dart';
import '../../design/ticket_material.dart';
import '../event/event_art.dart' show StelliaStar;
import '../event/stellia_event.dart';
import 'digital_ticket.dart';

class TicketFace extends StatelessWidget {
  const TicketFace({
    required this.ticket,
    required this.section,
    required this.reverse,
    required this.pose,
    super.key,
  });

  final DigitalTicket ticket;
  final String section;
  final bool reverse;
  final ValueNotifier<Offset> pose;

  @override
  Widget build(BuildContext context) {
    final material = TicketMaterial.forZone(ticket.zone);
    const outline = _PassOutline();
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        if (!reverse)
          Transform.translate(
            offset: const Offset(1.3, 3.3),
            child: ClipPath(
              clipper: outline,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      material.base,
                      material.foil,
                      material.metal,
                      material.base,
                    ],
                    stops: const [0, .35, .62, 1],
                  ),
                ),
              ),
            ),
          ),
        ClipPath(
          clipper: outline,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(
                        material.base,
                        material.metal,
                        reverse ? .37 : .67,
                      )!,
                      const Color(0xFF111426),
                      const Color(0xFF0D0F20),
                    ],
                    stops: const [0, .58, 1],
                  ),
                ),
              ),
              if (!reverse) ...[
                FractionallySizedBox(
                  alignment: Alignment.topCenter,
                  heightFactor: .72,
                  widthFactor: 1,
                  child: RepaintBoundary(
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white,
                          Colors.white,
                          Color(0xD0FFFFFF),
                          Color(0x00FFFFFF),
                        ],
                        stops: [0, .43, .64, 1],
                      ).createShader(bounds),
                      child: TicketArtwork(material: material),
                    ),
                  ),
                ),
                RepaintBoundary(
                  child: CustomPaint(painter: _Foil(material, pose)),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x87090C18),
                        Color(0x10090C18),
                        Color(0x00090C18),
                        Color(0x80090C18),
                        Color(0xC2090C18),
                      ],
                      stops: [0, .16, .38, .67, 1],
                    ),
                  ),
                ),
              ],
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _Engraving(material, reverse)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 15, 18, 15),
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    primary: false,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: reverse
                          ? _Reverse(
                              ticket: ticket,
                              section: section,
                              material: material,
                            )
                          : IntrinsicHeight(
                              child: _Front(
                                ticket: ticket,
                                section: section,
                                material: material,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Front extends StatelessWidget {
  const _Front({
    required this.ticket,
    required this.section,
    required this.material,
  });
  final DigitalTicket ticket;
  final String section;
  final TicketMaterial material;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _PassHeader(
        material: material,
        label: ticket.zone.nameOnMap.toUpperCase(),
      ),
      const Spacer(),
      Text(
        material.finish.toUpperCase(),
        textAlign: TextAlign.center,
        style: StelliaType.caption.copyWith(
          color: material.accent,
          fontSize: 9,
          letterSpacing: 2,
        ),
      ),
      const SizedBox(height: 8),
      Semantics(
        header: true,
        child: Text(
          StelliaEvent.name,
          textAlign: TextAlign.center,
          style: StelliaType.title(36),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        '${StelliaEvent.dateLabel}  ·  ${StelliaEvent.timeLabel}',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: material.accent,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 13),
      SizedBox(
        height: 1,
        child: CustomPaint(painter: _Perforation(material.accent)),
      ),
      const SizedBox(height: 11),
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(section, style: StelliaType.title(26)),
                const SizedBox(height: 4),
                Text(
                  ticket.seatId ?? 'Khu đứng tự do',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              switch (ticket.admissionOrdinal) {
                final int ordinal => 'Vé ${ordinal.toString().padLeft(2, '0')}',
                null => ticket.zone.label,
              },
              textAlign: TextAlign.right,
              style: StelliaType.caption.copyWith(
                color: material.accent,
                letterSpacing: .3,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        ticket.serial,
        style: TextStyle(
          color: material.accent,
          fontSize: 9,
          letterSpacing: 1.2,
        ),
      ),
    ],
  );
}

class _Reverse extends StatelessWidget {
  const _Reverse({
    required this.ticket,
    required this.section,
    required this.material,
  });
  final DigitalTicket ticket;
  final String section;
  final TicketMaterial material;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _PassHeader(material: material, label: 'DEMO'),
      const SizedBox(height: 8),
      Text('Thông tin vé', style: StelliaType.title(31)),
      const SizedBox(height: 5),
      const Text(
        StelliaEvent.name,
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
      ),
      Text(
        '${StelliaEvent.dateLabel} · ${StelliaEvent.timeLabel} ${StelliaEvent.offsetLabel}',
        style: _meta,
      ),
      const Text('${StelliaEvent.venue} · ${StelliaEvent.city}', style: _meta),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          height: 1,
          child: CustomPaint(painter: _Perforation(material.accent)),
        ),
      ),
      Text(
        '${ticket.zone.nameOnMap} · ${ticket.zone.label}',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: material.accent,
          fontSize: 12,
        ),
      ),
      Text('$section · ${ticket.seatId ?? 'Khu đứng tự do'}', style: _meta),
      Text(ticket.zone.entrance, style: _meta),
      const SizedBox(height: 7),
      const Text('Mã vé', style: _meta),
      Text(
        ticket.id,
        key: const ValueKey('ticket-identifier'),
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          height: 1.25,
        ),
      ),
      const SizedBox(height: 12),
      Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xE9F5EDF9),
            border: Border.all(color: material.accent),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: DemoQr(payload: ticket.qrPayload),
          ),
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'Vé mô phỏng · Không có giá trị vào cổng',
        textAlign: TextAlign.center,
        style: _meta,
      ),
    ],
  );

  static const _meta = TextStyle(
    fontSize: 10.5,
    height: 1.39,
    color: StelliaPalette.secondaryText,
  );
}

class _PassHeader extends StatelessWidget {
  const _PassHeader({required this.material, required this.label});
  final TicketMaterial material;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      StelliaStar(size: 15, color: material.accent),
      const SizedBox(width: 7),
      const Expanded(
        child: Text(
          StelliaEvent.brand,
          style: TextStyle(
            letterSpacing: 3,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Text(
        label,
        style: StelliaType.caption.copyWith(
          color: material.accent,
          fontSize: 9,
          letterSpacing: 1.7,
        ),
      ),
    ],
  );
}

class DemoQr extends StatefulWidget {
  const DemoQr({required this.payload, super.key});
  final String payload;

  @override
  State<DemoQr> createState() => _DemoQrState();
}

class _DemoQrState extends State<DemoQr> {
  late QrImage _image = _makeImage();

  QrImage _makeImage() => QrImage(
    QrCode(
      payload: QrPayload.fromString(widget.payload),
      errorCorrectLevel: QrErrorCorrectLevel.medium,
    ),
  );

  @override
  void didUpdateWidget(DemoQr oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.payload != oldWidget.payload) _image = _makeImage();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Mã QR vé mô phỏng',
    child: RepaintBoundary(
      child: CustomPaint(
        size: const Size.square(158),
        painter: _QrModules(_image),
      ),
    ),
  );
}

class _QrModules extends CustomPainter {
  const _QrModules(this.image);
  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final cell = (size.shortestSide / (image.moduleCount + 8)).floorToDouble();
    final edge = cell * image.moduleCount;
    final inset = ((size.width - edge) * .5).floorToDouble();
    final ink = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var y = 0; y < image.moduleCount; y++) {
      for (var x = 0; x < image.moduleCount; x++) {
        if (image.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(inset + x * cell, inset + y * cell, cell, cell),
            ink,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrModules oldDelegate) => image != oldDelegate.image;
}

class _PassOutline extends CustomClipper<Path> {
  const _PassOutline();

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(22)),
    )
    ..addOval(Rect.fromCircle(center: Offset(0, size.height - 93), radius: 8))
    ..addOval(
      Rect.fromCircle(center: Offset(size.width, size.height - 93), radius: 8),
    );

  @override
  bool shouldReclip(_PassOutline oldClipper) => false;
}

class _Foil extends CustomPainter {
  _Foil(this.material, this.pose) : super(repaint: pose);
  final TicketMaterial material;
  final ValueNotifier<Offset> pose;
  final _paint = Paint()..blendMode = BlendMode.screen;

  @override
  void paint(Canvas canvas, Size size) {
    final point = pose.value;
    // The band shifts in the same direction as the virtual surface normal.
    final axis = .45 + point.dx * .63;
    final spread = material == TicketMaterial.lunar ? .37 : .27;
    final sheen = size.width * spread;
    final heat =
        material.reflectivity * (.41 + point.distance.clamp(0, 1) * .55);
    final end = Offset(
      size.width * axis + sheen,
      size.height * (.21 + point.dy * .40),
    );
    final start = Offset(end.dx - sheen * 2, end.dy + size.height * .23);
    final shape = Rect.fromLTWH(0, 0, size.width, size.height * .8);
    _paint.shader = LinearGradient(
      colors: [
        material.metal.withValues(alpha: 0),
        material.foil.withValues(alpha: heat * .39),
        material.light.withValues(alpha: heat * .73),
        material.foil.withValues(alpha: heat * .32),
        material.metal.withValues(alpha: 0),
      ],
      stops: const [0, .36, .51, .65, 1],
      begin: Alignment(
        start.dx / shape.width * 2 - 1,
        start.dy / shape.height * 2 - 1,
      ),
      end: Alignment(
        end.dx / shape.width * 2 - 1,
        end.dy / shape.height * 2 - 1,
      ),
    ).createShader(shape);
    canvas.drawRect(shape, _paint);
  }

  @override
  bool shouldRepaint(_Foil oldDelegate) =>
      material != oldDelegate.material || pose != oldDelegate.pose;
}

class _Engraving extends CustomPainter {
  const _Engraving(this.material, this.reverse);
  final TicketMaterial material;
  final bool reverse;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1.2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.45;
    paint.shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [material.light, material.metal, material.accent, material.base],
      stops: const [0, .32, .72, 1],
    ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(21)),
      paint,
    );
    paint
      ..strokeWidth = .65
      ..shader = null
      ..color = material.accent.withValues(alpha: .34);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(4.3), const Radius.circular(17)),
      paint,
    );
    if (reverse) return;
    final width = size.width;
    final height = size.height;
    paint.color = material.accent.withValues(alpha: .16);
    switch (material) {
      case TicketMaterial.orbit:
        canvas.save();
        canvas.translate(width * .5, height * .29);
        canvas.rotate(-.32);
        for (final radius in [.38, .44, .50]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: width * radius * 2,
              height: width * radius * .75,
            ),
            paint,
          );
        }
        canvas.restore();
      case TicketMaterial.lunar:
        for (var i = 1; i <= 3; i++) {
          final center = Offset(width * .50, height * .29);
          final radius = width * (.25 + i * .027);
          canvas.drawCircle(center, radius, paint);
        }
      case TicketMaterial.star:
        for (var i = 0; i < 19; i++) {
          final x = (i * .173 % 1) * (width - 23) + 10;
          final y = (i * .419 % 1) * height * .51 + 17;
          canvas.drawCircle(Offset(x, y), (i % 3 + 1) * .45, paint);
          if (i.isEven) {
            canvas.drawLine(Offset(x, y), Offset(x + 7, y - 4), paint);
          }
        }
        paint.color = material.accent.withValues(alpha: .06);
        for (var y = 14.0; y < height * .57; y += 4) {
          canvas.drawLine(
            Offset(9, y),
            Offset(width - 9, y - math.min(11, y)),
            paint,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_Engraving oldDelegate) =>
      material != oldDelegate.material || reverse != oldDelegate.reverse;
}

class _Perforation extends CustomPainter {
  const _Perforation(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .60)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 7) {
      canvas.drawLine(
        Offset(x, .5),
        Offset(math.min(x + 3, size.width), .5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Perforation oldDelegate) => color != oldDelegate.color;
}
