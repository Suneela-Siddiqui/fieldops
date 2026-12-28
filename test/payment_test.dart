import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/billing.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mobile/helpers.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  for (final (name, size, mobile) in [
    ('web', const Size(1280, 1400), false),
    ('phone', const Size(390, 844), true),
  ]) {
    testWidgets('$name: a payment is reported, sent back, reported again and confirmed', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = AppState()..signIn(UserRole.customer);
      await tester.pumpWidget(FieldOpsApp(state: app, mobile: mobile));
      await tester.pumpAndSettle();

      Future<void> tap(String text) async {
        final target = find.text(text).hitTestable();
        if (target.evaluate().isEmpty) await tester.ensureVisible(find.text(text).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(text).hitTestable().first);
        await tester.pumpAndSettle();
      }

      Future<void> showAs(UserRole role) async {
        app.signIn(role);
        await tester.pumpAndSettle();
        await tap('Invoices');
      }

      Future<void> pay() async {
        await tap('Pay £303.60');
        expect(find.text('00-00-00 12345678'), findsOneWidget);
        expect(app.invoices.single.status, PaymentStatus.due, reason: 'opening the page pays nothing');
        await tap("I've sent the transfer");
        await tap('Submit payment');
        expect(find.text("We're checking your payment"), findsOneWidget);
        await tap('Back to invoices');
        expect(find.text('Being checked'), findsOneWidget);
        expect(find.text('Pay £303.60'), findsNothing);
      }

      await tap('Invoices');
      await pay();

      await showAs(UserRole.dispatcher);
      await tap('Not received');
      await tap('Send back');
      expect(find.text('Enter a reason.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).last, 'Wrong amount');
      await tap('Send back');

      await showAs(UserRole.customer);
      expect(find.textContaining('Wrong amount'), findsOneWidget);
      await pay();

      await showAs(UserRole.dispatcher);
      await tap('Confirm payment');
      await tap('Money received');

      await showAs(UserRole.customer);
      expect(find.text('Paid'), findsOneWidget);
      await tap('View receipt');
      expect(find.text('Total paid'), findsOneWidget);
    });
  }

  testWidgets('without bank details the customer is told to get in touch', (tester) async {
    final app = _NoDetails()..signIn(UserRole.customer);
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FieldOpsApp(state: app));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invoices'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay £303.60'));
    await tester.pumpAndSettle();
    expect(find.text("You can't pay this yet"), findsOneWidget);
    expect(find.text("I've sent the transfer"), findsNothing);
  });
}

class _NoDetails extends AppState {
  @override
  PaymentDetails? get paymentDetails => null;
}
