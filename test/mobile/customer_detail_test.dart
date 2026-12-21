import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('customer follows a request: engineer, facts, progress and a note', (tester) async {
    final state = AppState()..signIn(UserRole.customer);
    state.assign('SR-4821', Technician.roster.first);
    state.startJob('SR-4821', at: DateTime(2026, 9, 22, 13, 5));
    await pumpMobile(tester, state);

    await tester.tap(find.text('SR-4821'));
    await tester.pumpAndSettle();

    expect(find.text('Rooftop unit'), findsOneWidget);
    expect(find.text('Joseph Okafor'), findsOneWidget);
    expect(find.text('Arrived 13:05 · HVAC engineer'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Urgent'), findsOneWidget);
    expect(find.text('Engineer assigned'), findsOneWidget);
    expect(find.text('Engineer on site'), findsOneWidget);
    expect(find.text('Repair complete'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Gate code is 4410.');
    await tester.tap(find.byTooltip('Send note'));
    await tester.pumpAndSettle();
    expect(state.byId('SR-4821')!.timeline.last.body, 'Gate code is 4410.');
    expect(find.text('Gate code is 4410.'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Report a fault'), findsOneWidget);
  });

  testWidgets('an unassigned request says dispatch is choosing an engineer', (tester) async {
    await pumpMobile(tester, AppState()..signIn(UserRole.customer));
    await tester.tap(find.text('SR-4821'));
    await tester.pumpAndSettle();
    expect(find.text('A dispatcher is choosing the right engineer for this job.'), findsOneWidget);
    expect(find.text('Call'), findsNothing);
  });
}
