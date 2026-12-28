import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/visit_outcome.dart';

/// Finishes a visit on the web (PRACFIELD-77): how it went, what was done and
/// the customer's name. The phone also takes a signature.
Future<void> finishVisit(BuildContext context, ServiceRequest r) async {
  final outcome = await showDialog<VisitOutcome>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _FinishVisitDialog(request: r),
  );
  if (outcome == null || !context.mounted) return;
  showMessage(
    context,
    outcome == VisitOutcome.needsParts
        ? '${r.id} is on parts hold. Dispatch will book the return visit.'
        : '${r.id} is closed. The customer can see what you did.',
  );
}

class _FinishVisitDialog extends StatefulWidget {
  final ServiceRequest request;

  const _FinishVisitDialog({required this.request});

  @override
  State<_FinishVisitDialog> createState() => _FinishVisitDialogState();
}

class _FinishVisitDialogState extends State<_FinishVisitDialog> {
  final _form = GlobalKey<FormState>();
  VisitOutcome _outcome = VisitOutcome.fixed;
  late String _summary = widget.request.diagnosis ?? '';
  String _signer = '';

  bool get _blocked => _outcome == VisitOutcome.fixed && !widget.request.canResolve;

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || _blocked) return;
    final closed = await AppScope.read(context).closeVisit(
      widget.request.id,
      outcome: _outcome,
      summary: _summary.trim(),
      signedBy: _outcome.needsSignature ? _signer.trim() : null,
    );
    if (closed && mounted) Navigator.pop(context, _outcome);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return AlertDialog(
      title: Text('Finish ${r.id}'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final o in VisitOutcome.values) ...[
                  OutcomeOption(outcome: o, selected: o == _outcome, onTap: () => setState(() => _outcome = o)),
                  const SizedBox(height: 8),
                ],
                if (_blocked)
                  Text(
                    'Finish the checklist first: ${r.missingChecks.map((c) => c.label).join(', ')}.',
                    style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.danger),
                  ),
                const SizedBox(height: 12),
                LabeledField(
                  label: 'What you did',
                  hint: 'What you found, fixed or replaced',
                  initialValue: _summary,
                  maxLines: 4,
                  onChanged: (v) => _summary = v,
                  validator: (v) => (v ?? '').trim().length < 10 ? 'Say what you did, in a sentence or two.' : null,
                ),
                if (_outcome.needsSignature) ...[
                  const SizedBox(height: 16),
                  LabeledField(
                    label: 'Signed off by',
                    hint: "Customer's name",
                    onChanged: (v) => _signer = v,
                    validator: (v) => (v ?? '').trim().isEmpty ? "Add the customer's name." : null,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Not yet')),
        AsyncButton(
          _outcome == VisitOutcome.needsParts ? 'Put on parts hold' : 'Close job',
          onPressed: _blocked ? null : _submit,
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
        ),
      ],
    );
  }
}
