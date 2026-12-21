import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// The technician's job sheet, shown once work has started: what they found
/// (PRACFIELD-26) and the service checklist (PRACFIELD-27). Read-only for dispatchers, customers and closed jobs.
class JobSheetCard extends StatelessWidget {
  final ServiceRequest request;
  final bool editable;

  const JobSheetCard({super.key, required this.request, required this.editable});

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Job sheet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          const Eyebrow('Diagnosis'),
          const SizedBox(height: 9),
          editable
              ? _DiagnosisEditor(key: ValueKey(request.id), request: request)
              : Text(
                  request.diagnosis ?? 'No diagnosis recorded yet.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: request.diagnosis == null ? AppTheme.textMuted : AppTheme.textBody,
                  ),
                ),
          const SizedBox(height: 22),
          _Checklist(request: request, editable: editable),
        ],
      ),
    );
  }
}

class _DiagnosisEditor extends StatefulWidget {
  final ServiceRequest request;

  const _DiagnosisEditor({super.key, required this.request});

  @override
  State<_DiagnosisEditor> createState() => _DiagnosisEditorState();
}

class _DiagnosisEditorState extends State<_DiagnosisEditor> {
  late final _controller = TextEditingController(text: widget.request.diagnosis ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _dirty => _controller.text.trim() != (widget.request.diagnosis ?? '') && _controller.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          minLines: 3,
          maxLines: 6,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'What did you find? Cause, readings, what needs replacing…'),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _dirty
                ? () {
                    AppScope.read(context).saveDiagnosis(widget.request.id, _controller.text);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diagnosis saved.')));
                    setState(() {});
                  }
                : null,
            child: Text(widget.request.diagnosis == null ? 'Save diagnosis' : 'Update diagnosis'),
          ),
        ),
      ],
    );
  }
}

class _Checklist extends StatelessWidget {
  final ServiceRequest request;
  final bool editable;

  const _Checklist({required this.request, required this.editable});

  @override
  Widget build(BuildContext context) {
    final items = request.category.checklist;
    final done = items.where((c) => request.checksDone.contains(c.label)).length;
    final missing = request.missingChecks.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Eyebrow('${request.category.label} checklist · $done of ${items.length}')),
            if (request.status.isOpen)
              Text(
                missing == 0 ? 'Ready to resolve' : '$missing required left',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: missing == 0 ? AppTheme.success : AppTheme.warning,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (final item in items)
          CheckboxListTile(
            value: request.checksDone.contains(item.label),
            onChanged: editable ? (v) => AppScope.read(context).setCheck(request.id, item.label, v ?? false) : null,
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppTheme.accent,
            title: Text.rich(
              TextSpan(
                text: item.label,
                children: [
                  if (!item.required)
                    const TextSpan(text: '  optional', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ],
              ),
              style: const TextStyle(fontSize: 14, color: AppTheme.textBody),
            ),
          ),
      ],
    );
  }
}
