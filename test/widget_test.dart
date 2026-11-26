import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stellia/features/seating/map/seat_map_painter.dart';
import 'package:stellia/main.dart' as app;

void main() {
  testWidgets('Launches the venue preview with one map painter', (
    tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.text('Chọn vị trí'), findsOneWidget);
    expect(find.text('200 vị trí'), findsOneWidget);
    expect(find.text('2.800.000 ₫'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is SeatMapPainter,
      ),
      findsOneWidget,
    );
  });
}
