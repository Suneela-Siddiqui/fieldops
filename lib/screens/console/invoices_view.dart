import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/billing.dart';
import '../../models/service_request.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../pay_invoice_screen.dart';
import 'payment_dialogs.dart';

/// Invoices for resolved requests (PRACFIELD-35): line items, VAT, total and
/// where the payment is. Customers pay here; dispatch sees every customer's
/// invoices and confirms the money arrived (PRACFIELD-75).
class InvoicesView extends StatelessWidget {
  final ValueChanged<String> onOpen;

  const InvoicesView({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final dispatcher = app.role == UserRole.dispatcher;
    // Payments to check come first, then what is owed, then what is settled.
    const order = [PaymentStatus.checking, PaymentStatus.due, PaymentStatus.paid];
    final all = app.invoices;
    final invoices = [
      for (final status in order) ...all.where((i) => i.status == status),
    ];
    final owed = invoices.where((i) => !i.paid).fold<double>(0, (s, i) => s + i.total);
    final checking = invoices.where((i) => i.status == PaymentStatus.checking).length;
    final count = '${invoices.length} invoice${invoices.length == 1 ? '' : 's'}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (dispatcher) ...[
          _BankDetailsCard(app.paymentDetails),
          const SizedBox(height: 12),
        ],
        SurfaceCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(dispatcher ? 'Customers owe' : 'Balance due'),
                    const SizedBox(height: 4),
                    Text(formatMoney(owed), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(checking == 0 ? count : '$count · $checking being checked',
                    textAlign: TextAlign.right, style: const TextStyle(color: AppTheme.textSecondary)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (invoices.isEmpty)
          const SurfaceCard(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No invoices yet. They appear here once a request is resolved.',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ),
          ),
        for (final inv in invoices) ...[
          _InvoiceCard(invoice: inv, dispatcher: dispatcher, onOpen: onOpen),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// Where customers are told to send their money. Dispatch only.
class _BankDetailsCard extends StatelessWidget {
  final PaymentDetails? details;

  const _BankDetailsCard(this.details);

  @override
  Widget build(BuildContext context) {
    final d = details;
    return SurfaceCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Customers pay into'),
                const SizedBox(height: 4),
                Text(
                  d == null
                      ? 'Add your bank details so customers can pay.'
                      : [d.accountName, d.bankName, d.accountNumber].where((s) => s.isNotEmpty).join(' · '),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton(onPressed: () => editPaymentDetails(context), child: Text(d == null ? 'Add' : 'Edit')),
        ],
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final Invoice invoice;
  final bool dispatcher;
  final ValueChanged<String> onOpen;

  const _InvoiceCard({required this.invoice, required this.dispatcher, required this.onOpen});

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
                    Text('${dispatcher ? r.customer : r.site} · ${r.technician ?? 'Unassigned'}', style: muted),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              switch (invoice.status) {
                PaymentStatus.paid =>
                  const Pill(label: 'Paid', foreground: AppTheme.success, background: AppTheme.successTint),
                PaymentStatus.checking =>
                  const Pill(label: 'Being checked', foreground: AppTheme.accentHover, background: AppTheme.accentTint),
                PaymentStatus.due =>
                  const Pill(label: 'Due', foreground: AppTheme.warning, background: AppTheme.warningTint),
              },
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
                    child:
                        Text(formatMoney(l.amount), textAlign: TextAlign.right, style: const TextStyle(fontSize: 14)),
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
          if (_paymentNote() case (final text, final color, final tint)) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
              child: Text(text, style: TextStyle(fontSize: 13, height: 1.45, color: color)),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(onPressed: () => onOpen(r.id), child: Text('View request ${r.id}')),
              ...switch ((invoice.status, dispatcher)) {
                (PaymentStatus.paid, _) => [
                    OutlinedButton(onPressed: () => showReceipt(context, invoice), child: const Text('View receipt')),
                  ],
                (PaymentStatus.checking, true) => [
                    OutlinedButton(onPressed: () => rejectPayment(context, invoice), child: const Text('Not received')),
                    FilledButton(
                        onPressed: () => confirmPayment(context, invoice), child: const Text('Confirm payment')),
                  ],
                (PaymentStatus.due, true) => [
                    OutlinedButton(
                        onPressed: () => confirmPayment(context, invoice), child: const Text('Mark as paid')),
                  ],
                (PaymentStatus.checking, false) => const [],
                (PaymentStatus.due, false) => [
                    FilledButton(
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => PayInvoiceScreen(invoice: invoice))),
                      child: Text('Pay ${formatMoney(invoice.total)}'),
                    ),
                  ],
              },
            ],
          ),
        ],
      ),
    );
  }

  /// What the reader should know about the payment, if anything.
  (String, Color, Color)? _paymentNote() {
    final p = invoice.payment;
    if (invoice.status == PaymentStatus.checking) {
      final when = formatDeadline(p.reportedAt!, DateTime.now());
      return (
        dispatcher
            ? 'The customer reported this ($when) with the reference "${p.reference}". Check your bank account.'
            : 'Payment reported: $when. It shows as paid once we find it in our account.',
        AppTheme.accentHover,
        AppTheme.accentTint
      );
    }
    if (invoice.status == PaymentStatus.due && p.problem.isNotEmpty) {
      return (
        dispatcher ? 'Sent back to the customer: ${p.problem}' : "We couldn't confirm your payment: ${p.problem}",
        AppTheme.danger,
        AppTheme.dangerTint
      );
    }
    return null;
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
