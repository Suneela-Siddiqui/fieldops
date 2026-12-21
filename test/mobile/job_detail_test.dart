import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:fieldops_app/screens/mobile/technician/job_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('job detail: access notes, history, evidence, then Start work', (tester) async {
    final state = AppState()..signIn(UserRole.dispatcher);
    state.assign('SR-4821', Technician.roster.first);
    state.signIn(UserRole.technician);
    await pumpMobile(tester, state);

    await tester.tap(find.text('SR-4821'));
    await tester.pumpAndSettle();

    expect(find.text('SR-4821 · Urgent'), findsOneWidget);
    expect(find.text('Site access'), findsOneWidget);
    expect(find.textContaining('north stairwell'), findsWidgets);
    expect(find.text('3 customer photos'), findsOneWidget);
    expect(find.text('Daikin VRV-IV'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();
    expect(state.byId('SR-4821')!.attachments.length, 4);

    await tester.tap(find.text('Scan serial'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'sn 88 2291 c');
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    expect(find.text('Serial matches the record (SN 88-2291-C).'), findsOneWidget);

    await tester.tap(find.text('Parts'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Run capacitor 45µF');
    await tester.tap(find.byTooltip('One more'));
    await tester.tap(find.text('Add part'));
    await tester.pumpAndSettle();
    expect(state.byId('SR-4821')!.parts.single.quantity, 2);

    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start work'));
    await tester.pumpAndSettle();
    expect(state.byId('SR-4821')!.status, RequestStatus.onSite);
    expect(find.text('Job sheet'), findsOneWidget);
    expect(find.text('Close the job'), findsOneWidget);
  });

  test('access notes come from the report and customer notes', () {
    final notes = accessNotes(AppState().byId('SR-4821')!);
    expect(notes, contains('Roof access is via the north stairwell, key held at reception.'));
    expect(notes.any((n) => n.contains('Second floor offices')), isFalse);
    // The customer's note repeats the report, so it shows once.
    expect(notes, hasLength(1));
  });
}
