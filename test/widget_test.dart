import 'package:fieldops_app/app/app_state.dart';
import 'package:fieldops_app/app/router.dart';
import 'package:fieldops_app/main.dart';
import 'package:fieldops_app/models/billing.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:fieldops_app/screens/auth/validators.dart';
import 'package:fieldops_app/screens/console/parts_view.dart';
import 'package:fieldops_app/screens/console/reports_view.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpAt(WidgetTester tester, Size size, AppState state) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FieldOpsApp(state: state));
  await tester.pumpAndSettle();
}

/// Widget tests use a placeholder font by default, which is much wider than
/// the real one. Load the bundled fonts so layout checks are realistic.
Future<void> _loadFonts() async {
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

void main() {
  setUpAll(_loadFonts);

  testWidgets('desktop: sign in as dispatcher, open a request, assign a technician', (tester) async {
    final state = AppState();
    await _pumpAt(tester, const Size(1440, 960), state);

    expect(find.text('Every repair request, from the first photo to the signed-off job.'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    // Sidebar + table layout.
    expect(find.text('SWITCH ROLE · DEMO'), findsOneWidget);
    expect(find.text('TECHNICIAN'), findsOneWidget); // table header
    expect(find.text('Rooftop unit blowing warm air'), findsOneWidget);

    await tester.tap(find.text('Rooftop unit blowing warm air'));
    await tester.pumpAndSettle();
    expect(find.text('Suggested technicians'), findsOneWidget);

    await tester.tap(find.text('Assign').first);
    await tester.pumpAndSettle();
    expect(state.byId('SR-4821')!.technician, 'J. Okafor');
    expect(state.byId('SR-4821')!.status, RequestStatus.assigned);
  });

  testWidgets('phone: customer sees only their requests as cards with a bottom bar', (tester) async {
    final state = AppState();
    await _pumpAt(tester, const Size(390, 844), state);

    await tester.tap(find.text('Customer'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('SWITCH ROLE · DEMO'), findsNothing);
    expect(find.text('Rooftop unit blowing warm air'), findsOneWidget); // Meridian Ltd
    expect(find.text('Walk-in freezer icing on coil'), findsNothing); // Bramble Foods
    expect(tester.takeException(), isNull);
  });

  test('technician only sees their own jobs', () {
    final state = AppState()..signIn(UserRole.technician);
    expect(state.visibleRequests.every((r) => r.technician == AppState.demoTechnician), isTrue);
  });

  test('dispatcher can change priority and it is recorded on the timeline', () {
    final state = AppState()..signIn(UserRole.dispatcher);
    state.setPriority('SR-4802', Priority.urgent);
    final r = state.byId('SR-4802')!;
    expect(r.priority, Priority.urgent);
    expect(r.timeline.last.title, 'Priority raised to Urgent');
  });

  test('SLA state: on track, at risk and overdue; none once resolved', () {
    final now = DateTime.now();
    final state = AppState();
    expect(state.byId('SR-4821')!.slaState(now), SlaState.atRisk); // due in 2h 14m
    expect(state.byId('SR-4818')!.slaState(now), SlaState.overdue); // 25m late
    expect(state.byId('SR-4811')!.slaState(now), SlaState.onTrack); // due in 19h
    for (final item in RequestCategory.plumbing.checklist) {
      state.setCheck('SR-4818', item.label, true);
    }
    state.closeVisit('SR-4818', outcome: VisitOutcome.fixed, summary: 'Recharged the vessel', signedBy: 'Ade Mensah');
    expect(state.byId('SR-4818')!.slaState(now), isNull);
    expect(formatDuration(const Duration(hours: 2, minutes: 14)), '2h 14m');
  });

  testWidgets('registration shows errors and does not submit until the form is valid', (tester) async {
    final state = AppState();
    await _pumpAt(tester, const Size(1440, 960), state);
    await tester.tap(find.text('Create one'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your first name.'), findsOneWidget);
    expect(find.text('Please accept the terms to continue.'), findsOneWidget);
    expect(state.signedIn, isFalse);
  });

  test('password strength and email rules', () {
    expect(Validators.passwordStrength('short'), 1);
    expect(Validators.newPassword('Fieldops2026!x'), isNull);
    expect(Validators.email('not-an-email'), isNotNull);
    expect(Validators.email('a.sohail@meridian.co'), isNull);
  });

  test('dispatcher schedules a visit; it is stored and recorded', () {
    final state = AppState()..signIn(UserRole.dispatcher);
    final when = DateTime.now().add(const Duration(days: 2));
    state.schedule('SR-4820', when);
    final r = state.byId('SR-4820')!;
    expect(r.scheduledFor, when);
    expect(r.timeline.last.title, startsWith('Visit scheduled for'));
  });

  testWidgets('a shared link opens sign in first, then the linked request', (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/requests/SR-4818';
    addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    final state = AppState();
    await _pumpAt(tester, const Size(1440, 960), state);

    expect(find.widgetWithText(ElevatedButton, 'Sign in'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Boiler pressure dropping overnight'), findsOneWidget);
    expect(find.text('← Back to queue'), findsOneWidget);
  });

  test('technician starts a job: status and start time are recorded', () {
    final state = AppState()..signIn(UserRole.technician);
    final at = DateTime(2026, 12, 21, 10, 42);
    state.startJob('SR-4818', at: at);
    final r = state.byId('SR-4818')!;
    expect(r.status, RequestStatus.onSite);
    expect(r.status.label, 'In progress');
    expect(r.startedAt, at);
    expect(r.timeline.last.title, 'Job started');
  });

  test('diagnosis can be recorded and edited while the job is open', () {
    final state = AppState()..signIn(UserRole.technician);
    state.startJob('SR-4818');
    state.saveDiagnosis('SR-4818', 'Expansion vessel flat.');
    state.saveDiagnosis('SR-4818', 'Expansion vessel flat; recharged to 1 bar.');
    final r = state.byId('SR-4818')!;
    expect(r.diagnosis, 'Expansion vessel flat; recharged to 1 bar.');
    expect(r.timeline.last.title, 'Diagnosis updated');
  });

  test('a job cannot be resolved until the required checklist items are ticked', () {
    final state = AppState()..signIn(UserRole.technician);
    state.startJob('SR-4818'); // plumbing
    state.closeVisit('SR-4818', outcome: VisitOutcome.fixed, summary: 'Recharged the vessel', signedBy: 'Ade Mensah');
    expect(state.byId('SR-4818')!.status, RequestStatus.onSite);

    for (final item in RequestCategory.plumbing.checklist.where((c) => c.required)) {
      state.setCheck('SR-4818', item.label, true);
    }
    state.closeVisit('SR-4818', outcome: VisitOutcome.fixed, summary: 'Recharged the vessel', signedBy: 'Ade Mensah');
    expect(state.byId('SR-4818')!.status, RequestStatus.resolved);
  });

  test('parts used: add, top up, change quantity and remove', () {
    final state = AppState()..signIn(UserRole.technician);
    state.startJob('SR-4818');
    state.addPart('SR-4818', 'Pressure relief valve', 1);
    state.addPart('SR-4818', 'pressure relief valve', 1);
    expect(state.byId('SR-4818')!.parts.single.quantity, 2);
    state.setPartQuantity('SR-4818', 'Pressure relief valve', 3);
    expect(state.byId('SR-4818')!.parts.single.quantity, 3);
    state.setPartQuantity('SR-4818', 'Pressure relief valve', 0);
    expect(state.byId('SR-4818')!.parts, isEmpty);
  });

  test('service report counts and SLA compliance', () {
    final now = DateTime.now();
    final report = ServiceReport.from(AppState().allRequests, now);
    expect(report.open + report.resolved, AppState().allRequests.length);
    expect(report.overdue, 1); // SR-4818
    expect(report.slaCompliance, 80); // 4 of 5 requests with an SLA are on time
    expect(report.openByPriority['Urgent'], 1);
  });

  test('invoices: customer is billed for resolved work and can pay', () {
    final state = AppState()..signIn(UserRole.customer);
    final inv = state.invoices.single; // SR-4796, Meridian's resolved request
    expect(inv.number, 'INV-4796');
    expect(inv.subtotal, 253.0); // call-out 45 + labour 1.5 h × 85 + pump 68 + hose 12.50
    expect(inv.total, closeTo(303.6, 0.001));
    expect(formatMoney(1234.5), '£1,234.50');
    expect(inv.paid, isFalse);
    state.reportPayment('SR-4796', 'INV-4796');
    expect(state.invoices.single.status, PaymentStatus.checking);
    state.confirmPayment('SR-4796');
    expect(state.invoices.single.paid, isTrue);
  });

  test('parts: totals add up across the technician\'s jobs', () {
    final state = AppState()..signIn(UserRole.technician);
    state.addPart('SR-4818', 'Drain hose 2 m', 2);
    final totals = PartTotal.fromRequests(state.visibleRequests);
    final hose = totals.firstWhere((p) => p.name == 'Drain hose 2 m');
    expect(hose.quantity, 3);
    expect(hose.requestIds, containsAll(['SR-4818', 'SR-4796']));
  });

  for (final size in const [Size(1440, 960), Size(390, 844)]) {
    testWidgets('every page renders for every role at ${size.width.toInt()} px', (tester) async {
      for (final role in UserRole.values) {
        for (final item in role.nav) {
          tester.binding.platformDispatcher.defaultRouteNameTestValue = AppRoutes.section(item.section);
          final state = AppState()..signIn(role);
          await _pumpAt(tester, size, state);
          expect(tester.takeException(), isNull, reason: '${role.name} ${item.section.name}');
          expect(find.text(item.label), findsWidgets, reason: '${role.name} ${item.section.name}');
          await tester.pumpWidget(const SizedBox());
        }
      }
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue();
    });
  }
}
