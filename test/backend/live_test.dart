// The app's state against a real backend: a local Supabase with the demo data.
//
//   npx supabase start && npx supabase db reset
//   flutter test test/backend --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
//     --dart-define=SUPABASE_PUBLISHABLE_KEY=<from `npx supabase status`>
//
// Skipped when no backend is set, so a plain `flutter test` needs nothing.
import 'dart:convert';

import 'package:fieldops_app/app/device.dart';
import 'package:fieldops_app/backend/backend_config.dart';
import 'package:fieldops_app/backend/supabase_state.dart';
import 'package:fieldops_app/models/billing.dart';
import 'package:fieldops_app/models/service_request.dart';
import 'package:fieldops_app/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const _password = 'fieldops-demo';

/// A 1x1 PNG.
final _png =
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

/// One person's app, with the messages it showed.
class _Person {
  final SupabaseAppState app = SupabaseAppState(SupabaseClient(
    BackendConfig.url,
    BackendConfig.publishableKey,
    authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
  ));
  final List<String> messages = [];

  _Person() {
    app.onMessage = messages.add;
    addTearDown(app.dispose);
  }

  static Future<_Person> signIn(String login) async {
    final person = _Person();
    expect(await person.app.signInWithPassword(login: login, password: _password), isNull);
    expect(person.app.loadError, isNull);
    return person;
  }
}

