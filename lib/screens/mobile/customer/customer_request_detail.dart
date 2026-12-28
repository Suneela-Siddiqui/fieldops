import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/app_state.dart';
import '../../../app/device.dart';
import '../../../models/service_request.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common.dart';
import '../../../widgets/photo_thumb.dart';
import '../../../widgets/visit_outcome.dart';
import '../../request_actions.dart';

/// One request on the customer's phone (PRACFIELD-44): who is coming, the
/// key facts, a four-step progress tracker and a note for the engineer.
class CustomerRequestDetail extends StatelessWidget {
  final String requestId;
  final VoidCallback onBack;

  const CustomerRequestDetail({super.key, required this.requestId, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final r = app.byId(requestId)!;
    final shortName = r.equipment.name.replaceAll(RegExp(r'\s+' + RegExp.escape(r.equipment.tag) + r'$'), '');

    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(
        leading: BackButton(onPressed: onBack),
        title: Text(r.id, style: AppTheme.mono.copyWith(fontSize: 16, color: AppTheme.textPrimary)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(shortName,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
                      ),
                      Pill.status(r.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(r.title, style: const TextStyle(fontSize: 15, color: AppTheme.textSecondary)),
                  const SizedBox(height: 16),
                  if (r.status == RequestStatus.cancelled) _CancelledCard(request: r) else _EngineerCard(request: r),
                  const SizedBox(height: 12),
                  if (VisitReportCard.hasReport(r)) ...[
                    VisitReportCard(request: r),
                    const SizedBox(height: 12),
                  ],
                  _Facts(request: r),
                  const SizedBox(height: 12),
                  if (r.status != RequestStatus.cancelled) ...[
                    _Progress(request: r),
                    const SizedBox(height: 12),
                  ],
                  _Notes(request: r),
                  if (canCancel(r, app.role)) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => cancelRequest(context, r),
                      style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                      child: const Text('Cancel request'),
                    ),
                  ],
                  if (canReopen(r, app.role)) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(onPressed: () => reopenRequest(context, r), child: const Text('Still not fixed?')),
                  ],
                ],
              ),
            ),
            if (r.status.isOpen) _NoteComposer(requestId: r.id),
          ],
        ),
      ),
    );
  }
}

class _CancelledCard extends StatelessWidget {
  final ServiceRequest request;

  const _CancelledCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final last = request.timeline.last;
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: AppTheme.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(last.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(last.body, style: const TextStyle(fontSize: 14, height: 1.45, color: AppTheme.textBody)),
        ],
      ),
    );
  }
}

class _EngineerCard extends StatelessWidget {
  final ServiceRequest request;

  const _EngineerCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final tech = AppScope.of(context).technicianNamed(r.technician);
    if (tech == null) {
      return SurfaceCard(
        padding: const EdgeInsets.all(16),
        radius: AppTheme.radiusLg,
        child: const Row(
          children: [
            Icon(Icons.hourglass_top, color: AppTheme.textMuted),
            SizedBox(width: 12),
            Expanded(
              child: Text('A dispatcher is choosing the right engineer for this job.',
                  style: TextStyle(fontSize: 14, height: 1.45, color: AppTheme.textBody)),
            ),
          ],
        ),
      );
    }

    final trade = '${r.category.label} engineer';
    final status = switch (r.status) {
      RequestStatus.onSite => 'Arrived ${r.startedAt == null ? 'on site' : formatTime(r.startedAt!)} · $trade',
      RequestStatus.partsHold => 'Waiting for parts · $trade',
      RequestStatus.resolved => 'Completed the repair · $trade',
      _ when r.scheduledFor != null => 'Visit ${formatDeadline(r.scheduledFor!, DateTime.now())} · $trade',
      _ => 'Assigned · $trade',
    };
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: AppTheme.radiusLg,
      child: Row(
        children: [
          InitialsAvatar(tech.initials, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tech.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(status, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          if (r.status.isOpen && tech.phone.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => callEngineer(context, tech),
              icon: const Icon(Icons.call_outlined, size: 18),
              label: const Text('Call'),
            ),
        ],
      ),
    );
  }
}

/// Opens the dialer (PRACFIELD-48). Where the device can't place calls,
/// such as a laptop browser, copies the number instead.
Future<void> callEngineer(BuildContext context, Technician tech) async {
  final messenger = ScaffoldMessenger.of(context);
  if (await DeviceScope.of(context).call(tech.phone)) return;
  await Clipboard.setData(ClipboardData(text: tech.phone));
  messenger.showSnackBar(SnackBar(content: Text('${tech.name}: ${tech.phone} copied')));
}

class _Facts extends StatelessWidget {
  final ServiceRequest request;

