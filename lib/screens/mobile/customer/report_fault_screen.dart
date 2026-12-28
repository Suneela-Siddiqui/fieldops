import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_state.dart';
import '../../../app/router.dart';
import '../../../models/service_request.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common.dart';
import '../../console/equipment_view.dart' show EquipmentRecord;
import '../../../app/device.dart';
import '../mobile_auth_screen.dart' show SecondaryButton;
import 'new_equipment_sheet.dart';
import 'photo_upload_step.dart';

/// Report a fault on the customer's phone (PRACFIELD-42): choose the
/// equipment, describe the problem and pick how urgent it is, then add
/// photos and submit.
class ReportFaultScreen extends StatefulWidget {
  /// Skips step 1 when reporting from My equipment.
  final String? equipmentTag;

  const ReportFaultScreen({super.key, this.equipmentTag});

  @override
  State<ReportFaultScreen> createState() => _ReportFaultScreenState();
}

/// Customer-facing urgency. Dispatch can still change the priority later.
enum Urgency { low, normal, urgent }

extension UrgencyX on Urgency {
  String get label => switch (this) {
        Urgency.low => 'Low',
        Urgency.normal => 'Normal',
        Urgency.urgent => 'Urgent',
      };

  Priority get priority => switch (this) {
        Urgency.low => Priority.low,
        Urgency.normal => Priority.normal,
        Urgency.urgent => Priority.urgent,
      };
}

class _ReportFaultScreenState extends State<ReportFaultScreen> {
  static const maxDescription = 500;

  int _step = 1;
  EquipmentRecord? _equipment;

  /// Set for equipment that isn't registered yet.
  RequestCategory? _newCategory;
  final _description = TextEditingController();
  Urgency _urgency = Urgency.normal;
  bool _showErrors = false;

  late final List<EquipmentRecord> _records = EquipmentRecord.fromRequests(AppScope.read(context).visibleRequests);

