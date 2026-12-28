import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/app/router.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'mobile/helpers.dart' show loadFonts;

Future<void> _open(WidgetTester tester, AppState app, String id, {Size size = const Size(1280, 1000)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FieldOpsApp(state: app, mobile: size.width < 600));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(AppRoutes.request(id));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);

  testWidgets('web: a fix needs the checklist, a summary and a name', (tester) async {
    final app = AppState()..signIn(UserRole.technician);
    app.startJob('SR-4818');
    await _open(tester, app, 'SR-4818');
    expect(find.text('Mark resolved'), findsNothing);
    await _tap(tester, 'Finish visit');
    expect(find.textContaining('Finish the checklist first'), findsOneWidget);
    await _tap(tester, 'Close job');
    expect(app.byId('SR-4818')!.status, RequestStatus.onSite);
    await _tap(tester, 'Not yet');

    for (final c in app.byId('SR-4818')!.category.checklist) {
      app.setCheck('SR-4818', c.label, true);
    }
    await tester.pumpAndSettle();
    await _tap(tester, 'Finish visit');
    final fields = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextFormField));
    await tester.enterText(fields.first, '');
    await _tap(tester, 'Close job');
    expect(find.text('Say what you did, in a sentence or two.'), findsOneWidget);
    expect(find.text("Add the customer's name."), findsOneWidget);
    expect(app.byId('SR-4818')!.status, RequestStatus.onSite);

    await tester.enterText(fields.first, 'Replaced the expansion vessel.');
    await tester.enterText(fields.last, 'Ade Mensah');
    await _tap(tester, 'Close job');
    expect(app.byId('SR-4818')!.status, RequestStatus.resolved);
    expect(find.text('What we did'), findsOneWidget);
    expect(find.text('Signed off by Ade Mensah'), findsOneWidget);
  });

  testWidgets('web: needs parts asks for no name and holds the job', (tester) async {
    final app = AppState()..signIn(UserRole.technician);
    app.startJob('SR-4818');
    await _open(tester, app, 'SR-4818');
    await _tap(tester, 'Finish visit');
    await _tap(tester, VisitOutcome.needsParts.label);
    expect(find.text('Signed off by'), findsNothing);
    await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextFormField)),
        'Vessel failed, replacement ordered.');
    await _tap(tester, 'Put on parts hold');
    expect(app.byId('SR-4818')!.status, RequestStatus.partsHold);
  });

  for (final size in [const Size(1280, 1000), const Size(390, 844)]) {
    testWidgets('the customer reads what was done at ${size.width.round()}px', (tester) async {
      await _open(tester, AppState()..signIn(UserRole.customer), 'SR-4796', size: size);
      expect(find.text('What we did'), findsOneWidget);
      expect(find.text('Signed off by Priya Raman'), findsOneWidget);
    });
  }
}
