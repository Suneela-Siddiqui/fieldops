import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/device.dart';
import '../../models/service_request.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_thumb.dart';
import '../request_actions.dart';
import 'job_sheet_card.dart';

/// One request: facts, description, photos and activity on the left;
/// technicians, equipment and the customer contact on the right. The two
/// columns stack on a phone.
class RequestDetailView extends StatelessWidget {
  final String requestId;
  final VoidCallback onBack;

  const RequestDetailView({super.key, required this.requestId, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final r = app.byId(requestId)!;
    final role = app.role;

    final main = [
      _SummaryCard(request: r, role: role),
      if (r.startedAt != null) JobSheetCard(request: r, editable: role == UserRole.technician && r.status.isOpen),
      _ActivityCard(activity: r.timeline),
    ];
    final side = [
      if (role == UserRole.dispatcher && r.status.isOpen) _TechniciansCard(request: r),
      _EquipmentCard(equipment: r.equipment),
      _ContactCard(contact: r.contact, customer: r.customer),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (Breakpoints.isWide(context)) ...[
          Align(alignment: Alignment.centerLeft, child: LinkText('← Back to ${role.backLabel}', onTap: onBack)),
          const SizedBox(height: 18),
        ],
        LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth < 860) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _gapped([...main, ...side]));
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _gapped(main))),
              const SizedBox(width: 18),
              Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _gapped(side))),
            ],
          );
        }),
      ],
    );
  }

  static List<Widget> _gapped(List<Widget> children) => [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 18), children[i]],
      ];
}

class _SummaryCard extends StatelessWidget {
  final ServiceRequest request;
  final UserRole role;

  const _SummaryCard({required this.request, required this.role});

  @override
  Widget build(BuildContext context) {
    final r = request;
    return SurfaceCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(builder: (context, constraints) {
            final info = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(r.id, style: AppTheme.mono),
                    Pill.status(r.status),
                    SlaBadge(request: r),
                  ],
                ),
                const SizedBox(height: 8),
                Text(r.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.7)),
                const SizedBox(height: 8),
                Text('${r.raisedFull} · ${r.customer}',
                    style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              ],
            );
            final actions = _Actions(request: r, role: role);
            if (constraints.maxWidth < 760) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [info, const SizedBox(height: 16), actions],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Expanded(child: info), const SizedBox(width: 18), actions],
            );
          }),
          const SizedBox(height: 20),
          _FactsGrid(facts: {
            'Status': r.status.label,
            'Priority': r.priority.label,
            'Site': r.site,
            'Technician': r.technician ?? 'Unassigned',
            if (r.slaDue != null) 'SLA deadline': formatDeadline(r.slaDue!, DateTime.now()),
            'Visit': r.scheduledFor == null ? 'Not scheduled' : formatDeadline(r.scheduledFor!, DateTime.now()),
            if (r.startedAt != null) 'Started': formatDeadline(r.startedAt!, DateTime.now()),
          }),
          const SizedBox(height: 20),
          const Eyebrow('Problem description'),
          const SizedBox(height: 9),
          Text(r.description, style: const TextStyle(fontSize: 15, height: 1.6, color: AppTheme.textBody)),
          if (r.attachments.isNotEmpty) ...[
            const SizedBox(height: 20),
            Eyebrow('Attachments · ${r.attachments.length}'),
            const SizedBox(height: 11),
            LayoutBuilder(builder: (context, constraints) {
              // Three across on a phone, fixed 150px tiles when there is room.
              final width = ((constraints.maxWidth - 24) / 3).clamp(0.0, 150.0);
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [for (final a in r.attachments) _AttachmentTile(attachment: a, width: width)],
              );
            }),
          ],
        ],
      ),
    );
  }
}

/// The buttons a role can use on a request.
class _Actions extends StatelessWidget {
  final ServiceRequest request;
  final UserRole role;

  const _Actions({required this.request, required this.role});

