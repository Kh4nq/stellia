import 'package:material_ui/material_ui.dart';

import 'design/stellia_style.dart';
import 'features/booking/booking_repository.dart';
import 'features/event/event_flow.dart';

final stelliaTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: StelliaPalette.lavender,
    brightness: Brightness.dark,
    surface: StelliaPalette.panel,
  ),
  scaffoldBackgroundColor: StelliaPalette.midnight,
  fontFamily: StelliaType.sans,
);

class StelliaApp extends StatelessWidget {
  const StelliaApp({this.bookingRepository, super.key});

  final BookingRepository? bookingRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stellia',
      debugShowCheckedModeBanner: false,
      theme: stelliaTheme,
      home: EventFlow(bookingRepository: bookingRepository),
    );
  }
}
