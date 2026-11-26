import 'package:flutter_test/flutter_test.dart';
import 'package:stellia/main.dart' as app;

void main() {
  testWidgets('Launches Stellia and shows the concert title', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.text('Hẹn giữa những vì sao'), findsOneWidget);
  });
}
