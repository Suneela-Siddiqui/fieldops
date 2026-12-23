import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:fieldops_app/widgets/common.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  // PRACFIELD-64
  testWidgets('the phone sign in and the dispatcher header show the logo', (tester) async {
    await pumpMobile(tester, AppState());
    expect(tester.getSize(find.byType(LogoMark)), const Size.square(44));

    await tester.pumpWidget(const SizedBox());
    await pumpMobile(tester, AppState()..signIn(UserRole.dispatcher));
    expect(tester.getSize(find.byType(LogoMark)), const Size.square(28));
  });
}
