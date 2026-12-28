import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Submits a request as a customer and stops on the confirmation.
  Future<AppState> submit(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = AppState()..signIn(UserRole.customer);
    await tester.pumpWidget(FieldOpsApp(state: app));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next: Add photos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();
    expect(find.text('Request submitted!'), findsOneWidget);
    return app;
  }

  testWidgets('Back to requests closes the form and shows the new request', (tester) async {
    final app = await submit(tester);
    await tester.tap(find.text('Back to requests'));
    await tester.pumpAndSettle();
    expect(find.text('Request submitted!'), findsNothing);
    expect(find.text('Next: Add photos'), findsNothing);
    expect(find.text(app.visibleRequests.first.id), findsOneWidget);
  });

  testWidgets('going back after submitting skips the filled-in form', (tester) async {
    await submit(tester);
    expect(find.byType(BackButton), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Request submitted!'), findsNothing);
    expect(find.text('Next: Add photos'), findsNothing);
  });
}
