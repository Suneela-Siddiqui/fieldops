import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../models/user_role.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/form_dialog.dart';
import 'auth/auth_screen.dart';
import 'auth/validators.dart';

/// Everyone's own name, phone and password (PRACFIELD-79).
Future<void> showMyProfile(BuildContext context) async {
  final app = AppScope.read(context);
  var name = app.userName;
  var phone = app.userPhone;
  final saved = await showFormDialog(
    context,
    title: 'My profile',
    fields: [
      LabeledField(
          label: 'Your name',
          initialValue: name,
          autofillHints: const [AutofillHints.name],
          onChanged: (v) => name = v,
          validator: (v) => Validators.required(v, 'name')),
      LabeledField(
          label: 'Phone',
          initialValue: phone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          onChanged: (v) => phone = v),
      Text(
        switch (app.role) {
          UserRole.customer => 'The engineer calls this number about your requests.',
          UserRole.technician => 'Dispatch and the customers you visit can see this number.',
          UserRole.dispatcher => 'Only dispatch can see this number.',
        },
        style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.textSecondary),
      ),
      if (app.userEmail.isNotEmpty)
        Text('You sign in as ${app.userEmail}.', style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
      Align(
        alignment: Alignment.centerLeft,
        child: LinkText('Change password', fontSize: 14, onTap: () => changePassword(context)),
      ),
    ],
    onSave: () => app.updateMyProfile(name: name.trim(), phone: phone.trim()),
  );
  if (saved && context.mounted) showMessage(context, 'Your profile is saved.');
}

Future<void> changePassword(BuildContext context) async {
  final app = AppScope.read(context);
  var current = '';
  var password = '';
  final saved = await showFormDialog(
    context,
    title: 'Change password',
    fields: [
      LabeledField(
          label: 'Current password',
          obscure: true,
          autofillHints: const [AutofillHints.password],
          onChanged: (v) => current = v,
          validator: Validators.password),
      NewPasswordField(label: 'New password', onChanged: (v) => password = v),
    ],
    onSave: () => app.changePassword(current: current, password: password),
  );
  if (saved && context.mounted) showMessage(context, 'Your password is changed.');
}
