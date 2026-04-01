import 'package:flutter_test/flutter_test.dart';
import 'package:ui_exposure/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SocialMartApp());
    expect(find.text('SocialMart'), findsOneWidget);
  });
}
