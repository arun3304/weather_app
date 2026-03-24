import 'package:flutter_test/flutter_test.dart';
import 'package:weather_ai_app/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const WeatherAIApp());
    // Verify the app renders without crashing
    expect(find.text('Search city...'), findsOneWidget);
  });
}
