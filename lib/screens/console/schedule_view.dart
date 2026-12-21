import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Booked visits grouped by day (PRACFIELD-19). Dispatchers see every
/// technician's visits; technicians see their own ("Today").
class ScheduleView extends StatelessWidget {
  final ValueChanged<String> onOpen;

  const ScheduleView({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final visits = AppScope.of(context)
        .visibleRequests
        .where((r) => r.scheduledFor != null && r.status.isOpen && !r.scheduledFor!.isBefore(today))
        .toList()
      ..sort((a, b) => a.scheduledFor!.compareTo(b.scheduledFor!));

    if (visits.isEmpty) {
      return const SurfaceCard(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Text(
          'No visits booked yet. Open an assigned request and choose "Schedule visit".',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
        ),
      );
    }

    final byDay = <DateTime, List<ServiceRequest>>{};
    for (final r in visits) {
      final t = r.scheduledFor!;
      byDay.putIfAbsent(DateTime(t.year, t.month, t.day), () => []).add(r);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in byDay.entries) ...[
          if (entry.key != byDay.keys.first) const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Eyebrow(_dayLabel(entry.key, today)),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              border: Border.all(color: AppTheme.border),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              children: [
                for (final r in entry.value) _VisitRow(request: r, onTap: () => onOpen(r.id)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _dayLabel(DateTime day, DateTime today) {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final date = '${weekdays[day.weekday - 1]} ${day.day} ${months[day.month - 1]}';
    final diff = day.difference(today).inDays;
    return diff == 0
        ? 'Today · $date'
        : diff == 1
            ? 'Tomorrow · $date'
            : date;
  }
}

class _VisitRow extends StatelessWidget {
  final ServiceRequest request;
  final VoidCallback onTap;

  const _VisitRow({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final t = r.scheduledFor!;
    final time = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.borderSubtle))),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              child: Text(time, style: AppTheme.mono.copyWith(fontSize: 15, color: AppTheme.textPrimary)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text('${r.id} · ${r.site} · ${r.technician ?? 'Unassigned'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Pill.status(r.status),
          ],
        ),
      ),
    );
  }
}
