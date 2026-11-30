import 'package:flutter_test/flutter_test.dart';
import 'package:limusic_for_ios/main.dart';

void main() {
  testWidgets('LimusicApp boots cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const LimusicApp());
    expect(find.text('Limusic iOS'), findsOneWidget);
  });
}
