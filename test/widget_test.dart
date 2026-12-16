import 'package:flutter_test/flutter_test.dart';
import 'package:perbaikidiri_hub/main.dart';

void main() {
  testWidgets('PerbaikiDiriApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const PerbaikiDiriApp());

    // Verify splash view text is present.
    expect(find.text('PerbaikiDiri'), findsOneWidget);
  });
}
