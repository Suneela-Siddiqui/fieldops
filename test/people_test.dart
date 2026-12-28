import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/app/router.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:fieldops_app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'mobile/helpers.dart' show loadFonts, pumpMobile;

Future<AppState> _open(WidgetTester tester, Section section, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = AppState()..signIn(UserRole.dispatcher);
  await tester.pumpWidget(FieldOpsApp(state: app));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(AppRoutes.section(section));
  await tester.pumpAndSettle();
  return app;
}

Future<void> _press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _field(String label) =>
    find.descendant(of: find.widgetWithText(LabeledField, label), matching: find.byType(TextFormField));
Finder _button(String label) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(ElevatedButton, label));

void main() {
  setUpAll(loadFonts);

  for (final size in [const Size(1280, 900), const Size(390, 844)]) {
    final at = 'at ${size.width.round()}px';

    testWidgets('dispatch adds and edits an engineer $at', (tester) async {
      final app = await _open(tester, Section.technicians, size);
      await _press(tester, find.text('Add engineer'));
      await _press(tester, _button('Add engineer'));
      expect(find.text('Enter your name.'), findsNothing);
      expect(find.text('Enter a name.'), findsOneWidget);
      expect(app.technicians, hasLength(3));

      await tester.enterText(_field('Full name'), 'Alex Morgan');
      await tester.enterText(_field('Email they will sign in with'), 'alex@example.com');
      await tester.enterText(_field('Skills (optional)'), 'HVAC, , Boilers');
      await _press(tester, _button('Add engineer'));
      expect(app.technicians.last.skills, ['HVAC', 'Boilers']);
      expect(find.text('No login yet. Ask them to create an account with alex@example.com.'), findsOneWidget);

      await _press(tester, find.byTooltip('Edit Joseph Okafor'));
      expect(find.text('Email they will sign in with'), findsNothing, reason: 'he already signs in');
      await tester.enterText(_field('Phone (optional)'), '123');
      await _press(tester, _button('Save'));
      expect(app.technicians.first.phone, '123');
      expect(app.technicians, hasLength(4));
    });

    testWidgets('dispatch adds a customer, a contact and edits both $at', (tester) async {
      final app = await _open(tester, Section.customers, size);
      await _press(tester, find.text('Add customer'));
      await tester.enterText(_field('Company'), 'meridian ltd');
      await tester.enterText(_field('Contact name'), 'Nina Patel');
      await _press(tester, _button('Add customer'));
      expect(find.text('You already have a customer called meridian ltd.'), findsOneWidget);

      await tester.enterText(_field('Company'), 'Orchard Foods');
      await _press(tester, _button('Add customer'));
      expect(app.customers.last.name, 'Orchard Foods');
      expect(app.customers.last.contacts.single.name, 'Nina Patel');

      await _press(tester, find.byTooltip('Edit Nina Patel'));
      await tester.enterText(_field('Job title (optional)'), 'Owner');
      await _press(tester, _button('Save'));
      expect(find.text('Nina Patel · Owner'), findsOneWidget);

      await _press(tester, find.byTooltip('Edit Orchard Foods'));
      await tester.enterText(_field('Company'), 'Orchard Ltd');
      await _press(tester, _button('Save'));
      expect(find.text('Orchard Ltd'), findsOneWidget);
    });
  }

  testWidgets('a new engineer creates an account on the phone without a company', (tester) async {
    await pumpMobile(tester, AppState());
    await tester.tap(find.text('Sign in with your ID'));
    await tester.pumpAndSettle();
    await _press(tester, find.text('First time here? Create your account'));
    expect(find.text('Use the email your dispatcher added for you.'), findsOneWidget);
    expect(find.text('Company'), findsNothing);
  });
}