  @override
  void initState() {
    super.initState();
    _description.addListener(() => setState(() {}));
    final tag = widget.equipmentTag;
    if (tag != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final match = _records.where((r) => r.equipment.tag == tag || r.equipment.name == tag).firstOrNull;
        if (match == null) return;
        setState(() {
          _equipment = match;
          _step = 2;
        });
      });
    }
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _back() {
    if (_step == 1) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step--);
    }
  }

  void _toPhotos() {
    if (_description.text.trim().length < 10) {
      setState(() => _showErrors = true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _step = 3);
  }

  /// Creates the request and opens it.
  Future<void> submit(List<PickedPhoto> photos) async {
    final e = _equipment!;
    final created = await AppScope.read(context).createRequest(
      equipmentName: e.equipment.name,
      equipment: e.requests.isEmpty ? null : e.equipment,
      site: e.site,
      category: _newCategory ?? e.requests.first.category,
      description: _description.text.trim(),
      priority: _urgency.priority,
      photos: photos,
    );
    if (created == null || !mounted) return;
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(AppRoutes.request(created.id));
  }

  @override
  Widget build(BuildContext context) {
    final (subtitle, body) = switch (_step) {
      1 => ('Choose the equipment', _chooseEquipment()),
      2 => ('Describe the problem', _describe()),
      _ => ('Optional but recommended', _photos()),
    };
    return PopScope(
      canPop: _step == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: AppTheme.surfaceCard,
        appBar: AppBar(
          leading: BackButton(onPressed: _back),
          shape: const Border(),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_step == 3 ? 'Add photos' : 'Report a fault'),
              Text('Step $_step of 3 · $subtitle',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: _step / 3,
                  minHeight: 4,
                  color: AppTheme.accent,
                  backgroundColor: AppTheme.border,
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(child: body),
      ),
    );
  }

  Future<void> _addEquipment() async {
    final added = await showModalBottomSheet<NewEquipment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.surfaceCard,
      builder: (_) => const NewEquipmentSheet(),
    );
    if (added == null || !mounted) return;
    setState(() {
      _equipment = EquipmentRecord(Equipment(tag: 'New', name: added.name), added.site, const []);
      _newCategory = added.category;
      _step = 2;
    });
  }

  Widget _chooseEquipment() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const Text('Which equipment has the fault?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        for (final r in _records) ...[
          EquipmentTile(
            record: r,
            onTap: () => setState(() {
              _equipment = r;
              _newCategory = null;
              _step = 2;
            }),
          ),
          const SizedBox(height: 10),
        ],
        SecondaryButton('Something else', icon: Icons.add, onPressed: _addEquipment),
      ],
    );
  }

  Widget _describe() {
    final length = _description.text.length;
    final tooShort = _showErrors && _description.text.trim().length < 10;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            children: [
              const _Label('Equipment'),
              EquipmentTile(
                record: _equipment!,
                trailing: TextButton(onPressed: () => setState(() => _step = 1), child: const Text('Change')),
              ),
              const SizedBox(height: 22),
              const _Label('What is happening?'),
              TextField(
                controller: _description,
                maxLines: 5,
                minLines: 4,
                maxLength: maxDescription,
                style: const TextStyle(fontSize: 15, height: 1.5),
                decoration: InputDecoration(
                  hintText: 'What does it do, since when, and who is affected?',
                  counterText: '',
                  errorText: tooShort ? 'Add a few words so the engineer knows what to expect.' : null,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Expanded(
                    child: Text('Be specific — it speeds up the first visit',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ),
                  Text('$length/$maxDescription', style: AppTheme.mono.copyWith(fontSize: 12)),
                ],
              ),
              const SizedBox(height: 22),
              const _Label('How urgent?'),
              ChoiceRow<Urgency>(
                values: Urgency.values,
                selected: _urgency,
                label: (u) => u.label,
                onSelected: (u) => setState(() => _urgency = u),
              ),
              const SizedBox(height: 10),
              Text(
                switch (_urgency) {
                  Urgency.urgent => 'Urgent requests are reviewed by a dispatcher within 30 minutes.',
                  Urgency.normal => 'An engineer is usually booked within one working day.',
                  Urgency.low => 'We will fit it in around planned maintenance, within three days.',
                },
                style: TextStyle(
                    fontSize: 13, color: _urgency == Urgency.urgent ? AppTheme.danger : AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        _BottomBar(
          secondary: ('Back', _back),
          primary: ('Add photos', _toPhotos),
        ),
      ],
    );
  }

  Widget _photos() => PhotoUploadStep(simulate: AppScope.read(context).isDemo, onSubmit: submit);
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textBody)),
      );
}

/// Back / Next buttons pinned to the bottom of a step.
class _BottomBar extends StatelessWidget {
  final (String, VoidCallback) secondary;
  final (String, VoidCallback) primary;

  const _BottomBar({required this.secondary, required this.primary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.border))),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: OutlinedButton(
              onPressed: secondary.$2,
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: Text(secondary.$1),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: ElevatedButton(
              onPressed: primary.$2,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: Text(primary.$1),
            ),
          ),
        ],
      ),
    );
  }
}

/// One piece of equipment: a tag tile, its name and serial and site.
class EquipmentTile extends StatelessWidget {
  final EquipmentRecord record;
  final VoidCallback? onTap;
  final Widget? trailing;

  const EquipmentTile({super.key, required this.record, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final e = record.equipment;
    final short = e.tag.split('-').last;
    return Material(
      color: AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppTheme.border),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration:
                    BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                child: Text(short,
                    style: const TextStyle(
                        fontFamily: AppTheme.fontMono, fontWeight: FontWeight.w500, color: AppTheme.accentHover)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      [if (e.serial.isNotEmpty) e.serial, record.site].join(' · '),
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              trailing ?? const Icon(Icons.chevron_right, color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
