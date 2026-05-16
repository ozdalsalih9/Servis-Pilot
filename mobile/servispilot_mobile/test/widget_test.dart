import 'package:flutter_test/flutter_test.dart';
import 'package:servispilot_mobile/app/app.dart';

void main() {
  testWidgets('bootstrap renders', (tester) async {
    await tester.pumpWidget(const ServisPilotBootstrap());
    expect(find.text('ServisPilot hazirlaniyor'), findsOneWidget);
  });
}
