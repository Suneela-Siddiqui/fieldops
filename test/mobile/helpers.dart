import 'dart:io';

import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A typical phone screen.
const phone = Size(390, 844);

/// Pumps the Android / iOS app (customers and technicians get the phone app).
Future<void> pumpMobile(WidgetTester tester, AppState state) async {
  tester.view.physicalSize = phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FieldOpsApp(state: state, mobile: true));
  await tester.pumpAndSettle();
}

/// Load the bundled fonts so layout checks match a real device.
Future<void> loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync())));
    }
    await loader.load();
  }

  await load('PlusJakartaSans', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) 'PlusJakartaSans-$w.ttf',
  ]);
  await load('IBMPlexMono', ['IBMPlexMono-Regular.ttf', 'IBMPlexMono-Medium.ttf']);
}
