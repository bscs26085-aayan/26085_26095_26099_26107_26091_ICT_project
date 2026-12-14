import 'package:flutter_test/flutter_test.dart';
import 'package:traffic_jams/main.dart';

void main() {
  testWidgets('Home screen shows the app name and destinations',
      (WidgetTester tester) async {
    await tester.pumpWidget(const TrafficJamsApp());

    expect(find.text('Gridlock'), findsOneWidget);
    expect(find.text('Report a jam'), findsOneWidget);
    expect(find.text('Traffic observation'), findsOneWidget);
    expect(find.text('Survey'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
  });
}
