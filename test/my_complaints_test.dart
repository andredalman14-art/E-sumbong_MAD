import 'dart:io';
import 'support/resident_fixture.dart';
import 'dart:math' as math;

import 'package:baryolink_auth/screens/home/dashboard.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(prepareResidentFixture);
  testWidgets('incident clock uses AM and PM and saves exact minutes',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('complaint_time_');
    addTearDown(directory.deleteSync);
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        pathProvider, (_) async => directory.path);
    addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
      home: Dashboard(complaintService: FixtureComplaintService()),
    ));

    await tester.tap(find.text('Complaints'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Create a new complaint'));
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('Noise'));
    await tester.scrollUntilVisible(find.text('Continue'), 100);
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
        .onPressed!();
    await tester.pumpAndSettle();

    final input = find.descendant(
      of: find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Time of Incident',
      ),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(input);
    await tester.tap(input);
    await tester.pumpAndSettle();

    final dialog = find.byType(TimePickerDialog);
    expect(dialog, findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    await tester.tap(find.text('PM'));
    await tester.pumpAndSettle();
    final dial = find.descendant(
      of: dialog,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is GestureDetector &&
            widget.onPanStart != null &&
            widget.child is CustomPaint,
      ),
    );
    final center = tester.getCenter(dial);
    final radius = tester.getSize(dial).width * .38;
    await tester.tapAt(center - Offset(0, radius)); // 12 o'clock
    await tester.pumpAndSettle();
    const minute = 17;
    const angle = minute * math.pi / 30;
    final start = center - Offset(0, radius);
    final minutePosition =
        center + Offset(radius * math.sin(angle), -radius * math.cos(angle));
    await tester.dragFrom(start, minutePosition - start);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextFormField>(input).controller!.text, '12:17 PM');
  });

  testWidgets('complaint form preserves category and details through review',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: Dashboard(complaintService: FixtureComplaintService()),
    ));
    await tester.tap(find.text('Complaints'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Create a new complaint'));
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    expect(find.text('Profile'), findsNothing);
    await tester.scrollUntilVisible(find.text('Continue'), 120);
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('Select a category to continue.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Noise'), -120);
    await tester.tap(find.text('Noise'));
    await tester.scrollUntilVisible(find.text('Safety'), 120);
    await tester.tap(find.text('Safety'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Continue'), 120);
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
        .onPressed!();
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
    tester.widget<TextFormField>(fields.at(6)).controller!.text =
        'Main Street crossing';
    await tester.ensureVisible(review);
    await tester.pumpAndSettle();
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('STEP 3 OF 3'), findsOneWidget);
    expect(find.text('Safety'), findsOneWidget);
    for (final value in edits.values) {
      expect(find.text(value), findsOneWidget);
    }
    expect(find.textContaining(date), findsOneWidget);
    expect(find.textContaining(time), findsOneWidget);

    final submit = find.text('Submit Complaint');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit Complaint')).onPressed!();
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('Complaint Submitted'), findsOneWidget);
    await tester.ensureVisible(find.text('Track My Complaint'));
    await tester.tap(find.text('Track My Complaint'));
    await tester.pumpAndSettle();
    expect(find.text('My Complaints'), findsOneWidget);
  });
  testWidgets('complaint filters, details and reports at phone width',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: Dashboard(complaintService: FixtureComplaintService()),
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
    expect(find.text('February'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
  });
}
