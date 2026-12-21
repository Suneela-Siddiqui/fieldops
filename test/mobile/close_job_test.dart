import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Future<void> _openClose(WidgetTester tester, AppState state) async {
  await pumpMobile(tester, state);
  await tester.tap(find.text('SR-4818'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Close the job'));
  await tester.pumpAndSettle();
  expect(find.text('Complete visit'), findsOneWidget);
}

Future<void> _sign(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
  await tester.pumpAndSettle();
  final pad = tester.getCenter(find.byKey(const ValueKey('signature-pad')));
  final g = await tester.startGesture(pad - const Offset(60, 0));
  for (var i = 1; i <= 6; i++) {
    await g.moveBy(Offset(20, i.isEven ? 12 : -12));
  }
  await g.up();
  await tester.pump();
}

void main() {
  setUpAll(loadFonts);

  testWidgets('fixed: needs the checklist and a signature, then closes the job', (tester) async {
    final state = AppState()..signIn(UserRole.technician);
    state.startJob('SR-4818');
    await _openClose(tester, state);

    await tester.enterText(find.byType(TextField).first, 'Replaced the expansion vessel and repressurised to 1.5 bar.');
    await tester.tap(find.text('Submit and close job'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Finish the checklist first'), findsOneWidget);
    expect(find.text('Ask the customer to sign.'), findsOneWidget);

    for (final c in state.byId('SR-4818')!.category.checklist) {
      state.setCheck('SR-4818', c.label, true);
    }
    await tester.enterText(find.byType(TextField).at(1), 'Ade Mensah');
    await _sign(tester);
    await tester.tap(find.byTooltip('Add after photo'));
    await tester.pump();

    await tester.tap(find.text('Submit and close job'));
    await tester.pumpAndSettle();

    final r = state.byId('SR-4818')!;
    expect(r.status, RequestStatus.resolved);
    expect(r.timeline.last.title, 'Fixed on this visit');
    expect(r.timeline.last.body, contains('Signed off by Ade Mensah.'));
    expect(r.attachments.last.caption, 'after photo');
    expect(find.text('3 jobs today'), findsOneWidget);
  });

  testWidgets('needs parts: no signature, job goes on parts hold', (tester) async {
    final state = AppState()..signIn(UserRole.technician);
    state.startJob('SR-4818');
    await _openClose(tester, state);

    await tester.tap(find.text('Needs parts — return visit'));
    await tester.pumpAndSettle();
    expect(find.text('Customer sign-off'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Expansion vessel failed, ordered a replacement.');
    await tester.tap(find.text('Submit and put on parts hold'));
    await tester.pumpAndSettle();

    expect(state.byId('SR-4818')!.status, RequestStatus.partsHold);
  });
}
