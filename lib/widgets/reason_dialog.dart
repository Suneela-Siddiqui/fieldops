import 'package:flutter/material.dart';
import 'common.dart';

/// Asks for a reason before something goes back or stops. Null when the
/// person changes their mind; never empty.
Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String label,
  required String action,
  String? message,
  String? hint,
  String dismiss = 'Cancel',
}) {
  final form = GlobalKey<FormState>();
  var reason = '';
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (message != null) ...[Text(message), const SizedBox(height: 16)],
                LabeledField(
                  label: label,
                  hint: hint,
                  onChanged: (v) => reason = v,
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a reason.' : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(dismiss)),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(context, reason.trim());
          },
          child: Text(action),
        ),
      ],
    ),
  );
}
