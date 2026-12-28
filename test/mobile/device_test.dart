import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/app/device.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// A device whose dialer and maps open, and whose camera can be cancelled.
class _FakeDevice extends DeviceActions {
  final calls = <String>[];
  final maps = <String>[];
  bool cancel = false;

  @override
  Future<PickedPhoto?> pickPhoto({required bool camera}) async => cancel ? null : const PickedPhoto('PXL_001.jpg', 3.1);

  @override
  Future<bool> call(String phone) async {
    calls.add(phone);
    return true;
  }

  @override
  Future<bool> email(String address) async => true;

  @override
  Future<bool> openMaps(String address) async {
    maps.add(address);
    return true;
  }
}

Future<void> _pump(WidgetTester tester, AppState state, DeviceActions device) async {
  tester.view.physicalSize = phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FieldOpsApp(state: state, mobile: true, device: device));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);

  test('tel and maps links', () {
    expect(telUri('+44 7700 900145').toString(), 'tel:+447700900145');
    expect(mapsUri('Kestrel House', TargetPlatform.iOS).toString(), 'https://maps.apple.com/?q=Kestrel+House');
    expect(mapsUri('Kestrel House', TargetPlatform.android).toString(), 'geo:0,0?q=Kestrel+House');
  });

  testWidgets('Call opens the dialer with the engineer number', (tester) async {
    final device = _FakeDevice();
    final state = AppState()..signIn(UserRole.customer);
    state.assign('SR-4821', Technician.roster.first);
    await _pump(tester, state, device);

    await tester.tap(find.text('SR-4821'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Call'));
    await tester.pumpAndSettle();
    expect(device.calls, ['+44 7700 900145']);
    expect(find.textContaining('copied'), findsNothing);
  });

  testWidgets('Navigate opens maps on the site', (tester) async {
    final device = _FakeDevice();
    await _pump(tester, AppState()..signIn(UserRole.technician), device);

    await tester.tap(find.text('Navigate').first);
    await tester.pumpAndSettle();
    expect(device.maps, ['Kestrel House, Plant room, Kestrel House']);
  });

  testWidgets('a picked photo is uploaded under its own name; cancel adds nothing', (tester) async {
    final device = _FakeDevice();
    final state = AppState()..signIn(UserRole.customer);
    await _pump(tester, state, device);

    await tester.tap(find.text('Report a fault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rooftop unit RTU-04'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Blowing warm air since this morning.');
    await tester.tap(find.text('Add photos'));
    await tester.pumpAndSettle();

    device.cancel = true;
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(find.text('Uploaded'), findsNothing);

    device.cancel = false;
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(find.text('PXL_001.jpg'), findsOneWidget);
    expect(find.text('3.1 MB · Camera photo'), findsOneWidget);
  });
}
