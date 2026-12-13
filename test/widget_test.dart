import 'package:flutter_test/flutter_test.dart';

import 'package:baryolink_auth/app.dart';

void main() {
  testWidgets('application starts on the resident sign-in screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BaryoLinkApp());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(
        find.text('Sign in to submit and track your barangay concerns.'),
        findsOneWidget);
  });
}