  Future<void> _addNote(BuildContext context) async {
    final app = AppScope.read(context);
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add note'),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'Access details, parts, anything the next person needs…'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Add note')),
        ],
      ),
    );
    controller.dispose();
    if (note != null && note.isNotEmpty) app.addNote(request.id, note);
  }

  /// Date then time picker; past times are rejected (PRACFIELD-19).
  Future<void> _schedule(BuildContext context) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    final start = request.scheduledFor ?? now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: start.isBefore(now) ? now : start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
      helpText: 'Visit date',
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
      helpText: 'Arrival time',
    );
    if (time == null) return;
    final when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (when.isBefore(now)) {
      messenger.showSnackBar(const SnackBar(content: Text('Pick a time in the future.')));
      return;
    }
    if (!await app.schedule(request.id, when)) return;
    messenger.showSnackBar(
      SnackBar(content: Text('Visit booked for ${formatDeadline(when, now)}.')),
    );
  }

  Future<void> _pickTechnician(BuildContext context) async {
    final app = AppScope.read(context);
    final tech = await showModalBottomSheet<Technician>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Assign technician', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            for (final t in app.technicians)
              ListTile(
                leading: InitialsAvatar(t.initials),
                title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(t.note),
                onTap: () => Navigator.pop(context, t),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (tech != null) app.assign(request.id, tech);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    final note = OutlinedButton(onPressed: () => _addNote(context), child: const Text('Add note'));
    final open = request.status.isOpen;
    final buttons = switch (role) {
      // Closed requests are read-only, apart from reopening one.
      _ when !open => <Widget>[],
      UserRole.dispatcher => [
          _PriorityMenu(request: request),
          note,
          FilledButton(
            onPressed: () => _pickTechnician(context),
            child: Text(request.isUnassigned ? 'Assign technician' : 'Reassign'),
          ),
          if (!request.isUnassigned)
            OutlinedButton(
              onPressed: () => _schedule(context),
              child: Text(request.scheduledFor == null ? 'Schedule visit' : 'Reschedule'),
            ),
        ],
      UserRole.customer => [note],
      UserRole.technician => [
          note,
          if (request.status == RequestStatus.assigned || request.status == RequestStatus.partsHold)
            FilledButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final now = DateTime.now();
                if (!await app.startJob(request.id, at: now)) return;
                messenger.showSnackBar(
                  SnackBar(content: Text('Job started at ${formatTime(now)}. Dispatch can see it.')),
                );
              },
              child: Text(request.startedAt == null ? 'Start job' : 'Resume job'),
            ),
          if (request.status == RequestStatus.onSite) ...[
            OutlinedButton(
                onPressed: () => app.setStatus(request.id, RequestStatus.partsHold),
                child: const Text('Waiting on parts')),
            Tooltip(
              message: request.canResolve ? '' : 'Finish the required checklist items first',
              child: FilledButton(
                onPressed: request.canResolve ? () => app.setStatus(request.id, RequestStatus.resolved) : null,
                child: const Text('Mark resolved'),
              ),
            ),
          ],
        ],
    };
    return Wrap(spacing: 8, runSpacing: 8, children: [
      ...buttons,
      if (canCancel(request, role))
        TextButton(
          onPressed: () => cancelRequest(context, request),
          style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
          child: const Text('Cancel request'),
        ),
      if (canReopen(request, role))
        OutlinedButton(
          onPressed: () => reopenRequest(context, request),
          child: Text(role == UserRole.customer ? 'Still not fixed?' : 'Reopen request'),
        ),
    ]);
  }
}

/// Dispatcher-only control to change a request's priority (PRACFIELD-21).
class _PriorityMenu extends StatelessWidget {
  final ServiceRequest request;

