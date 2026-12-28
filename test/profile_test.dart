import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:fieldops_app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mobile/helpers.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  for (final (name, size, mobile, role) in [
    ('wide web', const Size(1280, 900), false, UserRole.dispatcher),
    ('narrow web', const Size(390, 844), false, UserRole.dispatcher),
    ('phone, customer', const Size(390, 844), true, UserRole.customer),
    ('phone, engineer', const Size(390, 844), true, UserRole.technician),
  ]) {
    testWidgets('$name: edit my profile and password', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = AppState()..signIn(role);
      await tester.pumpWidget(FieldOpsApp(state: app, mobile: mobile));
      await tester.pumpAndSettle();

      Finder field(String label) =>
          find.descendant(of: find.widgetWithText(LabeledField, label), matching: find.byType(TextFormField));
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      if (size.width > 600) {
        await tap(find.byTooltip('My profile'));
      } else {
        await tap(find.byTooltip('Account'));
        await tap(find.text('My profile'));
      }
      await tester.enterText(field('Your name'), '');
      await tap(find.widgetWithText(ElevatedButton, 'Save'));
      expect(find.text('Enter your name.'), findsOneWidget);

      await tap(find.text('Change password'));
      await tester.enterText(field('Current password'), 'old');
      await tester.enterText(field('New password'), 'short');
      await tap(find.widgetWithText(ElevatedButton, 'Save').last);
      expect(find.text('Current password'), findsOneWidget, reason: 'a weak password is refused');
      await tester.enterText(field('New password'), 'Fieldops2027!x');
      await tap(find.widgetWithText(ElevatedButton, 'Save').last);
      expect(find.text('Current password'), findsNothing);

      await tester.enterText(field('Your name'), 'Dana Reed');
      await tester.enterText(field('Phone'), '0123');
      await tap(find.widgetWithText(ElevatedButton, 'Save'));
      expect((app.userName, app.userPhone, app.userInitials), ('Dana Reed', '0123', 'DR'));
      expect(find.text('My profile'), findsNothing);
    });
  }
}
