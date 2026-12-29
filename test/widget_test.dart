import 'package:flutter_test/flutter_test.dart';
import 'package:fakerni/main.dart';
import 'package:fakerni/services/app_state.dart';

void main() {
  testWidgets('FakerniApp builds splash screen initially', (WidgetTester tester) async {
    final state = AppState();
    await tester.pumpWidget(FakerniApp(state: state));
    expect(find.text('فكرني'), findsOneWidget);
  });
}