  const _PriorityMenu({required this.request});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Priority>(
      tooltip: 'Change priority',
      initialValue: request.priority,
      onSelected: (p) => AppScope.read(context).setPriority(request.id, p),
      itemBuilder: (_) => [
        for (final p in Priority.values)
          PopupMenuItem(
            value: p,
            child: Text(p.label, style: TextStyle(fontWeight: FontWeight.w600, color: p.color)),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          border: Border.all(color: AppTheme.borderInput),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Priority: ',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textBody)),
            Text(request.priority.label,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: request.priority.color)),
            const SizedBox(width: 2),
            const Icon(Icons.expand_more, size: 18, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _FactsGrid extends StatelessWidget {
  final Map<String, String> facts;

  const _FactsGrid({required this.facts});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final entries = facts.entries.toList();
      final columns = constraints.maxWidth < 600 ? 2 : (entries.length % 4 == 0 ? 4 : 3);
      Widget cell(MapEntry<String, String> e) => Container(
            color: AppTheme.surfaceSunken,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(e.key),
                const SizedBox(height: 4),
                Text(e.value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          );
      // Rows of equal-height cells separated by 1px hairlines.
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: ColoredBox(
          color: AppTheme.border,
          child: Column(
            children: [
              for (var start = 0; start < entries.length; start += columns) ...[
                if (start > 0) const SizedBox(height: 1),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = start; i < start + columns; i++) ...[
                        if (i > start) const SizedBox(width: 1),
                        Expanded(
                            child: i < entries.length
                                ? cell(entries[i])
                                : const ColoredBox(color: AppTheme.surfaceSunken)),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _AttachmentTile extends StatelessWidget {
  final Attachment attachment;
  final double width;

  const _AttachmentTile({required this.attachment, required this.width});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: width * 0.7,
            padding: attachment.url == null ? const EdgeInsets.all(8) : null,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppTheme.surfacePage,
              border: Border.all(color: AppTheme.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              children: [
                Positioned.fill(child: PhotoThumb(attachment)),
                if (attachment.caption.isNotEmpty)
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(5)),
                      child: Text(attachment.caption,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.mono.copyWith(fontSize: 10)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Text(attachment.fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono.copyWith(fontSize: 11, color: AppTheme.textMuted)),
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final List<Activity> activity;

  const _ActivityCard({required this.activity});

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Activity', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          if (activity.isEmpty)
            const Text('No activity yet.', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          for (var i = 0; i < activity.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 24,
                    child: Column(
                      children: [
                        const SizedBox(height: 5),
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(color: activity[i].kind.dot, shape: BoxShape.circle),
                        ),
                        const SizedBox(height: 4),
                        if (i < activity.length - 1) Expanded(child: Container(width: 1, color: AppTheme.border)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: i < activity.length - 1 ? 20 : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(activity[i].title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 3),
                          Text(activity[i].body,
                              style: const TextStyle(fontSize: 13, height: 1.5, color: AppTheme.textSecondary)),
                          const SizedBox(height: 4),
                          Text(activity[i].when,
                              style: AppTheme.mono.copyWith(fontSize: 11, color: AppTheme.textMuted)),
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

class _TechniciansCard extends StatelessWidget {
  final ServiceRequest request;

  const _TechniciansCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Suggested technicians', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          for (final (i, t) in app.technicians.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            Builder(builder: (context) {
              final assigned = request.technician == t.shortName;
              final highlight = assigned || (request.isUnassigned && i == 0);
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: highlight ? AppTheme.accentTintStrong : AppTheme.surfaceCard,
                  border: Border.all(color: highlight ? AppTheme.accent : AppTheme.border),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Row(
                  children: [
                    InitialsAvatar(t.initials),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          Text(t.note, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    assigned
                        ? const Text('Assigned',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.success))
                        : LinkText('Assign', fontSize: 13, onTap: () => app.assign(request.id, t)),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _EquipmentCard extends StatelessWidget {
  final Equipment equipment;

  const _EquipmentCard({required this.equipment});

  @override
  Widget build(BuildContext context) {
    final number = equipment.tag.split('-').last;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Equipment', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(13)),
                child: Text(number,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.accent)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(equipment.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    if (equipment.serial.isNotEmpty)
                      Text(equipment.serial, style: AppTheme.mono.copyWith(fontSize: 12, color: AppTheme.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          if (equipment.details.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(color: AppTheme.borderSubtle),
            const SizedBox(height: 14),
            for (final e in equipment.details.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(e.value,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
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

class _ContactCard extends StatelessWidget {
  final Contact contact;
  final String customer;

  const _ContactCard({required this.contact, required this.customer});

  /// Opens the dialer or email app. Where there is none, such as on many
  /// laptops, copies the number or address instead.
  Future<void> _reach(BuildContext context, String value, Future<bool> Function(String) open) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await open(value)) return;
    await Clipboard.setData(ClipboardData(text: value));
    messenger.showSnackBar(SnackBar(content: Text('${contact.name}: $value copied')));
  }

  @override
  Widget build(BuildContext context) {
    ButtonStyle style(Color bg) => FilledButton.styleFrom(
          backgroundColor: bg,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontFamily: AppTheme.fontSans, fontSize: 13, fontWeight: FontWeight.w600),
        );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.surfaceInk, borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Customer contact',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 12),
          Text(contact.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 4),
          Text(['${contact.role} · $customer', contact.phone, contact.email].where((s) => s.isNotEmpty).join('\n'),
              style: const TextStyle(fontSize: 13, height: 1.6, color: AppTheme.textMuted)),
          if (contact.phone.isNotEmpty || contact.email.isNotEmpty) const SizedBox(height: 16),
          Row(
            spacing: 8,
            children: [
              if (contact.phone.isNotEmpty)
                Expanded(
                  child: FilledButton(
                    style: style(AppTheme.accent),
                    onPressed: () => _reach(context, contact.phone, DeviceScope.of(context).call),
                    child: const Text('Call'),
                  ),
                ),
              if (contact.email.isNotEmpty)
                Expanded(
                  child: FilledButton(
                    style: style(AppTheme.surfaceInkRaised),
                    onPressed: () => _reach(context, contact.email, DeviceScope.of(context).email),
                    child: const Text('Email'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
