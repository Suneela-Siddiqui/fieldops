import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('customer signs in on the phone and lands on My requests', (tester) async {
    final state = AppState();
    await pumpMobile(tester, state);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Use fingerprint'), findsOneWidget);

    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(find.text('Hide'), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(state.signedIn, isTrue);
    expect(state.role, UserRole.customer);
    expect(find.text('My requests'), findsWidgets);
  });

  testWidgets('create account needs every field and the terms', (tester) async {
    final state = AppState();
    await pumpMobile(tester, state);

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Company'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your first name.'), findsOneWidget);
    expect(find.text('Choose your company.'), findsOneWidget);
    expect(find.text('Please accept the terms to continue.'), findsOneWidget);
    expect(state.signedIn, isFalse);
  });

  testWidgets('reset password shows Check your email and a resend countdown', (tester) async {
    await pumpMobile(tester, AppState());

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send reset link'));
    await tester.pump();

    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('Resend link · 60s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 13));
    expect(find.text('Resend link · 47s'), findsOneWidget);

    await tester.tap(find.text('Back to sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('engineer signs in with their ID and lands on their jobs', (tester) async {
    final state = AppState();
    await pumpMobile(tester, state);

    await tester.tap(find.text('Sign in with your ID'));
    await tester.pumpAndSettle();
    expect(find.text('FieldOps Engineer'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'ENG-2214'), 'ENG-22');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Engineer IDs look like ENG-2214.'), findsOneWidget);
    expect(state.signedIn, isFalse);

    await tester.enterText(find.widgetWithText(TextFormField, 'ENG-22'), 'eng-2214');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(state.role, UserRole.technician);
    expect(find.text('3 jobs today'), findsOneWidget);
  });
}
