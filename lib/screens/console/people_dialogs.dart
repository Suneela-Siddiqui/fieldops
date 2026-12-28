import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../widgets/common.dart';
import '../../widgets/form_dialog.dart';
import '../auth/validators.dart';

/// Forms dispatch uses to add and edit engineers and customers
/// (PRACFIELD-78). The email is how each one gets their login: whoever
/// confirms an account with it becomes that engineer or contact.

String? _required(String? v, String what) => (v ?? '').trim().isEmpty ? 'Enter $what.' : null;

/// Adds an engineer, or edits [old].
Future<void> editTechnician(BuildContext context, [Technician? old]) async {
  final app = AppScope.read(context);
  var name = old?.name ?? '';
  var email = old?.email ?? '';
  var phone = old?.phone ?? '';
  var skills = old?.skills.join(', ') ?? '';
  var note = old?.note ?? '';
  final saved = await showFormDialog(
    context,
    title: old == null ? 'Add engineer' : 'Edit engineer',
    action: old == null ? 'Add engineer' : 'Save',
    fields: [
      LabeledField(
          label: 'Full name', initialValue: name, onChanged: (v) => name = v, validator: (v) => _required(v, 'a name')),
      // Once they sign in with it, the email is theirs.
      if (old == null || !old.hasLogin)
        LabeledField(
            label: 'Email they will sign in with',
            initialValue: email,
            keyboardType: TextInputType.emailAddress,
            onChanged: (v) => email = v,
            validator: Validators.email),
      LabeledField(
          label: 'Phone (optional)',
          initialValue: phone,
          keyboardType: TextInputType.phone,
          onChanged: (v) => phone = v),
      LabeledField(
          label: 'Skills (optional)',
          hint: 'HVAC, Plumbing, Boilers',
          initialValue: skills,
          onChanged: (v) => skills = v),
      LabeledField(
          label: 'Availability (optional)',
          hint: 'Rooftop trained, free mornings',
          initialValue: note,
          onChanged: (v) => note = v),
    ],
    onSave: () => app.saveTechnician(
      id: old?.id,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      skills: [
        for (final s in skills.split(','))
          if (s.trim().isNotEmpty) s.trim()
      ],
      note: note.trim(),
    ),
  );
  if (!saved || !context.mounted) return;
  showMessage(
      context, old == null ? '${name.trim()} is added. Ask them to create an account with ${email.trim()}.' : 'Saved.');
}

/// A new company with its main contact.
Future<void> addCustomer(BuildContext context) async {
  final app = AppScope.read(context);
  var company = '';
  final draft = _ContactDraft(null);
  final saved = await showFormDialog(
    context,
    title: 'Add customer',
    action: 'Add customer',
    fields: [
      LabeledField(label: 'Company', onChanged: (v) => company = v, validator: (v) => _required(v, 'the company')),
      ...draft.fields,
    ],
    onSave: () => app.addCustomer(company.trim(), draft.contact),
  );
  if (!saved || !context.mounted) return;
  showMessage(context, '${company.trim()} is added.${draft.invite}');
}

Future<void> renameCustomer(BuildContext context, Customer customer) async {
  final app = AppScope.read(context);
  var name = customer.name;
  await showFormDialog(
    context,
    title: 'Edit company',
    fields: [
      LabeledField(
          label: 'Company',
          initialValue: name,
          onChanged: (v) => name = v,
          validator: (v) => _required(v, 'the company')),
    ],
    onSave: () => app.renameCustomer(customer, name.trim()),
  );
}

/// Adds a person at [customer], or edits [old].
Future<void> editContact(BuildContext context, Customer customer, [Contact? old]) async {
  final app = AppScope.read(context);
  final draft = _ContactDraft(old);
  final saved = await showFormDialog(
    context,
    title: old == null ? 'Add contact at ${customer.name}' : 'Edit contact',
    action: old == null ? 'Add contact' : 'Save',
    fields: draft.fields,
    onSave: () => app.saveContact(customer, draft.contact),
  );
  if (!saved || !context.mounted) return;
  showMessage(context, old == null ? '${draft.contact.name} is added.${draft.invite}' : 'Saved.');
}

class _ContactDraft {
  final Contact? old;
  late String _name = old?.name ?? '';
  late String _title = old?.role == Contact.noTitle ? '' : old?.role ?? '';
  late String _phone = old?.phone ?? '';
  late String _email = old?.email ?? '';

  _ContactDraft(this.old);

  Contact get contact => Contact(_name.trim(), _title.trim(), _phone.trim(), _email.trim(),
      id: old?.id ?? '', hasLogin: old?.hasLogin ?? false);

  String get invite => _email.trim().isEmpty ? '' : ' They can create an account with ${_email.trim()}.';

  List<Widget> get fields => [
        LabeledField(
            label: 'Contact name',
            initialValue: _name,
            onChanged: (v) => _name = v,
            validator: (v) => _required(v, 'a name')),
        LabeledField(
            label: 'Job title (optional)',
            hint: 'Facilities Manager',
            initialValue: _title,
            onChanged: (v) => _title = v),
        LabeledField(
            label: 'Phone (optional)',
            initialValue: _phone,
            keyboardType: TextInputType.phone,
            onChanged: (v) => _phone = v),
        LabeledField(
            label: 'Email (optional, lets them sign in)',
            initialValue: _email,
            keyboardType: TextInputType.emailAddress,
            onChanged: (v) => _email = v,
            validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.email(v)),
      ];
}
