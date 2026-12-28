import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/app/router.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'mobile/helpers.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  for (final (name, size, mobile) in [
    ('web', const Size(1280, 1400), false),
    ('phone', const Size(390, 844), true),
  ]) {
    Future<AppState> open(WidgetTester tester, String id, UserRole role) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = AppState()..signIn(role);
      await tester.pumpWidget(FieldOpsApp(state: app, mobile: mobile));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(AppRoutes.request(id));
      await tester.pumpAndSettle();
      return app;
    }

    Future<void> tap(WidgetTester tester, String text) async {
      if (find.text(text).evaluate().isEmpty) {
        await tester.scrollUntilVisible(find.text(text), 200, scrollable: find.byType(Scrollable).first);
      }
      await tester.ensureVisible(find.text(text).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    testWidgets('$name: a customer cancels a request, with a reason', (tester) async {
      final app = await open(tester, 'SR-4821', UserRole.customer);
      await tap(tester, 'Cancel request');
      await tap(tester, 'Cancel request'); // the dialog's button
      expect(find.text('Enter a reason.'), findsOneWidget);
      expect(app.byId('SR-4821')!.status, RequestStatus.newRequest);
      await tester.enterText(find.byType(TextFormField), 'Working again');
      await tap(tester, 'Cancel request');
      expect(app.byId('SR-4821')!.status, RequestStatus.cancelled);
      expect(find.text('Working again'), findsOneWidget);
      expect(find.text('Cancel request'), findsNothing);
    });

    testWidgets('$name: a customer reopens a repair that did not hold', (tester) async {
      final app = await open(tester, 'SR-4796', UserRole.customer);
      await tap(tester, 'Still not fixed?');
      await tester.enterText(find.byType(TextFormField), 'Leaking again');
      await tap(tester, 'Reopen request');
      final r = app.byId('SR-4796')!;
      expect(r.status, RequestStatus.newRequest);
      expect(r.isUnassigned, isTrue);
      expect(app.invoices, hasLength(1), reason: 'the first visit is still owed');
    });
  }

  testWidgets('closed requests offer dispatch nothing the server would refuse', (tester) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = AppState()..signIn(UserRole.dispatcher);
    await tester.pumpWidget(FieldOpsApp(state: app));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(AppRoutes.request('SR-4796'));
    await tester.pumpAndSettle();
    expect(find.text('Reassign'), findsNothing);
    expect(find.text('Add note'), findsNothing);
    expect(find.text('Suggested technicians'), findsNothing);
    expect(find.text('Reopen request'), findsOneWidget);
  });
}
