import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// The technician's job sheet, shown once work has started: what they found
/// (PRACFIELD-26). Read-only for dispatchers, customers and closed jobs.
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
