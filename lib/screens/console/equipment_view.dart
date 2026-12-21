import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// One piece of equipment and the requests raised against it.
class EquipmentRecord {
  final Equipment equipment;
  final String site;
  final List<ServiceRequest> requests; // newest first

  const EquipmentRecord(this.equipment, this.site, this.requests);

  ServiceRequest? get openRequest => requests.where((r) => r.status.isOpen).firstOrNull;
  String get model => equipment.details['Model'] ?? '—';
  String get lastService => equipment.details['Last service'] ?? 'No service on record';

  static List<EquipmentRecord> fromRequests(List<ServiceRequest> requests) {
    final byTag = <String, List<ServiceRequest>>{};
    for (final r in requests) {
      byTag.putIfAbsent(r.equipment.tag, () => []).add(r);
    }
    return [for (final list in byTag.values) EquipmentRecord(list.first.equipment, list.first.site, list)];
  }
}

/// Customer's equipment register (PRACFIELD-34): what is installed, when it
/// was last serviced, and whether a request is open on it.
class EquipmentView extends StatelessWidget {
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onReport;

  const EquipmentView({super.key, required this.onOpen, required this.onReport});

  @override
  Widget build(BuildContext context) {
    final records = EquipmentRecord.fromRequests(AppScope.of(context).visibleRequests);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in records) ...[
          _EquipmentRow(record: e, onOpen: onOpen, onReport: onReport),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _EquipmentRow extends StatelessWidget {
  final EquipmentRecord record;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onReport;

  const _EquipmentRow({required this.record, required this.onOpen, required this.onReport});

  @override
  Widget build(BuildContext context) {
    final e = record.equipment;
    final open = record.openRequest;
    final latest = record.requests.first;
    final info = Row(
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(13)),
          child: Icon(latest.category.icon, color: AppTheme.accent, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${e.tag}${e.serial.isEmpty ? '' : ' · ${e.serial}'} · ${record.site}',
                  style: AppTheme.mono.copyWith(fontSize: 12)),
              const SizedBox(height: 6),
              Text('Model ${record.model} · Last service ${record.lastService}',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
            ],
          ),
        ),
      ],
    );
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (open != null)
          ActionChip(
            avatar: const Icon(Icons.build_circle_outlined, size: 18, color: AppTheme.warning),
            label: Text('Open request ${open.id}'),
            onPressed: () => onOpen(open.id),
          )
        else
          TextButton(onPressed: () => onOpen(latest.id), child: const Text('Last request')),
        OutlinedButton(onPressed: () => onReport(e.name), child: const Text('Report a fault')),
      ],
    );
    return SurfaceCard(
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth < 640) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [info, const SizedBox(height: 12), actions]);
        }
        return Row(children: [Expanded(child: info), const SizedBox(width: 16), actions]);
      }),
    );
  }
}
