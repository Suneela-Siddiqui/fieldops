import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'people_dialogs.dart';

/// One customer with what its requests add up to.
class CustomerAccount {
  final Customer customer;
  final Set<String> sites;
  final int open;
  final int resolved;

  const CustomerAccount(this.customer, this.sites, this.open, this.resolved);

  static List<CustomerAccount> from(List<Customer> customers, List<ServiceRequest> requests) {
    final byName = <String, List<ServiceRequest>>{};
    for (final r in requests) {
      byName.putIfAbsent(r.customer, () => []).add(r);
    }
    final accounts = [
      for (final c in customers)
        CustomerAccount(
          c,
          {for (final r in byName[c.name] ?? const []) r.site},
          (byName[c.name] ?? const []).where((r) => r.status.isOpen).length,
          (byName[c.name] ?? const []).where((r) => r.status == RequestStatus.resolved).length,
        ),
    ];
    // Busiest accounts first.
    accounts.sort((a, b) => b.open != a.open ? b.open.compareTo(a.open) : a.customer.name.compareTo(b.customer.name));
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
    final app = AppScope.of(context);
    final accounts = CustomerAccount.from(app.customers, app.allRequests);
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 16.0;
      final columns = constraints.maxWidth >= 900 ? 2 : 1;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton(onPressed: () => addCustomer(context), child: const Text('Add customer')),
          const SizedBox(height: gap),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final a in accounts)
                SizedBox(width: width, child: _CustomerCard(account: a, onShowRequests: onShowRequests)),
            ],
          ),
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
                child: Text(a.customer.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
              if (a.open > 0)
                Pill(label: '${a.open} open', foreground: AppTheme.accentHover, background: AppTheme.accentTint),
              IconButton(
                tooltip: 'Edit ${a.customer.name}',
                onPressed: () => renameCustomer(context, a.customer),
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Eyebrow('Contacts · ${a.customer.contacts.length}'),
          for (final c in a.customer.contacts) _ContactRow(customer: a.customer, contact: c),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: LinkText('Add contact', fontSize: 13, onTap: () => editContact(context, a.customer)),
          ),
          const SizedBox(height: 14),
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
              LinkText('View requests →', fontSize: 13, onTap: () => onShowRequests(a.customer.name)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final Customer customer;
  final Contact contact;

  const _ContactRow({required this.customer, required this.contact});

  @override
  Widget build(BuildContext context) {
    final c = contact;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.role == Contact.noTitle ? c.name : '${c.name} · ${c.role}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text(
                [c.phone, c.email, if (!c.hasLogin) 'no login yet'].where((s) => s.isNotEmpty).join(' · '),
                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Edit ${c.name}',
          onPressed: () => editContact(context, customer, c),
          icon: const Icon(Icons.edit_outlined, size: 18),
        ),
      ],
    );
  }
}
