import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'people_dialogs.dart';

/// Dispatcher's technician roster (PRACFIELD-31): skills, availability and
/// each engineer's open jobs, with a link to every job.
class TechniciansView extends StatelessWidget {
  final ValueChanged<String> onOpen;

  const TechniciansView({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final requests = app.allRequests;
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 16.0;
      final columns = constraints.maxWidth >= 1000 ? 3 : (constraints.maxWidth >= 640 ? 2 : 1);
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton(onPressed: () => editTechnician(context), child: const Text('Add engineer')),
          const SizedBox(height: gap),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final t in app.technicians)
                SizedBox(
                  width: width,
                  child: _TechnicianCard(
                    technician: t,
                    jobs: requests.where((r) => r.technician == t.shortName && r.status.isOpen).toList(),
                    onOpen: onOpen,
                  ),
                ),
            ],
          ),
        ],
      );
    });
  }
}

class _TechnicianCard extends StatelessWidget {
  final Technician technician;
  final List<ServiceRequest> jobs;
  final ValueChanged<String> onOpen;

  const _TechnicianCard({required this.technician, required this.jobs, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final t = technician;
    final current = jobs.where((r) => r.status == RequestStatus.onSite).firstOrNull;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(t.initials, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text([t.engineerId, t.note].where((s) => s.isNotEmpty).join(' · '),
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit ${t.name}',
                onPressed: () => editTechnician(context, t),
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
            ],
          ),
          if (!t.hasLogin) ...[
            const SizedBox(height: 12),
            Text(
              t.email.isEmpty
                  ? 'No login yet. Edit to add the email they will sign in with.'
                  : 'No login yet. Ask them to create an account with ${t.email}.',
              style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.warning),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in t.skills)
                Pill(label: s, foreground: AppTheme.accentHover, background: AppTheme.accentTint),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _Figure('Open jobs', '${jobs.length}')),
              Expanded(child: _Figure('Status', current == null ? 'Available' : 'On a job')),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: AppTheme.borderSubtle),
          const SizedBox(height: 10),
          if (jobs.isEmpty)
            const Text('No open jobs.', style: TextStyle(fontSize: 13, color: AppTheme.textMuted))
          else
            for (final r in jobs)
              InkWell(
                onTap: () => onOpen(r.id),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Text(r.id, style: AppTheme.mono.copyWith(fontSize: 12)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(r.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      Pill.status(r.status),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  final String label;
  final String value;

  const _Figure(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
      ],
    );
  }
}
