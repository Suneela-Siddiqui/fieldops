import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/app_state.dart';
import '../../../app/device.dart';
import '../../../models/service_request.dart';
import '../../../theme/app_theme.dart';

/// How a job shows on the technician's phone.
enum JobState { done, inProgress, next, partsHold, assigned, cancelled }

extension JobStateX on JobState {
  String get label => switch (this) {
        JobState.done => 'Done',
        JobState.inProgress => 'In progress',
        JobState.next => 'Next',
        JobState.partsHold => 'Parts hold',
        JobState.assigned => 'Assigned',
        JobState.cancelled => 'Cancelled',
      };

  (Color, Color) get colors => switch (this) {
        JobState.done => (AppTheme.success, AppTheme.successTint),
        JobState.inProgress || JobState.next => (AppTheme.warning, AppTheme.warningTint),
        JobState.cancelled => (AppTheme.textSecondary, AppTheme.surfaceSelected),
        JobState.partsHold => (AppTheme.danger, AppTheme.dangerTint),
        JobState.assigned => (AppTheme.textBody, AppTheme.surfaceSelected),
      };
}

/// The technician's jobs in visit order: booked visits by time, then the
/// unbooked ones, then finished jobs. The first open job that can be worked
/// is "Next".
List<(ServiceRequest, JobState)> jobsInOrder(List<ServiceRequest> jobs) {
  int rank(ServiceRequest r) => switch (r.status) {
        RequestStatus.resolved || RequestStatus.cancelled => 2,
        RequestStatus.partsHold => 1,
        _ => 0,
      };
  final sorted = [...jobs]..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      final at = a.scheduledFor, bt = b.scheduledFor;
      if (at == null || bt == null) return at == null ? (bt == null ? 0 : 1) : -1;
      return at.compareTo(bt);
    });
  var nextTaken = sorted.any((r) => r.status == RequestStatus.onSite);
  return [
    for (final r in sorted)
      (
        r,
        switch (r.status) {
          RequestStatus.resolved => JobState.done,
          RequestStatus.cancelled => JobState.cancelled,
          RequestStatus.onSite => JobState.inProgress,
          RequestStatus.partsHold => JobState.partsHold,
          _ when !nextTaken => (() {
              nextTaken = true;
              return JobState.next;
            })(),
          _ => JobState.assigned,
        }
      ),
  ];
}

/// Today's jobs on the technician's phone (PRACFIELD-45): a summary strip,
/// then one card per job with Navigate and Open job.
class TodaysJobsView extends StatelessWidget {
  final ValueChanged<String> onOpen;

  const TodaysJobsView({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final jobs = jobsInOrder(AppScope.of(context).visibleRequests);
    final next = jobs.where((j) => j.$2 == JobState.next || j.$2 == JobState.inProgress).firstOrNull;
    final done = jobs.where((j) => j.$2 == JobState.done).length;
    final open = jobs.length - done;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: AppTheme.surfaceInk, borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
          child: Row(
            children: [
              _Summary(
                label: next?.$2 == JobState.inProgress ? 'On job' : 'Next',
                value: next == null
                    ? '—'
                    : next.$1.scheduledFor == null
                        ? 'Unbooked'
                        : formatTime(next.$1.scheduledFor!),
              ),
              _Summary(label: 'Open', value: '$open'),
              _Summary(label: 'Done', value: '$done of ${jobs.length}'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final (r, state) in jobs) ...[
          JobCard(request: r, state: state, onOpen: () => onOpen(r.id)),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  final String label;
  final String value;

  const _Summary({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: AppTheme.textMuted)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }
}

/// Opens the maps app on the site (PRACFIELD-48), or copies the address
/// when no maps app is available.
Future<void> navigateTo(BuildContext context, ServiceRequest r) async {
  final messenger = ScaffoldMessenger.of(context);
  if (await DeviceScope.of(context).openMaps('${r.site}, ${r.customer}')) return;
  await Clipboard.setData(ClipboardData(text: r.site));
  messenger.showSnackBar(SnackBar(content: Text('Address copied: ${r.site}')));
}

class JobCard extends StatelessWidget {
  final ServiceRequest request;
  final JobState state;
  final VoidCallback onOpen;

  const JobCard({super.key, required this.request, required this.state, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final (fg, bg) = state.colors;
    final finished = state == JobState.done;
    return Material(
      color: AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppTheme.border),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: state == JobState.assigned ? AppTheme.borderInput : fg),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(r.scheduledFor == null ? 'Unbooked' : formatTime(r.scheduledFor!),
                              style: AppTheme.mono
                                  .copyWith(fontSize: 15, fontWeight: FontWeight.w500, color: AppTheme.textPrimary)),
                          const SizedBox(width: 8),
                          Text(r.id, style: AppTheme.mono.copyWith(fontSize: 12)),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
                            child: Text(state.label,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(r.title,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: finished ? AppTheme.textSecondary : AppTheme.textPrimary)),
                      const SizedBox(height: 3),
                      Text(r.site, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                      if (!finished) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => navigateTo(context, r),
                                icon: const Icon(Icons.near_me_outlined, size: 18),
                                label: const Text('Navigate'),
                                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed: onOpen,
                                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                                child: const Text('Open job'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
