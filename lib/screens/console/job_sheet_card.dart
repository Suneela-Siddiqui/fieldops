import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// The technician's job sheet, shown once work has started: what they found
/// (PRACFIELD-26), the service checklist (PRACFIELD-27) and parts used
/// (PRACFIELD-28). Read-only for dispatchers, customers and closed jobs.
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
          const SizedBox(height: 22),
          _PartsList(request: request, editable: editable),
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
                ? () async {
                    final saved = await AppScope.read(context).saveDiagnosis(widget.request.id, _controller.text);
                    if (!saved || !context.mounted) return;
                    showMessage(context, 'Diagnosis saved.');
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
          // Its own Material so the tick ripple shows on the card's white.
          Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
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
          ),
      ],
    );
  }
}

class _PartsList extends StatefulWidget {
  final ServiceRequest request;
  final bool editable;

  const _PartsList({required this.request, required this.editable});

  @override
  State<_PartsList> createState() => _PartsListState();
}

class _PartsListState extends State<_PartsList> {
  final _name = TextEditingController();
  int _qty = 1;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_name.text.trim().isEmpty) return;
    final added = await AppScope.read(context).addPart(widget.request.id, _name.text, _qty);
    if (!added || !mounted) return;
    setState(() {
      _name.clear();
      _qty = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final app = AppScope.read(context);
    final total = r.parts.fold<int>(0, (sum, p) => sum + p.quantity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Eyebrow('Parts used · $total'),
        const SizedBox(height: 8),
        if (r.parts.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text('No parts recorded.', style: TextStyle(fontSize: 14, color: AppTheme.textMuted)),
          ),
        for (final p in r.parts)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.borderSubtle))),
            child: Row(
              children: [
                Expanded(child: Text(p.name, style: const TextStyle(fontSize: 14, color: AppTheme.textBody))),
                if (widget.editable) ...[
                  _QtyStepper(
                    value: p.quantity,
                    onChanged: (q) => app.setPartQuantity(r.id, p.name, q),
                  ),
                  IconButton(
                    tooltip: 'Remove ${p.name}',
                    icon: const Icon(Icons.delete_outline, size: 20, color: AppTheme.textSecondary),
                    onPressed: () => app.setPartQuantity(r.id, p.name, 0),
                  ),
                ] else
                  Text('× ${p.quantity}', style: AppTheme.mono.copyWith(color: AppTheme.textPrimary)),
              ],
            ),
          ),
        if (widget.editable) ...[
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, constraints) {
            final field = TextField(
              controller: _name,
              onSubmitted: (_) => _add(),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(isDense: true, hintText: 'Part name or number'),
            );
            final controls = [
              _QtyStepper(value: _qty, min: 1, onChanged: (q) => setState(() => _qty = q)),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _name.text.trim().isEmpty ? null : _add, child: const Text('Add part')),
            ];
            // On a phone the name gets the full width, with quantity and Add below it.
            if (constraints.maxWidth < 440) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field,
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: controls)
                ],
              );
            }
            return Row(children: [Expanded(child: field), const SizedBox(width: 8), ...controls]);
          }),
        ],
      ],
    );
  }
}

class _QtyStepper extends StatelessWidget {
  final int value;
  final int min;
  final ValueChanged<int> onChanged;

  const _QtyStepper({required this.value, required this.onChanged, this.min = 0});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Fewer',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove, size: 18),
          onPressed: value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 24,
          child:
              Text('$value', textAlign: TextAlign.center, style: AppTheme.mono.copyWith(color: AppTheme.textPrimary)),
        ),
        IconButton(
          tooltip: 'More',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add, size: 18),
          onPressed: () => onChanged(value + 1),
        ),
      ],
    );
  }
}
