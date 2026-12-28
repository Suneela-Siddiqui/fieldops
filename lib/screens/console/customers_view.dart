import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// One customer account, built from its requests.
class CustomerAccount {
  final String name;
  final Contact contact;
  final Set<String> sites;
  final int open;
  final int resolved;

  const CustomerAccount(this.name, this.contact, this.sites, this.open, this.resolved);

  static List<CustomerAccount> fromRequests(List<ServiceRequest> requests) {
    final byName = <String, List<ServiceRequest>>{};
    for (final r in requests) {
      byName.putIfAbsent(r.customer, () => []).add(r);
    }
    final accounts = [
      for (final e in byName.entries)
        CustomerAccount(
          e.key,
          e.value.first.contact,
          {for (final r in e.value) r.site},
          e.value.where((r) => r.status.isOpen).length,
          e.value.where((r) => r.status == RequestStatus.resolved).length,
        ),
    ];
    // Busiest accounts first.
    accounts.sort((a, b) => b.open != a.open ? b.open.compareTo(a.open) : a.name.compareTo(b.name));
    return accounts;
  }
}

/// Dispatcher's customer list (PRACFIELD-32): contact, sites and request
/// counts, with a shortcut to that customer's requests.
class CustomersView extends StatelessWidget {
  final ValueChanged<String> onShowRequests;

  const CustomersView({super.key, required this.onShowRequests});

  @override
  Widget build(BuildContext context) {
    final accounts = CustomerAccount.fromRequests(AppScope.of(context).allRequests);
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 16.0;
      final columns = constraints.maxWidth >= 900 ? 2 : 1;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final a in accounts)
            SizedBox(width: width, child: _CustomerCard(account: a, onShowRequests: onShowRequests)),
        ],
      );
    });
  }
}

class _CustomerCard extends StatelessWidget {
  final CustomerAccount account;
  final ValueChanged<String> onShowRequests;

  const _CustomerCard({required this.account, required this.onShowRequests});

  @override
  Widget build(BuildContext context) {
    final a = account;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(13)),
                child: const Icon(Icons.apartment_outlined, color: AppTheme.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text('${a.contact.name} · ${a.contact.role}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
              if (a.open > 0)
                Pill(label: '${a.open} open', foreground: AppTheme.accentHover, background: AppTheme.accentTint),
            ],
          ),
          const SizedBox(height: 14),
          Text([a.contact.phone, a.contact.email].where((s) => s.isNotEmpty).join(' · '),
              style: const TextStyle(fontSize: 13, color: AppTheme.textBody)),
          const SizedBox(height: 12),
          Eyebrow('Sites · ${a.sites.length}'),
          const SizedBox(height: 6),
          for (final s in a.sites)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(s, style: const TextStyle(fontSize: 13, color: AppTheme.textBody)),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text('${a.open} open · ${a.resolved} resolved',
                    style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              ),
              LinkText('View requests →', fontSize: 13, onTap: () => onShowRequests(a.name)),
            ],
          ),
        ],
      ),
    );
  }
}
