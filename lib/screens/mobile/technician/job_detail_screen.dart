import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../app/device.dart';
import '../../../models/service_request.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common.dart';
import '../../../widgets/photo_thumb.dart';
import '../../console/job_sheet_card.dart';
import 'todays_jobs_view.dart' show navigateTo;

/// One job on the technician's phone (PRACFIELD-46): everything needed
/// before arriving on site, evidence capture, the job sheet once work has
/// started, and one big action at the bottom.
class JobDetailScreen extends StatelessWidget {
  final String requestId;
  final VoidCallback onBack;

  /// Opens Close the job (PRACFIELD-47).
  final VoidCallback? onClose;

  const JobDetailScreen({super.key, required this.requestId, required this.onBack, this.onClose});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final r = app.byId(requestId)!;
    final notes = accessNotes(r);
    final open = r.status.isOpen;

    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(
        leading: BackButton(onPressed: onBack),
        title: Text('${r.id} · ${r.priority.label}',
            style: AppTheme.mono.copyWith(fontSize: 16, color: AppTheme.textPrimary)),
        actions: [
          if (open)
            IconButton(
              tooltip: 'Navigate',
              onPressed: () => navigateTo(context, r),
              icon: const Icon(Icons.near_me_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                children: [
                  Text(r.equipment.name,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
                  const SizedBox(height: 4),
                  Text('${r.customer} · ${r.site}',
                      style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _AccessBanner(notes: notes),
                  ],
                  const SizedBox(height: 14),
                  _Section(
                    title: 'Reported problem',
                    child: Text(r.description,
                        style: const TextStyle(fontSize: 15, height: 1.55, color: AppTheme.textBody)),
                  ),
                  if (r.attachments.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _Photos(attachments: r.attachments),
                  ],
                  const SizedBox(height: 12),
                  _History(request: r, all: app.allRequests),
                  if (open) ...[
                    const SizedBox(height: 12),
                    _Evidence(request: r),
                  ],
                  if (r.startedAt != null) ...[
                    const SizedBox(height: 12),
                    JobSheetCard(request: r, editable: open),
                  ],
                ],
              ),
            ),
            _MainAction(request: r, onClose: onClose),
          ],
        ),
      ),
    );
  }
}

/// Site access instructions pulled from the customer's report and notes:
/// any sentence about access, keys, harnesses or reception. A sentence that
/// mostly repeats an earlier one is left out.
List<String> accessNotes(ServiceRequest r) {
  final pattern = RegExp(r'access|key|harness|reception|stairwell|gate|code', caseSensitive: false);
  Set<String> words(String s) => RegExp(r'[a-z0-9]{3,}').allMatches(s.toLowerCase()).map((m) => m[0]!).toSet();
  final texts = [
    r.description,
    for (final a in r.timeline)
      if (a.kind == ActivityKind.note) a.body
  ];
  final kept = <String>[];
  for (final text in texts) {
    for (final raw in text.replaceAll('"', '').split(RegExp(r'(?<=\.)\s+'))) {
      final sentence = raw.trim();
      if (!pattern.hasMatch(sentence)) continue;
      final w = words(sentence);
      final repeat = kept.any((k) => w.isNotEmpty && w.intersection(words(k)).length / w.length >= 0.6);
      if (!repeat) kept.add(sentence);
    }
  }
  return kept;
}

class _AccessBanner extends StatelessWidget {
  final List<String> notes;

