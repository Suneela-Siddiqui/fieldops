import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'console_shell.dart' show SearchField;

enum QueueFilter { all, unassigned, slaRisk, open }

/// PRACFIELD-21: the queue can be ordered by arrival or by priority.
enum QueueSort { newest, priority }

extension QueueSortX on QueueSort {
  String get label => switch (this) {
        QueueSort.newest => 'Newest first',
        QueueSort.priority => 'Highest priority first',
      };
}

extension on QueueFilter {
  String get label => switch (this) {
        QueueFilter.all => 'All',
        QueueFilter.unassigned => 'Unassigned',
        QueueFilter.slaRisk => 'SLA risk',
        QueueFilter.open => 'Open',
      };

  bool matches(ServiceRequest r) => switch (this) {
        QueueFilter.all => true,
        QueueFilter.unassigned => r.isUnassigned && r.status.isOpen,
        QueueFilter.slaRisk => (r.slaState(DateTime.now()) ?? SlaState.onTrack) != SlaState.onTrack,
        QueueFilter.open => r.status.isOpen,
      };
}

/// The request list: the dispatcher's queue, the customer's "My requests"
/// and the technician's "My jobs". A table when there is room, cards on a
/// phone.
class QueueView extends StatefulWidget {
  final String query;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onOpen;

  const QueueView({super.key, required this.query, required this.onQueryChanged, required this.onOpen});

  @override
  State<QueueView> createState() => _QueueViewState();
}

class _QueueViewState extends State<QueueView> {
  QueueFilter _filter = QueueFilter.all;
  QueueSort _sort = QueueSort.newest;

  bool _matchesQuery(ServiceRequest r) {
    final q = widget.query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [r.id, r.title, r.customer, r.technician ?? '', r.equipment.tag]
        .any((field) => field.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.role;
    final visible = app.visibleRequests;
    final rows = visible.where((r) => _filter.matches(r) && _matchesQuery(r)).toList();
    if (_sort == QueueSort.priority) {
      // Stable: equal priorities keep their newest-first order.
      final order = {for (final (i, r) in rows.indexed) r.id: i};
      rows.sort((a, b) {
        final byPriority = a.priority.index.compareTo(b.priority.index);
        return byPriority != 0 ? byPriority : order[a.id]!.compareTo(order[b.id]!);
      });
    }
    final wide = Breakpoints.isWide(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!wide) ...[
          SearchField(value: widget.query, onChanged: widget.onQueryChanged),
          const SizedBox(height: 16),
        ],
        _StatsRow(stats: _statsFor(role, visible)),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final asTable = constraints.maxWidth >= Breakpoints.table;
            return Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppTheme.surfaceCard,
                border: Border.all(color: AppTheme.border),
                borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Toolbar(
                    showFilters: role == UserRole.dispatcher,
                    filter: _filter,
                    onFilter: (f) => setState(() => _filter = f),
                    sort: _sort,
                    onSort: (s) => setState(() => _sort = s),
                  ),
                  if (rows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                      child: Text('Nothing matches right now.',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
                    )
                  else if (asTable) ...[
                    const _TableHeader(),
                    for (final r in rows) _TableRow(request: r, onTap: () => widget.onOpen(r.id)),
                  ] else
                    for (final r in rows) _RequestCard(request: r, onTap: () => widget.onOpen(r.id)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  List<_Stat> _statsFor(UserRole role, List<ServiceRequest> requests) {
    int count(bool Function(ServiceRequest) test) => requests.where(test).length;
    final open = requests.where((r) => r.status.isOpen);
    final engineers = open.map((r) => r.technician).whereType<String>().toSet().length;

    return switch (role) {
      UserRole.dispatcher => [
          _Stat('New', count((r) => r.status == RequestStatus.newRequest), 'Awaiting assignment', AppTheme.accent),
          _Stat('Assigned', count((r) => r.status.isOpen && !r.isUnassigned), 'In flight across $engineers engineers',
              AppTheme.textPrimary),
          _Stat('SLA risk', count((r) => QueueFilter.slaRisk.matches(r)), 'Due within 4h or overdue', AppTheme.warning),
          _Stat('Resolved', count((r) => r.status == RequestStatus.resolved), 'Closed this week', AppTheme.success),
        ],
      UserRole.customer => [
          _Stat('Open', open.length, '${count((r) => r.status.isOpen && !r.isUnassigned)} with a technician assigned',
              AppTheme.accent),
          _Stat('Awaiting assignment', count((r) => r.status == RequestStatus.newRequest), 'Dispatch is on it',
              AppTheme.warning),
          _Stat('Resolved', count((r) => r.status == RequestStatus.resolved), 'This month', AppTheme.success),
        ],
      UserRole.technician => [
          _Stat('Open jobs', open.length, 'Assigned to you', AppTheme.accent),
          _Stat('In progress', count((r) => r.status == RequestStatus.onSite), 'Started on site', AppTheme.textPrimary),
          _Stat('Parts waiting', count((r) => r.status == RequestStatus.partsHold), 'Blocked on a delivery',
              AppTheme.warning),
        ],
    };
  }
}

class _Stat {
  final String label;
  final int value;
  final String note;
  final Color color;

  const _Stat(this.label, this.value, this.note, this.color);
}

class _StatsRow extends StatelessWidget {
  final List<_Stat> stats;

  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 14.0;
      final columns = constraints.maxWidth >= 680 ? stats.length : 2;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final s in stats)
            SizedBox(
              width: width,
              child: SurfaceCard(
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.eyebrow),
                    const SizedBox(height: 4),
                    Text('${s.value}',
                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -1, color: s.color)),
                    const SizedBox(height: 4),
                    Text(s.note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _Toolbar extends StatelessWidget {
  final bool showFilters;
  final QueueFilter filter;
  final ValueChanged<QueueFilter> onFilter;

  final QueueSort sort;
  final ValueChanged<QueueSort> onSort;

  const _Toolbar({
    required this.showFilters,
    required this.filter,
    required this.onFilter,
    required this.sort,
    required this.onSort,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.border))),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 10,
        children: [
          if (showFilters)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in QueueFilter.values)
                  Material(
                    color: f == filter ? AppTheme.surfaceSelected : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      onTap: () => onFilter(f),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        child: Text(f.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: f == filter ? AppTheme.textPrimary : AppTheme.textSecondary,
                            )),
                      ),
                    ),
                  ),
              ],
            ),
          PopupMenuButton<QueueSort>(
            tooltip: 'Sort requests',
            initialValue: sort,
            onSelected: onSort,
            itemBuilder: (_) => [for (final s in QueueSort.values) PopupMenuItem(value: s, child: Text(s.label))],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sort, size: 16, color: AppTheme.textSecondary),
                const SizedBox(width: 6),
                Text('Sorted by ${sort.label.toLowerCase()}',
                    style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Column layout shared by the header and every row so they line up.
class _Columns extends StatelessWidget {
  final List<Widget> cells;

  const _Columns(this.cells);

  static const _flex = [0, 17, 10, 10, 0, 0, 0];
  static const _fixed = [88.0, 0.0, 0.0, 0.0, 74.0, 116.0, 104.0];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < cells.length; i++)
          _flex[i] > 0
              ? Expanded(flex: _flex[i], child: Padding(padding: const EdgeInsets.only(right: 12), child: cells[i]))
              : SizedBox(width: _fixed[i], child: cells[i]),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceSunken,
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: const _Columns([
        Eyebrow('ID'),
        Eyebrow('Request'),
        Eyebrow('Customer'),
        Eyebrow('Technician'),
        Eyebrow('Priority'),
        Eyebrow('SLA'),
        Eyebrow('Status'),
      ]),
    );
  }
}

