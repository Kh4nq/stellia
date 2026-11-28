import 'package:material_ui/material_ui.dart';

import '../features/seating/data/venue.dart';

enum TicketMaterial {
  orbit(
    'Moonlight Glass',
    'assets/event/duong.webp',
    Color(0xFFB6E8FA),
    Color(0xFF315E84),
    Color(0xFF11263A),
    Color(0xFFB4DFFB),
    Color(0xFFABD8DF),
    .69,
  ),
  lunar(
    'Celestial Platinum',
    'assets/event/among-the-stars.webp',
    Color(0xFFF5CCE7),
    Color(0xFF78588F),
    Color(0xFF292038),
    Color(0xFFFAF1FF),
    Color(0xFFE4AAE6),
    .91,
  ),
  star(
    'Stardust Silver',
    'assets/event/congb.webp',
    Color(0xFFD3DFF1),
    Color(0xFF4D637E),
    Color(0xFF192337),
    Color(0xFFF0F5FF),
    Color(0xFF9EB4DA),
    .46,
  );

  const TicketMaterial(
    this.finish,
    this.artwork,
    this.accent,
    this.metal,
    this.base,
    this.light,
    this.foil,
    this.reflectivity,
  );

  final String finish;
  final String artwork;
  final Color accent;
  final Color metal;
  final Color base;
  final Color light;
  final Color foil;
  final double reflectivity;

  static TicketMaterial forZone(SeatZone zone) => switch (zone) {
    SeatZone.standing => orbit,
    SeatZone.vip => lunar,
    SeatZone.standard => star,
  };

  LinearGradient get surface => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [base, metal, base],
    stops: const [0, .55, 1],
  );
}

class TicketArtwork extends StatelessWidget {
  const TicketArtwork({required this.material, super.key});
  final TicketMaterial material;

  @override
  Widget build(BuildContext context) {
    final artwork = Image.asset(
      material.artwork,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    if (material != TicketMaterial.star) return artwork;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        .26,
        .53,
        .10,
        0,
        0,
        .28,
        .57,
        .11,
        0,
        0,
        .32,
        .61,
        .12,
        0,
        4,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: artwork,
    );
  }
}