  const _Facts({required this.request});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final now = DateTime.now();
    final facts = [
      ('Equipment', '${r.equipment.tag} · ${r.site.split(', ').last}'),
      ('Reported', r.raisedFull.replaceFirst(RegExp(r'^Raised '), '').replaceFirst(RegExp(r' by .*$'), '')),
      ('Urgency', r.priority.label),
      (
        'Target fix',
        r.status == RequestStatus.cancelled
            ? 'Cancelled'
            : !r.status.isOpen
                ? 'Done'
                : r.slaDue == null
                    ? 'To be confirmed'
                    : formatDeadline(r.slaDue!, now)
      ),
    ];
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      radius: AppTheme.radiusLg,
      child: Column(
        children: [
          for (final (i, (k, v)) in facts.indexed) ...[
            if (i > 0) const Divider(color: AppTheme.borderSubtle),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Text(k, style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(v,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: k == 'Urgency' ? r.priority.color : AppTheme.textPrimary)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum _StepState { done, current, pending }

/// The four milestones a customer cares about, worked out from the request.
List<(String, String, _StepState)> progressSteps(ServiceRequest r) {
  String whenOf(ActivityKind kind) => r.timeline.where((a) => a.kind == kind).firstOrNull?.when ?? '';
  final assigned = r.technician != null;
  final onSite =
      r.startedAt != null || {RequestStatus.onSite, RequestStatus.partsHold, RequestStatus.resolved}.contains(r.status);
  final resolved = r.status == RequestStatus.resolved;

  _StepState state(bool done, bool current) => done
      ? _StepState.done
      : current
          ? _StepState.current
          : _StepState.pending;

  return [
    ('Request submitted', whenOf(ActivityKind.created), _StepState.done),
    (
      'Engineer assigned',
      assigned ? whenOf(ActivityKind.assigned) : 'Usually within the hour',
      state(assigned, !assigned)
    ),
    (
      r.status == RequestStatus.partsHold ? 'Engineer on site · waiting for parts' : 'Engineer on site',
      r.startedAt != null
          ? formatDeadline(r.startedAt!, DateTime.now())
          : onSite
              ? ''
              : 'Not yet',
      state(onSite && resolved, onSite),
    ),
    (
      'Repair complete',
      resolved
          ? 'Done'
          : r.slaDue != null
              ? 'Expected ${formatDeadline(r.slaDue!, DateTime.now()).replaceFirst('Today', 'today')}'
              : 'To be confirmed',
      resolved ? _StepState.done : _StepState.pending,
    ),
  ];
}

class _Progress extends StatelessWidget {
  final ServiceRequest request;

  const _Progress({required this.request});

  @override
  Widget build(BuildContext context) {
    final steps = progressSteps(request);
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      radius: AppTheme.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Progress', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          for (final (i, (title, time, state)) in steps.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.only(top: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: switch (state) {
                            _StepState.done => AppTheme.success,
                            _StepState.current => AppTheme.warning,
                            _StepState.pending => AppTheme.borderInput,
                          },
                        ),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                            child: Container(
                                width: 2, color: AppTheme.border, margin: const EdgeInsets.symmetric(vertical: 3))),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: state == _StepState.pending ? AppTheme.textMuted : AppTheme.textPrimary)),
                          if (time.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(time, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Notes extends StatelessWidget {
  final ServiceRequest request;

  const _Notes({required this.request});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final notes = r.timeline.where((a) => a.kind == ActivityKind.note).toList().reversed.toList();
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: AppTheme.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Your report', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(r.description, style: const TextStyle(fontSize: 14, height: 1.55, color: AppTheme.textBody)),
          if (r.attachments.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${r.attachments.length} photo${r.attachments.length == 1 ? '' : 's'} attached',
                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
            if (r.attachments.any((a) => a.url != null)) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in r.attachments)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      child: SizedBox.square(dimension: 72, child: PhotoThumb(a)),
                    ),
                ],
              ),
            ],
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Notes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            for (final n in notes)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.body, style: const TextStyle(fontSize: 14, height: 1.5, color: AppTheme.textBody)),
                    const SizedBox(height: 2),
                    Text('${n.title} · ${n.when}', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _NoteComposer extends StatefulWidget {
  final String requestId;

  const _NoteComposer({required this.requestId});

  @override
  State<_NoteComposer> createState() => _NoteComposerState();
}

class _NoteComposerState extends State<_NoteComposer> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final sent = await AppScope.read(context).addNote(widget.requestId, text);
    if (!sent || !mounted) return; // keep the text so it can be sent again
    _controller.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Note sent to the engineer')));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCard,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(hintText: 'Add a note for the engineer'),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            tooltip: 'Send note',
            onPressed: _send,
            icon: const Icon(Icons.send, size: 20),
          ),
        ],
      ),
    );
  }
}
