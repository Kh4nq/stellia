import 'package:material_ui/material_ui.dart';

import 'features/seating/seat_map_screen.dart';

class StelliaApp extends StatelessWidget {
  const StelliaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stellia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB9AFEA),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF121425),
      ),
      home: const SeatMapScreen(),
    );
  }
}