Future<void> _eventually(bool Function() check, String what) async {
  for (var i = 0; i < 100; i++) {
    if (check()) return;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  fail('Timed out waiting for: $what');
}

void main() {
  final skip = BackendConfig.isSet ? null : 'Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to run.';

  test('each role signs in to its own data', skip: skip, () async {
    final dispatcher = (await _Person.signIn('dispatch@fieldops.example')).app;
    expect(dispatcher.role, UserRole.dispatcher);
    expect(dispatcher.technicians, hasLength(3));
    expect(dispatcher.customerAccounts.map((c) => c.$2), contains('Meridian Ltd'));

    final customer = (await _Person.signIn('priya@fieldops.example')).app;
    expect(customer.role, UserRole.customer);
    expect(customer.companyName, 'Meridian Ltd');
    expect(customer.userInitials, 'PR');
    expect(customer.allRequests.map((r) => r.customer).toSet(), {'Meridian Ltd'});
    final invoice = customer.invoices.firstWhere((i) => i.number == 'INV-4796');
    expect(formatMoney(invoice.total), '£303.60');

    final engineer = (await _Person.signIn('ENG-2214')).app;
    expect(engineer.role, UserRole.technician);
    expect(engineer.allRequests.map((r) => r.technician).toSet(), {'J. Okafor'});
    expect(engineer.invoices, isEmpty);
  });

  test('a wrong password is explained and signs nobody in', skip: skip, () async {
    final app = _Person().app;
    expect(await app.signInWithPassword(login: 'priya@fieldops.example', password: 'nope'),
        "That sign-in and password don't match.");
    expect(app.signedIn, isFalse);
  });

  test('a request goes from report to paid invoice, live on every screen', skip: skip, () async {
    final customer = await _Person.signIn('priya@fieldops.example');
    final dispatcher = await _Person.signIn('dispatch@fieldops.example');
    final engineer = await _Person.signIn('ENG-2214');

    final created = await customer.app.createRequest(
      equipmentName: 'rtu-04',
      category: RequestCategory.hvac,
      description: 'Rattling on start. Louder today.',
      site: 'Meridian House, Roof',
      priority: Priority.high,
      photos: [PickedPhoto('unit.png', 0.1, _png)],
    );
    expect(created, isNotNull, reason: customer.messages.join());
    final id = created!.id;
    expect(created.title, 'Rattling on start');
    expect(created.equipment.tag, 'RTU-04', reason: 'typing a known tag reuses the equipment');
    final photo = created.attachments.single;
    expect((await http.get(Uri.parse(photo.url!))).bodyBytes, _png);

    await _eventually(() => dispatcher.app.byId(id)?.attachments.length == 1, 'dispatch sees the new request');
    final okafor = dispatcher.app.technicianNamed('J. Okafor')!;
    expect(await dispatcher.app.assign(id, okafor), isTrue);
    expect(await dispatcher.app.schedule(id, DateTime.now().add(const Duration(hours: 2))), isTrue);

    await _eventually(() => engineer.app.byId(id)?.scheduledFor != null, 'the engineer sees the job');
    expect(await engineer.app.startJob(id), isTrue);
    expect(await engineer.app.addPart(id, 'Drain hose 2 m', 2), isTrue);
    expect(await engineer.app.setPartQuantity(id, 'Drain hose 2 m', 1), isTrue);

    expect(await engineer.app.closeVisit(id, outcome: VisitOutcome.fixed, summary: 'Tightened it', signedBy: 'P Raman'),
        isFalse);
    expect(engineer.messages.single, 'Finish the required checklist items first.');

    for (final item in RequestCategory.hvac.checklist) {
      expect(await engineer.app.setCheck(id, item.label, true), isTrue);
    }
    expect(
      await engineer.app.closeVisit(
        id,
        outcome: VisitOutcome.fixed,
        summary: 'Tightened the fan mount.',
        signedBy: 'P Raman',
        afterPhotos: [PickedPhoto('after.png', 0.1, _png)],
      ),
      isTrue,
      reason: engineer.messages.join(),
    );

    await _eventually(() => customer.app.byId(id)?.status == RequestStatus.resolved, 'the customer sees it resolved');
    expect(customer.app.byId(id)!.workSummary, 'Tightened the fan mount.');
    expect(customer.app.byId(id)!.signedOffBy, 'P Raman');
    expect(customer.app.byId(id)!.attachments.map((a) => a.caption), ['customer photo', 'after photo']);
    Invoice invoiceOf(_Person p) => p.app.invoices.firstWhere((i) => i.request.id == id);
    expect(customer.app.paymentDetails?.bankName, 'Example Bank');
    expect(engineer.app.paymentDetails, isNull);
    expect(await customer.app.reportPayment(id, 'My transfer'), isTrue);
    expect(invoiceOf(customer).status, PaymentStatus.checking);
    await _eventually(() => invoiceOf(dispatcher).status == PaymentStatus.checking, 'dispatch sees the transfer');
    expect(await dispatcher.app.rejectPayment(id, 'Not here yet'), isTrue);
    await _eventually(() => invoiceOf(customer).payment.problem == 'Not here yet', 'the customer sees why');
    expect(await customer.app.reportPayment(id, 'Second try'), isTrue);
    expect(await dispatcher.app.confirmPayment(id), isTrue);
    await _eventually(() => invoiceOf(customer).paid, 'the customer sees it paid');
  });

  test('a new customer signs up and reports unregistered equipment', skip: skip, () async {
    final person = _Person();
    final app = person.app;
    final email = 'new-${DateTime.now().microsecondsSinceEpoch}@fieldops.example';
    expect(await app.register(fullName: 'Nia Cole', email: email, password: 'Correct-horse-1', company: 'Cole Bakery'),
        isNull);
    expect(app.signedIn, isTrue);
    expect(app.role, UserRole.customer);
    expect(app.allRequests, isEmpty);

    final created = await app.createRequest(
      equipmentName: 'Oven',
      category: RequestCategory.electrical,
      description: 'Trips the breaker.',
      site: 'Shop',
    );
    expect(created?.customer, 'Cole Bakery', reason: person.messages.join());

    await app.signOut();
    expect(app.signedIn, isFalse);
    expect(app.allRequests, isEmpty);
  });

  test('people take turns in the same window', skip: skip, () async {
    final person = _Person();
    final app = person.app;
    Future<void> switchTo(String login) async {
      if (app.signedIn) await app.signOut();
      expect(await app.signInWithPassword(login: login, password: _password), isNull);
      expect(app.loadError, isNull);
    }

    await switchTo('priya@fieldops.example');
    final created = await app.createRequest(
      equipmentName: 'Air conditioner',
      category: RequestCategory.hvac,
      description: 'Not cooling',
      site: 'Main office',
    );
    final id = created!.id;

    await switchTo('dispatch@fieldops.example');
    expect(app.role, UserRole.dispatcher);
    expect(await app.assign(id, app.technicianNamed('J. Okafor')!), isTrue, reason: person.messages.join());

    await switchTo('eng-2214@fieldops.example');
    expect(app.role, UserRole.technician);
    expect(app.visibleRequests.where((r) => r.status.isOpen).map((r) => r.id), contains(id));
  });

  test('a request is cancelled, and a repair is reopened', skip: skip, () async {
    final customer = (await _Person.signIn('priya@fieldops.example')).app;
    final created = await customer.createRequest(
      equipmentName: 'Fan heater',
      category: RequestCategory.electrical,
      description: 'No heat',
      site: 'Lobby',
    );
    expect(await customer.cancelRequest(created!.id, 'Working again'), isTrue);
    expect(customer.byId(created.id)!.status, RequestStatus.cancelled);
    expect(customer.byId(created.id)!.timeline.last.body, 'Working again');

    final resolved = customer.allRequests.firstWhere((r) => r.status == RequestStatus.resolved).id;
    expect(await customer.reopenRequest(resolved, 'Leaking again'), isTrue);
    expect(customer.byId(resolved)!.status, RequestStatus.newRequest);
    expect(customer.invoices.map((i) => i.request.id), contains(resolved));
  });

  test('dispatch adds an engineer and a customer, who sign up and are linked', skip: skip, () async {
    final dispatcher = (await _Person.signIn('dispatch@fieldops.example')).app;
    // Unique, so the test can run again on the same database.
    final tag = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    Future<SupabaseAppState> signUp(String name, String email) async {
      final person = _Person().app;
      expect(await person.register(fullName: name, email: email, password: 'Fieldops2026!x'), isNull);
      return person;
    }

    expect(await dispatcher.saveTechnician(name: 'Alex $tag', email: 'priya@fieldops.example'),
        'That email already belongs to Priya Raman.');
    expect(await dispatcher.saveTechnician(name: 'Alex $tag', email: 'alex$tag@example.com', skills: ['HVAC']), isNull);
    final added = dispatcher.technicians.firstWhere((t) => t.name == 'Alex $tag');
    expect((added.email, added.hasLogin), ('alex$tag@example.com', false));
    final engineer = await signUp('Somebody', 'alex$tag@example.com');
    expect(engineer.role, UserRole.technician);
    expect(engineer.userName, 'Alex $tag');
    expect(engineer.technicians.single.email, '', reason: 'only dispatch sees login emails');

    final contact = Contact('Nina $tag', '', '', 'nina$tag@example.com');
    expect(await dispatcher.addCustomer('Orchard $tag', contact), isNull);
    final customer = await signUp('Nina $tag', 'nina$tag@example.com');
    expect(customer.role, UserRole.customer);
    expect(customer.companyName, 'Orchard $tag');

    await dispatcher.reload();
    expect(dispatcher.technicians.firstWhere((t) => t.name == 'Alex $tag').hasLogin, isTrue);
    final company = dispatcher.customers.firstWhere((c) => c.name == 'Orchard $tag');
    expect(company.contacts.single.hasLogin, isTrue);
    expect(await dispatcher.renameCustomer(company, 'Orchard Ltd $tag'), isNull);
    expect(await dispatcher.saveContact(company, const Contact('Omar', 'Chef', '', '')), isNull);
    expect(dispatcher.customers.firstWhere((c) => c.id == company.id).contacts, hasLength(2));
  });

  test('people change their own details and password', skip: skip, () async {
    final email = 'pat${DateTime.now().microsecondsSinceEpoch}@example.com';
    final pat = _Person().app;
    expect(await pat.register(fullName: 'Pat', email: email, password: 'Fieldops2026!x'), isNull);
    expect(await pat.updateMyProfile(name: 'Pat Lee', phone: '555'), isNull);
    expect((pat.userName, pat.userPhone, pat.userEmail), ('Pat Lee', '555', email));

    // The contact card on a new request has the new number.
    final request = await pat.createRequest(
        equipmentName: 'Boiler', category: RequestCategory.plumbing, description: 'Cold', site: 'Shop');
    expect((request!.contact.name, request.contact.phone), ('Pat Lee', '555'));
    expect(await pat.updateMyProfile(name: 'Pat Lee', phone: '556'), isNull);
    expect(pat.byId(request.id)!.contact.phone, '556');

    expect(
        await pat.changePassword(current: 'wrong', password: 'Fieldops2027!x'), 'Your current password is not right.');
    expect(await pat.changePassword(current: 'Fieldops2026!x', password: 'Fieldops2027!x'), isNull);
    expect(pat.signedIn, isTrue);
    await pat.signOut();
    expect(await pat.signInWithPassword(login: email, password: 'Fieldops2026!x'), isNotNull);
    expect(await pat.signInWithPassword(login: email, password: 'Fieldops2027!x'), isNull);
    expect(pat.userPhone, '556');
  });

  test('a new request reaches dispatch as a notification, live', skip: skip, () async {
    final dispatcher = (await _Person.signIn('dispatch@fieldops.example')).app;
    final customer = (await _Person.signIn('priya@fieldops.example')).app;
    final request = await customer.createRequest(
        equipmentName: 'Hand dryer', category: RequestCategory.electrical, description: 'Dead', site: 'Lobby');
    await _eventually(() => dispatcher.notifications.any((n) => n.requestId == request!.id), 'dispatch is told');
    final told = dispatcher.notifications.firstWhere((n) => n.requestId == request!.id);
    expect((told.title, told.read), ('New request from Meridian Ltd', false));
    expect(customer.notifications.any((n) => n.requestId == request!.id), isFalse);

    await dispatcher.markNotificationsRead([told.id]);
    await dispatcher.reload();
    expect(dispatcher.notifications.firstWhere((n) => n.id == told.id).read, isTrue);
    await dispatcher.markNotificationsRead();
    await dispatcher.reload();
    expect(dispatcher.unreadCount, 0);
  });
}
