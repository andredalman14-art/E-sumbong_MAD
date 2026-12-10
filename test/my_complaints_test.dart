import 'package:baryolink_auth/screens/home/dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('complaint form preserves category and details through review',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: const Dashboard(),
    ));
    await tester.tap(find.text('Complaints'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Create a new complaint'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    expect(find.text('Profile'), findsNothing);
    await tester.scrollUntilVisible(find.text('Continue'), 120);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Select a category to continue.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Noise'), -120);
    await tester.tap(find.text('Noise'));
    await tester.scrollUntilVisible(find.text('Safety'), 120);
    await tester.tap(find.text('Safety'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Continue'), 120);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 3'), findsOneWidget);
    expect(find.text('Complaint information'), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(11));
    final resident = [
      'Maria L. Santos',
      '09XX XXX XXXX',
      '124 Mabini Street, Barangay Poblacion',
      'Purok 4'
    ];
    for (var i = 0; i < resident.length; i++) {
      expect(tester.widget<TextFormField>(fields.at(i)).controller!.text,
          resident[i]);
    }
    final edits = {
      0: 'Rosa Reyes',
      1: '0917 555 0100',
      2: '10 Sampaguita Street',
      3: 'Purok 2',
      6: 'Main Street crossing',
      7: 'Nearby shop owner',
      8: 'The streetlight stopped working.',
      9: 'Loud music from a nearby residence',
      10: 'Every weekend evening',
    };
    for (final edit in edits.entries) {
      await tester.ensureVisible(fields.at(edit.key));
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(edit.key), edit.value);
    }
    final review = find.text('Review Complaint');
    await tester.ensureVisible(review);
    await tester.pumpAndSettle();
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsNWidgets(3));
    expect(find.text('STEP 2 OF 3'), findsOneWidget);

    for (final entry in {4: DatePickerDialog, 5: TimePickerDialog}.entries) {
      await tester.ensureVisible(fields.at(entry.key));
      await tester.pumpAndSettle();
      await tester.tap(fields.at(entry.key));
      await tester.pumpAndSettle();
      expect(find.byType(entry.value), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }
    final date = tester.widget<TextFormField>(fields.at(4)).controller!.text;
    final time = tester.widget<TextFormField>(fields.at(5)).controller!.text;
    expect(date, isNotEmpty);
    expect(time, isNotEmpty);

    await tester.ensureVisible(fields.at(6));
    await tester.enterText(fields.at(6), 'Main Street crossing');
    await tester.ensureVisible(review);
    await tester.pumpAndSettle();
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('STEP 3 OF 3'), findsOneWidget);
    expect(find.text('Safety'), findsOneWidget);
    for (final value in [...edits.values, date, time]) {
      expect(find.text(value), findsOneWidget);
    }

    final submit = find.text('Submit complaint');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('My Complaints'), findsOneWidget);
    expect(find.textContaining('0004'), findsOneWidget);
  });
  testWidgets('complaint filters, details and reports at phone width',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: const Dashboard(),
    ));
    await tester.tap(find.text('Complaints'));
    await tester.pumpAndSettle();
    expect(find.text('Verify Account'), findsOneWidget);
    expect(find.text('My Complaints'), findsOneWidget);
    expect(find.text('View details'), findsNWidgets(4));
    await tester.tap(find.text('Active'));
    await tester.pumpAndSettle();
    expect(find.text('BC-2026-0001'), findsOneWidget);
    expect(find.text('BC-2026-0002'), findsOneWidget);
    expect(find.text('BC-2026-0003'), findsNothing);
    await tester.tap(find.text('Resolved').first);
    await tester.pumpAndSettle();
    expect(find.text('View details'), findsNWidgets(2));
    expect(find.text('BC-2026-0003'), findsOneWidget);
    await tester.tap(find.text('View details').first);
    await tester.pumpAndSettle();
    expect(find.text('Property Disputes'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('View My Complaint Reports'));
    await tester.pumpAndSettle();
    expect(find.text('February 2026'), findsOneWidget);
  });
}
