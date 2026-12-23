import 'package:flutter_test/flutter_test.dart';
import 'package:aurel_steps/main.dart';

void main() {
  testWidgets('AUREL renders Today view cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const AurelApp());
    await tester.pump();
    expect(find.text('AUREL'), findsOneWidget);
    expect(find.text('DAILY STEPS'), findsOneWidget);
  });
}
