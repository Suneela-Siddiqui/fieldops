import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/billing.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// One part and how many were fitted, across which jobs.
class PartTotal {
  final String name;
  final int quantity;
  final List<String> requestIds;

  const PartTotal(this.name, this.quantity, this.requestIds);

  static List<PartTotal> fromRequests(List<ServiceRequest> requests) {
    final qty = <String, int>{};
    final jobs = <String, List<String>>{};
    for (final r in requests) {
      for (final p in r.parts) {
        qty[p.name] = (qty[p.name] ?? 0) + p.quantity;
        jobs.putIfAbsent(p.name, () => []).add(r.id);
      }
    }
    final list = [for (final n in qty.keys) PartTotal(n, qty[n]!, jobs[n]!)];
    list.sort((a, b) => b.quantity.compareTo(a.quantity));
    return list;
  }
}

/// Technician parts page (PRACFIELD-36): jobs waiting on parts, and every
/// part fitted across their jobs.
class PartsView extends StatelessWidget {
  final ValueChanged<String> onOpen;

  const PartsView({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final requests = AppScope.of(context).visibleRequests;
    final onHold = requests.where((r) => r.status == RequestStatus.partsHold).toList();
    final totals = PartTotal.fromRequests(requests);
    const muted = TextStyle(fontSize: 13, color: AppTheme.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Eyebrow('Waiting on parts'),
              const SizedBox(height: 8),
              if (onHold.isEmpty)
                const Text('No jobs are on parts hold.', style: muted)
              else
                for (final r in onHold)
                  // Transparent Material so the tap ripple shows on the card.
                  Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.pause_circle_outline, color: AppTheme.warning),
                      title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${r.id} · ${r.customer} · ${r.site}', style: muted),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => onOpen(r.id),
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Eyebrow('Parts fitted'),
              const SizedBox(height: 8),
              if (totals.isEmpty)
                const Text('No parts logged on your jobs yet.', style: muted)
              else
                for (final p in totals)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration:
                              BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(10)),
                          child: Text('×${p.quantity}',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.accent)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              Text('${formatMoney(PriceList.partPrice(p.name))} each', style: muted),
                            ],
                          ),
                        ),
                        Wrap(
                          spacing: 4,
                          children: [
                            for (final id in p.requestIds) TextButton(onPressed: () => onOpen(id), child: Text(id)),
                          ],
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
