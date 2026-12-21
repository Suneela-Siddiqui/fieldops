import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('customers get the phone app with their requests and a bottom bar', (tester) async {
    final state = AppState()..signIn(UserRole.customer);
    await pumpMobile(tester, state);

    expect(find.text('My requests'), findsWidgets);
    final open = state.visibleRequests.where((r) => r.status.isOpen).length;
    expect(find.text('Meridian Ltd · $open open'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    // PRACFIELD-41: tabs filter the list.
    expect(find.text('SR-4821'), findsOneWidget);
    await tester.tap(find.textContaining('Resolved '));
    await tester.pumpAndSettle();
    expect(find.text('SR-4821'), findsNothing);
    for (final r in state.visibleRequests.where((r) => !r.status.isOpen)) {
      expect(find.text(r.id), findsOneWidget);
    }
    expect(find.text('Report a fault'), findsOneWidget);

    await tester.tap(find.text('Equipment'));
    await tester.pumpAndSettle();
    expect(find.text('My equipment'), findsOneWidget);
  });

  testWidgets('technicians get the phone app with their jobs', (tester) async {
    final state = AppState()..signIn(UserRole.technician);
    await pumpMobile(tester, state);

    expect(find.text('3 jobs today'), findsOneWidget);
    expect(find.text('JO'), findsOneWidget);

    // PRACFIELD-45: booked visit first and marked Next, finished jobs last.
    expect(find.text('Next'), findsWidgets);
    expect(find.text('14:00'), findsWidgets);
    expect(find.text('Parts hold'), findsOneWidget);
    expect(find.text('Done'), findsWidgets);
    expect(find.text('Open job'), findsNWidgets(2));
    final top = tester.getTopLeft(find.text('SR-4818')).dy;
    expect(top, lessThan(tester.getTopLeft(find.text('SR-4807')).dy));
    expect(tester.getTopLeft(find.text('SR-4807')).dy, lessThan(tester.getTopLeft(find.text('SR-4796')).dy));
  });

  testWidgets('dispatchers keep the console on a phone', (tester) async {
    final state = AppState()..signIn(UserRole.dispatcher);
    await pumpMobile(tester, state);

    expect(find.text('Queue'), findsWidgets);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('sign out from the account sheet', (tester) async {
    final state = AppState()..signIn(UserRole.customer);
    await pumpMobile(tester, state);

    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Priya Raman'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(state.signedIn, isFalse);
  });
}
