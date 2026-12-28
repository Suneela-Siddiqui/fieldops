import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../models/service_request.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common.dart';

enum RequestTab { all, open, resolved }

extension on RequestTab {
  String get label => switch (this) {
        RequestTab.all => 'All',
        RequestTab.open => 'Open',
        RequestTab.resolved => 'Resolved',
      };

  bool matches(ServiceRequest r) => switch (this) {
        RequestTab.all => true,
        RequestTab.open => r.status.isOpen,
        RequestTab.resolved => r.status == RequestStatus.resolved,
      };
}

/// "My requests" on the customer's phone (PRACFIELD-41): All / Open /
/// Resolved tabs and one card per request with its status and engineer.
class MyRequestsView extends StatefulWidget {
  final ValueChanged<String> onOpen;

  const MyRequestsView({super.key, required this.onOpen});

  @override
  State<MyRequestsView> createState() => _MyRequestsViewState();
}

class _MyRequestsViewState extends State<MyRequestsView> {
  RequestTab _tab = RequestTab.all;

  @override
  Widget build(BuildContext context) {
    final requests = AppScope.of(context).visibleRequests;
    final shown = requests.where(_tab.matches).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceRow<RequestTab>(
          values: RequestTab.values,
          selected: _tab,
          label: (t) => '${t.label} ${requests.where(t.matches).length}',
          onSelected: (t) => setState(() => _tab = t),
          height: 38,
        ),
        const SizedBox(height: 14),
        if (shown.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Text('Nothing here yet.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
          )
        else
          for (final r in shown) ...[
            CustomerRequestCard(request: r, onTap: () => widget.onOpen(r.id)),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

/// "raised 08:12" → "Today, 08:12"; "2 days ago" stays as it is.
String friendlyRaised(String raised) {
  final time = RegExp(r'^raised (\d\d:\d\d)$').firstMatch(raised);
  if (time != null) return 'Today, ${time[1]}';
  if (raised == 'raised just now') return 'Just now';
  if (raised == 'raised yesterday') return 'Yesterday';
  return raised;
}

class CustomerRequestCard extends StatelessWidget {
  final ServiceRequest request;
  final VoidCallback onTap;

  const CustomerRequestCard({super.key, required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final engineer = r.status == RequestStatus.cancelled
        ? 'Not needed'
        : !r.status.isOpen
            ? 'Closed'
            : r.technician ?? 'Awaiting engineer';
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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(r.id, style: AppTheme.mono.copyWith(fontSize: 12)),
                  const Spacer(),
                  Pill.status(r.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(r.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35)),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 15, color: AppTheme.textMuted),
                  const SizedBox(width: 5),
                  Text(friendlyRaised(r.raised), style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                  const Spacer(),
                  Text(
                    engineer,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: r.status.isOpen && r.technician != null ? AppTheme.accent : AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
