import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Key service numbers for the dispatcher (PRACFIELD-33).
class ServiceReport {
  final int open;
  final int resolved;
  final int overdue;

  /// Share of requests with an SLA that were resolved or are still inside
  /// it, 0 to 100; null when no request has an SLA.
  final int? slaCompliance;
  final Map<String, int> openByPriority;
  final Map<String, int> byCategory;
  final Map<String, int> openByTechnician;

  const ServiceReport({
    required this.open,
    required this.resolved,
    required this.overdue,
    required this.slaCompliance,
    required this.openByPriority,
    required this.byCategory,
    required this.openByTechnician,
  });

  factory ServiceReport.from(
    List<ServiceRequest> requests,
    DateTime now, {
    List<Technician> technicians = Technician.roster,
  }) {
    final open = requests.where((r) => r.status.isOpen).toList();
    final withSla = requests.where((r) => r.slaDue != null && r.status != RequestStatus.cancelled).toList();
    final breached = withSla.where((r) => r.slaState(now) == SlaState.overdue).length;
    return ServiceReport(
      open: open.length,
      resolved: requests.where((r) => r.status == RequestStatus.resolved).length,
      overdue: breached,
      slaCompliance: withSla.isEmpty ? null : ((withSla.length - breached) * 100 / withSla.length).round(),
      openByPriority: {
        for (final p in Priority.values) p.label: open.where((r) => r.priority == p).length,
      },
      byCategory: {
        for (final c in RequestCategory.values) c.label: requests.where((r) => r.category == c).length,
      },
      openByTechnician: {
        for (final t in technicians) t.name: open.where((r) => r.technician == t.shortName).length,
        'Unassigned': open.where((r) => r.isUnassigned).length,
      },
    );
  }
}

class ReportsView extends StatelessWidget {
  const ReportsView({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final report = ServiceReport.from(app.allRequests, DateTime.now(), technicians: app.technicians);
    final tiles = [
      _Tile('Open', '${report.open}', 'Requests not yet resolved'),
      _Tile('Resolved', '${report.resolved}', 'Closed in this period'),
      _Tile('Overdue', '${report.overdue}', 'Past their SLA deadline'),
      _Tile('SLA compliance', report.slaCompliance == null ? '—' : '${report.slaCompliance}%',
          'Resolved or still inside SLA'),
    ];
    final charts = [
      _BarCard(title: 'Open requests by priority', data: report.openByPriority),
      _BarCard(title: 'All requests by category', data: report.byCategory),
      _BarCard(title: 'Open jobs per technician', data: report.openByTechnician),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 14.0;
      final w = constraints.maxWidth;
      final tileCols = w >= 680 ? 4 : 2;
      final chartCols = w >= 1000 ? 3 : (w >= 640 ? 2 : 1);
      double width(int cols) => (w - gap * (cols - 1)) / cols;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [for (final t in tiles) SizedBox(width: width(tileCols), child: t)]),
          const SizedBox(height: 20),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [for (final c in charts) SizedBox(width: width(chartCols), child: c)],
          ),
        ],
      );
    });
  }
}

/// A headline number: no chart needed.
class _Tile extends StatelessWidget {
  final String label;
  final String value;
  final String note;

  const _Tile(this.label, this.value, this.note);

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(label),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -1)),
          const SizedBox(height: 4),
          Text(note, maxLines: 2, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

/// Horizontal bars for one series: a single hue (magnitude only), a direct
/// value label on each row, and a hover tooltip. The labelled rows double as
/// the table view.
class _BarCard extends StatelessWidget {
  final String title;
  final Map<String, int> data;

  const _BarCard({required this.title, required this.data});

  @override
  Widget build(BuildContext context) {
    final max = data.values.fold<int>(0, (m, v) => v > m ? v : m);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          for (final e in data.entries)
            Tooltip(
              message: '${e.key}: ${e.value}',
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(e.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppTheme.textBody)),
                    ),
                    Expanded(
                      child: LayoutBuilder(builder: (context, c) {
                        final fraction = max == 0 ? 0.0 : e.value / max;
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            height: 12,
                            width: e.value == 0 ? 2 : c.maxWidth * fraction,
                            decoration: BoxDecoration(
                              color: e.value == 0 ? AppTheme.border : AppTheme.accent,
                              borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                            ),
                          ),
                        );
                      }),
                    ),
                    SizedBox(
                      width: 32,
                      child: Text('${e.value}',
                          textAlign: TextAlign.right,
                          style: AppTheme.mono.copyWith(fontSize: 13, color: AppTheme.textPrimary)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