  const _AccessBanner({required this.notes});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.warningTint, borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.warning, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Site access',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.warning)),
                const SizedBox(height: 4),
                Text(notes.join(' '), style: const TextStyle(fontSize: 14, height: 1.5, color: AppTheme.textBody)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: AppTheme.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _Photos extends StatelessWidget {
  final List<Attachment> attachments;

  const _Photos({required this.attachments});

  @override
  Widget build(BuildContext context) {
    final fromCustomer = attachments.where((a) => a.caption != 'engineer photo').length;
    final fromEngineer = attachments.length - fromCustomer;
    return _Section(
      title: [
        if (fromCustomer > 0) '$fromCustomer customer photo${fromCustomer == 1 ? '' : 's'}',
        if (fromEngineer > 0) '$fromEngineer of yours',
      ].join(' · '),
      child: SizedBox(
        height: 84,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: attachments.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => attachments[i].url != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: SizedBox(width: 84, child: PhotoThumb(attachments[i])),
                )
              : Container(
                  width: 84,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSelected,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.image_outlined, color: AppTheme.textMuted),
                      const SizedBox(height: 4),
                      Text(attachments[i].caption,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _History extends StatelessWidget {
  final ServiceRequest request;
  final List<ServiceRequest> all;

  const _History({required this.request, required this.all});

  @override
  Widget build(BuildContext context) {
    final e = request.equipment;
    final prior = all.where((r) => r.equipment.tag == e.tag && r.id != request.id).length;
    final rows = [
      if (e.serial.isNotEmpty) ('Serial', e.serial),
      for (final entry in e.details.entries)
        if (entry.key != 'Open requests') (entry.key, entry.value),
      ('Prior faults', prior == 0 ? 'None on record' : '$prior on record'),
    ];
    return _Section(
      title: 'Equipment history',
      child: Column(
        children: [
          for (final (k, v) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Text(k, style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(v,
                        textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Evidence extends StatelessWidget {
  final ServiceRequest request;

  const _Evidence({required this.request});

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'Add your evidence',
      child: Row(
        children: [
          _EvidenceButton(Icons.photo_camera_outlined, 'Camera', () => _takePhoto(context)),
          const SizedBox(width: 10),
          _EvidenceButton(Icons.qr_code_scanner, 'Scan serial', () => _checkSerial(context)),
          const SizedBox(width: 10),
          _EvidenceButton(Icons.inventory_2_outlined, 'Parts', () => _addPart(context)),
        ],
      ),
    );
  }

  /// Takes a photo with the device camera and adds it to the job.
  Future<void> _takePhoto(BuildContext context) async {
    final r = request;
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await DeviceScope.of(context).pickPhoto(camera: true);
    if (picked == null) return;
    if (!await app.addEvidencePhoto(r.id, picked)) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${picked.name} added to ${r.id}')));
  }

  /// Checks the serial on the plate against the equipment record.
  Future<void> _checkSerial(BuildContext context) async {
    final expected = request.equipment.serial;
    final messenger = ScaffoldMessenger.of(context);
    final typed = await showDialog<String>(context: context, builder: (_) => const _SerialDialog());
    if (typed == null || typed.trim().isEmpty) return;
    String norm(String s) => s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '').replaceFirst(RegExp('^SN'), '');
    final message = expected.isEmpty
        ? 'No serial on record for this equipment. Tell dispatch: ${typed.trim()}'
        : norm(typed) == norm(expected)
            ? 'Serial matches the record ($expected).'
            : 'Serial does not match the record ($expected). Check you are on the right unit.';
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addPart(BuildContext context) async {
    final app = AppScope.read(context);
    final part = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.surfaceCard,
      builder: (_) => const _PartSheet(),
    );
    if (part != null) app.addPart(request.id, part.$1, part.$2);
  }
}

class _SerialDialog extends StatefulWidget {
  const _SerialDialog();

  @override
  State<_SerialDialog> createState() => _SerialDialogState();
}

class _SerialDialogState extends State<_SerialDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Check the serial'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(hintText: 'Serial on the plate'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop(_controller.text), child: const Text('Check')),
      ],
    );
  }
}

class _PartSheet extends StatefulWidget {
  const _PartSheet();

  @override
  State<_PartSheet> createState() => _PartSheetState();
}

class _PartSheetState extends State<_PartSheet> {
  final _name = TextEditingController();
  int _quantity = 1;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Add a part', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Part name, e.g. Run capacitor 45µF'),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text('Quantity', style: TextStyle(fontSize: 15)),
              const Spacer(),
              IconButton.outlined(
                tooltip: 'One fewer',
                onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 40,
                child: Text('$_quantity',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              IconButton.outlined(
                tooltip: 'One more',
                onPressed: () => setState(() => _quantity++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () {
              final name = _name.text.trim();
              Navigator.of(context).pop(name.isEmpty ? null : (name, _quantity));
            },
            child: const Text('Add part'),
          ),
        ],
      ),
    );
  }
}

class _EvidenceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _EvidenceButton(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: AppTheme.accentTint,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Icon(icon, color: AppTheme.accent),
                const SizedBox(height: 6),
                Text(label,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.accentHover)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Start work, Resume work or Close the job: one large button, sized for
/// gloves.
class _MainAction extends StatelessWidget {
  final ServiceRequest request;
  final VoidCallback? onClose;

  const _MainAction({required this.request, this.onClose});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final app = AppScope.read(context);
    final (String label, VoidCallback? action) = switch (r.status) {
      RequestStatus.resolved => ('Job closed', null),
      RequestStatus.cancelled => ('Job cancelled', null),
      RequestStatus.onSite => ('Close the job', onClose),
      RequestStatus.partsHold => ('Resume work', () => app.startJob(r.id)),
      _ => ('Start work', () => app.startJob(r.id)),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCard,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: ElevatedButton(
        onPressed: action,
        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        child: Text(label),
      ),
    );
  }
}
