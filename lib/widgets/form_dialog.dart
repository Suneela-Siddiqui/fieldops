import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// A form in a dialog. [onSave] returns what went wrong, which is shown in the
/// dialog so nothing typed is lost, or null. True once it is saved.
Future<bool> showFormDialog(
  BuildContext context, {
  required String title,
  required List<Widget> fields,
  required Future<String?> Function() onSave,
  String action = 'Save',
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FormDialog(title: title, fields: fields, onSave: onSave, action: action),
    ) ??
    false;

class _FormDialog extends StatefulWidget {
  final String title;
  final List<Widget> fields;
  final Future<String?> Function() onSave;
  final String action;

  const _FormDialog({required this.title, required this.fields, required this.onSave, required this.action});

  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  final _form = GlobalKey<FormState>();
  String? _error;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final error = await widget.onSave();
    if (!mounted) return;
    if (error == null) return Navigator.pop(context, true);
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, field) in widget.fields.indexed) ...[if (i > 0) const SizedBox(height: 14), field],
                if (_error case final error?) ...[
                  const SizedBox(height: 14),
                  Text(error, style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.danger)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        AsyncButton(widget.action, onPressed: _save, style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44))),
      ],
    );
  }
}
