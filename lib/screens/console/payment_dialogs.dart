import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../models/billing.dart';
import '../../models/service_request.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Dispatch checked the bank and found the money (PRACFIELD-75).
Future<void> confirmPayment(BuildContext context, Invoice invoice) async {
  final app = AppScope.read(context);
  final reference = invoice.payment.reference;
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Mark ${invoice.number} as paid?'),
      content: SizedBox(
        width: 400,
        child: Text(
          'Check that ${formatMoney(invoice.total)} from ${invoice.request.customer} is in your bank account'
          '${reference.isEmpty ? '' : ', with the reference "$reference"'}. This can\'t be undone.',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Money received')),
      ],
    ),
  );
  if (sure != true) return;
  if (await app.confirmPayment(invoice.request.id) && context.mounted) {
    showMessage(context, '${invoice.number} is paid.');
  }
}

/// Dispatch can't find the money: the customer sees the reason and can retry.
Future<void> rejectPayment(BuildContext context, Invoice invoice) async {
  final app = AppScope.read(context);
  final form = GlobalKey<FormState>();
  var reason = '';
  final send = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Payment not received'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: form,
          child: LabeledField(
            label: 'Tell the customer what is wrong',
            hint: 'We could not find a transfer with this reference.',
            onChanged: (v) => reason = v,
            validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a reason.' : null,
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(context, true);
          },
          child: const Text('Send back'),
        ),
      ],
    ),
  );
  if (send != true) return;
  if (await app.rejectPayment(invoice.request.id, reason.trim()) && context.mounted) {
    showMessage(context, '${invoice.number} is due again.');
  }
}

/// Where customers send their money.
Future<void> editPaymentDetails(BuildContext context) async {
  final app = AppScope.read(context);
  final old = app.paymentDetails;
  final form = GlobalKey<FormState>();
  var name = old?.accountName ?? '';
  var bank = old?.bankName ?? '';
  var number = old?.accountNumber ?? '';
  var instructions = old?.instructions ?? '';
  String? required(String? v) => (v ?? '').trim().isEmpty ? 'Enter this so customers can pay.' : null;

  final save = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Bank details'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LabeledField(
                    label: 'Account name', initialValue: name, onChanged: (v) => name = v, validator: required),
                const SizedBox(height: 14),
                LabeledField(label: 'Bank', initialValue: bank, onChanged: (v) => bank = v),
                const SizedBox(height: 14),
                LabeledField(
                    label: 'Account number or IBAN',
                    initialValue: number,
                    onChanged: (v) => number = v,
                    validator: required),
                const SizedBox(height: 14),
                LabeledField(
                    label: 'Note to customers (optional)',
                    initialValue: instructions,
                    onChanged: (v) => instructions = v),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(context, true);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (save != true) return;
  final saved = await app.setPaymentDetails(PaymentDetails(
    accountName: name.trim(),
    bankName: bank.trim(),
    accountNumber: number.trim(),
    instructions: instructions.trim(),
  ));
  if (saved && context.mounted) showMessage(context, 'Bank details saved.');
}

/// Proof of payment for a paid invoice.
Future<void> showReceipt(BuildContext context, Invoice invoice) {
  final payment = invoice.payment;
  Widget row(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(value,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: bold ? 16 : 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
            ),
          ],
        ),
      );
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Receipt'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              row('Invoice', invoice.number),
              row('Customer', invoice.request.customer),
              row('For', invoice.request.title),
              row('Paid', formatDeadline(payment.paidAt!, DateTime.now())),
              if (payment.reference.isNotEmpty) row('Reference', payment.reference),
              const Divider(height: 20),
              for (final line in invoice.lines) row(line.label, formatMoney(line.amount)),
              row('VAT 20%', formatMoney(invoice.vat)),
              row('Total paid', formatMoney(invoice.total), bold: true),
            ],
          ),
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    ),
  );
}