class _TableRow extends StatelessWidget {
  final ServiceRequest request;
  final VoidCallback onTap;

  const _TableRow({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = request;
    const cell = TextStyle(fontSize: 13, color: AppTheme.textBody);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: _rowDecoration(r),
        child: _Columns([
          Text(r.id, style: AppTheme.mono),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              Text(_metaLine(r), style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
            ],
          ),
          Text(r.customer, maxLines: 1, overflow: TextOverflow.ellipsis, style: cell),
          Text(r.technician ?? 'Unassigned',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: cell.copyWith(color: r.isUnassigned ? AppTheme.warning : AppTheme.textBody)),
          Text(r.priority.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: r.priority.color)),
          Align(
            alignment: Alignment.centerLeft,
            child: r.slaState(DateTime.now()) == null
                ? const Text('—', style: TextStyle(color: AppTheme.textMuted))
                : SlaBadge(request: r, compact: true),
          ),
          Align(alignment: Alignment.centerLeft, child: Pill.status(r.status)),
        ]),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final ServiceRequest request;
  final VoidCallback onTap;

  const _RequestCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = request;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: _rowDecoration(r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(r.id, style: AppTheme.mono.copyWith(fontSize: 12)),
                const SizedBox(width: 8),
                Text('· ${r.priority.label}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: r.priority.color)),
                const Spacer(),
                SlaBadge(request: r, compact: true),
                const SizedBox(width: 6),
                Pill.status(r.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(r.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              '${r.customer} · ${r.technician ?? 'Unassigned'} · ${_metaLine(r)}',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Urgent requests get a red edge so they stand out in the list (PRACFIELD-21).
BoxDecoration _rowDecoration(ServiceRequest r) => BoxDecoration(
      border: Border(
        left: BorderSide(color: r.priority == Priority.urgent ? AppTheme.danger : Colors.transparent, width: 3),
        bottom: const BorderSide(color: AppTheme.borderSubtle),
      ),
    );

/// "RTU-04 · raised 08:12", plus the booked visit when there is one.
String _metaLine(ServiceRequest r) => r.scheduledFor == null || !r.status.isOpen
    ? r.meta
    : '${r.meta} · visit ${formatDeadline(r.scheduledFor!, DateTime.now())}';
