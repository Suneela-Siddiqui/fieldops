import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/app/device.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<SimulatedDevice> pump(WidgetTester tester, AppState app) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final device = SimulatedDevice();
    await tester.pumpWidget(FieldOpsApp(state: app, device: device));
    await tester.pumpAndSettle();
    return device;
  }

  testWidgets('only customers and dispatchers can start a request', (tester) async {
    final app = AppState()..signIn(UserRole.technician);
    await pump(tester, app);
    expect(find.text('New request'), findsNothing);
    app.signIn(UserRole.dispatcher);
    await tester.pumpAndSettle();
    expect(find.text('New request'), findsOneWidget);
  });

  testWidgets('Call and Email reach the customer', (tester) async {
    final device = await pump(tester, AppState()..signIn(UserRole.dispatcher));
    await tester.tap(find.text('Rooftop unit blowing warm air'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Call'));
    await tester.tap(find.text('Email'));
    await tester.pumpAndSettle();
    expect(device.launched, ['tel:+447700900412', 'mailto:p.raman@meridian.co']);
  });

  testWidgets('Call is hidden when the customer has no phone number', (tester) async {
    const request = ServiceRequest(
      id: 'SR-1',
      title: 'Not cooling',
      description: 'Not cooling',
      category: RequestCategory.hvac,
      equipment: Equipment(tag: 'EQ-22', name: 'Air conditioner'),
      customer: 'Test Company',
      site: 'Main office',
      contact: Contact('Test Customer', 'Customer', '', 'test@example.com'),
      priority: Priority.normal,
      status: RequestStatus.newRequest,
      raised: 'raised 08:12',
      raisedFull: 'today, 08:12',
    );
    await pump(tester, AppState(requests: [request])..signIn(UserRole.dispatcher));
    await tester.tap(find.text(request.title));
    await tester.pumpAndSettle();
    expect(find.text('Call'), findsNothing);
    expect(find.text('Email'), findsOneWidget);
  });
}
