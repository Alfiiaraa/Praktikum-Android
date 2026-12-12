import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneytrack/app/app.dart';

void main() {
  testWidgets('MoneyTrackApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MoneyTrackApp()));
    expect(find.text('Home'), findsWidgets);
  });
}