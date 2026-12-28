import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mobile/helpers.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  Future<AppState> open(WidgetTester tester, Size size, bool mobile, UserRole role) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = AppState()..signIn(role);
    await tester.pumpWidget(FieldOpsApp(state: app, mobile: mobile));
    await tester.pumpAndSettle();
    return app;
  }

  for (final (name, size, mobile, role, title, lands) in [
    ('wide web', const Size(1280, 900), false, UserRole.dispatcher, 'New request from Meridian Ltd', 'Request detail'),
    ('narrow web', const Size(390, 844), false, UserRole.dispatcher, 'New request from Meridian Ltd', 'Request detail'),
    ('phone, customer', const Size(390, 844), true, UserRole.customer, 'Invoice ready', 'INV-4796'),
    ('phone, engineer', const Size(390, 844), true, UserRole.technician, 'New job for you', 'SR-4818'),
  ]) {
    testWidgets('$name: a notification opens what it is about and is read', (tester) async {
      final app = await open(tester, size, mobile, role);
      await tester.tap(find.byTooltip('Notifications, 1 unread'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('Mark all as read'), findsNothing);
      expect(find.textContaining(lands), findsWidgets);
      expect(app.unreadCount, 0);
    });
  }

  testWidgets('mark all as read', (tester) async {
    await open(tester, const Size(1280, 900), false, UserRole.dispatcher);
    await tester.tap(find.byTooltip('Notifications, 1 unread'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(find.text('Mark all as read'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });
}
