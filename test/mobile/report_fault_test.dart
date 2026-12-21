import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('report a fault: equipment, description, urgency, then submit', (tester) async {
    final state = AppState()..signIn(UserRole.customer);
    await pumpMobile(tester, state);
    final before = state.visibleRequests.length;

    await tester.tap(find.text('Report a fault'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3 · Choose the equipment'), findsOneWidget);

    await tester.tap(find.text('Rooftop unit RTU-04'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3 · Describe the problem'), findsOneWidget);

    // Too short to send.
    await tester.tap(find.text('Add photos'));
    await tester.pumpAndSettle();
    expect(find.text('Add a few words so the engineer knows what to expect.'), findsOneWidget);

    const text = 'Unit is running but blowing warm air since 6am.';
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    expect(find.text('${text.length}/500'), findsOneWidget);

    await tester.tap(find.text('Urgent'));
    await tester.pump();
    expect(find.text('Urgent requests are reviewed by a dispatcher within 30 minutes.'), findsOneWidget);

    await tester.tap(find.text('Add photos'));
    await tester.pumpAndSettle();
    expect(find.text('Step 3 of 3 · Optional but recommended'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(state.visibleRequests.length, before + 1);
    final created = state.visibleRequests.first;
    expect(created.priority, Priority.urgent);
    expect(created.equipment.tag, 'RTU-04');
    expect(created.description, text);
    expect(find.text(created.id), findsWidgets);
  });

  testWidgets('back from step 2 returns to the equipment list', (tester) async {
    await pumpMobile(tester, AppState()..signIn(UserRole.customer));

    await tester.tap(find.text('Report a fault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rooftop unit RTU-04'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Which equipment has the fault?'), findsOneWidget);
  });

  testWidgets('photos upload, a failed one can be retried, then they go with the request', (tester) async {
    final state = AppState()..signIn(UserRole.customer);
    await pumpMobile(tester, state);

    await tester.tap(find.text('Report a fault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rooftop unit RTU-04'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Blowing warm air since this morning.');
    await tester.tap(find.text('Add photos'));
    await tester.pumpAndSettle();
    expect(find.text('Up to 6 photos, 10 MB each'), findsOneWidget);

    await tester.tap(find.text('Take photo'));
    await tester.pump(const Duration(milliseconds: 130));
    expect(find.text('17%'), findsOneWidget);
    expect(find.text('Uploading…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Uploaded'), findsOneWidget);

    await tester.tap(find.text('Choose from library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from library'));
    await tester.pumpAndSettle();
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Retry or remove the photo that failed to send.'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Submit request')).onPressed, isNull);

    await tester.tap(find.text('Connection lost — tap to retry'));
    await tester.pumpAndSettle();
    expect(find.text('Uploaded'), findsNWidgets(3));

    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();
    expect(state.visibleRequests.first.attachments.map((a) => a.fileName),
        ['IMG_4471.jpg', 'IMG_4472.jpg', 'IMG_4473.jpg']);
  });
}
