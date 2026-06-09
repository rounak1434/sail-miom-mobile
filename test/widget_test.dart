import 'package:flutter_test/flutter_test.dart';

import 'package:miom_electrical/app.dart';

void main() {
  testWidgets('App boots and shows splash branding', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    expect(find.text('SAIL'), findsOneWidget);
  });
}
