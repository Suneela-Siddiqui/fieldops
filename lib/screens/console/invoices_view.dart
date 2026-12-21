import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/billing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Customer invoices for resolved requests (PRACFIELD-35): line items,
/// VAT, total, and whether each one is paid.
class InvoicesView extends StatelessWidget {
  final ValueChanged<String> onOpen;

  const InvoicesView({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final invoices = AppScope.of(context).invoices;
    if (invoices.isEmpty) {
      return const SurfaceCard(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No invoices yet. They appear here once a request is resolved.',
              style: TextStyle(color: AppTheme.textSecondary)),
        ),
      );
    }
    final due = invoices.where((i) => !i.paid).fold<double>(0, (s, i) => s + i.total);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SurfaceCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('Balance due'),
                    const SizedBox(height: 4),
                    Text(formatMoney(due), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Text('${invoices.length} invoice${invoices.length == 1 ? '' : 's'}',
                  style: const TextStyle(color: AppTheme.textSecondary)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final inv in invoices) ...[
          _InvoiceCard(invoice: inv, onOpen: onOpen),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final Invoice invoice;
  final ValueChanged<String> onOpen;

  const _InvoiceCard({required this.invoice, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final r = invoice.request;
    const muted = TextStyle(fontSize: 13, color: AppTheme.textSecondary);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(invoice.number, style: AppTheme.mono.copyWith(fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(r.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${r.site} · ${r.technician ?? 'Unassigned'}', style: muted),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              invoice.paid
                  ? const Pill(label: 'Paid', foreground: AppTheme.success, background: AppTheme.successTint)
                  : const Pill(label: 'Due', foreground: AppTheme.warning, background: AppTheme.warningTint),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 10),
          for (final l in invoice.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(l.label, style: const TextStyle(fontSize: 14))),
                  Text('${formatQuantity(l.quantity)} × ${formatMoney(l.unitPrice)}', style: muted),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 84,
                    child: Text(formatMoney(l.amount),
                        textAlign: TextAlign.right, style: const TextStyle(fontSize: 14)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          const Divider(height: 1),
          const SizedBox(height: 8),
          _TotalRow('Subtotal', invoice.subtotal),
          _TotalRow('VAT 20%', invoice.vat),
          _TotalRow('Total', invoice.total, bold: true),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(onPressed: () => onOpen(r.id), child: Text('View request ${r.id}')),
              if (!invoice.paid)
                FilledButton(
                  onPressed: () => AppScope.read(context).payInvoice(r.id),
                  child: Text('Pay ${formatMoney(invoice.total)}'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool bold;

  const _TotalRow(this.label, this.amount, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: bold ? 15 : 13, fontWeight: bold ? FontWeight.w800 : FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          const Spacer(),
          Text(label, style: style),
          const SizedBox(width: 16),
          SizedBox(width: 84, child: Text(formatMoney(amount), textAlign: TextAlign.right, style: style)),
        ],
      ),
    );
  }
}
