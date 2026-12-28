import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/app_state.dart';
import '../models/billing.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Paying an invoice by bank transfer (PRACFIELD-75): where to send the
/// money, then the reference that was used, then what happens next. The
/// invoice is only paid once dispatch finds the transfer.
class PayInvoiceScreen extends StatefulWidget {
  final Invoice invoice;

  const PayInvoiceScreen({super.key, required this.invoice});

  @override
  State<PayInvoiceScreen> createState() => _PayInvoiceScreenState();
}

enum _Step { transfer, report, done }

class _PayInvoiceScreenState extends State<PayInvoiceScreen> {
  _Step _step = _Step.transfer;
  final _form = GlobalKey<FormState>();
  late String _reference = widget.invoice.number;

  Future<void> _report() async {
    if (!_form.currentState!.validate()) return;
    final sent = await AppScope.read(context).reportPayment(widget.invoice.request.id, _reference.trim());
    if (sent && mounted) setState(() => _step = _Step.done);
  }

  @override
  Widget build(BuildContext context) {
    // From the second step, back returns to the bank details.
    return PopScope(
      canPop: _step != _Step.report,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = _Step.transfer);
      },
      child: Scaffold(
        backgroundColor: AppTheme.surfacePage,
        appBar: AppBar(
          automaticallyImplyLeading: _step != _Step.done,
          title: Text('Pay ${widget.invoice.number}'),
          actions: [
            if (_step != _Step.done)
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Center(
                  child: Text('Step ${_step.index + 1} of 2',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: switch (_step) {
                    _Step.transfer => _transfer(),
                    _Step.report => _reportForm(),
                    _Step.done => _done(),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _heading = TextStyle(fontSize: 20, fontWeight: FontWeight.w700);
  static const _help = TextStyle(fontSize: 14, height: 1.5, color: AppTheme.textSecondary);

  List<Widget> _transfer() {
    final invoice = widget.invoice;
    final details = AppScope.of(context).paymentDetails;
    if (details == null) {
      return const [
        Text("You can't pay this yet", style: _heading),
        SizedBox(height: 8),
        Text('The bank details have not been added yet. Please contact us, then try again.', style: _help),
      ];
    }
    return [
      const Text('Send a bank transfer', style: _heading),
      const SizedBox(height: 6),
      const Text('Use your banking app to send the exact amount with this reference, so we can match it to you.',
          style: _help),
      const SizedBox(height: 18),
      SurfaceCard(
        child: Column(
          children: [
            _CopyRow('Amount', formatMoney(invoice.total), copy: invoice.total.toStringAsFixed(2), strong: true),
            _CopyRow('Reference', invoice.number),
            _CopyRow('Account name', details.accountName),
            if (details.bankName.isNotEmpty) _CopyRow('Bank', details.bankName),
            _CopyRow('Account number', details.accountNumber),
          ],
        ),
      ),
      if (details.instructions.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(details.instructions, style: _help),
      ],
      const SizedBox(height: 20),
      ElevatedButton(
        onPressed: () => setState(() => _step = _Step.report),
        child: const Text("I've sent the transfer"),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text("I'll pay later")),
    ];
  }

  List<Widget> _reportForm() => [
        const Text('Tell us about your transfer', style: _heading),
        const SizedBox(height: 6),
        Text('We look for ${formatMoney(widget.invoice.total)} with this reference.', style: _help),
        const SizedBox(height: 18),
        Form(
          key: _form,
          child: LabeledField(
            label: 'Reference you used',
            initialValue: _reference,
            onChanged: (v) => _reference = v,
            validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the reference from your transfer.' : null,
          ),
        ),
        const SizedBox(height: 20),
        AsyncButton('Submit payment', onPressed: _report),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _step = _Step.transfer),
          child: const Text('Back to bank details'),
        ),
      ];

  List<Widget> _done() => [
        const SizedBox(height: 32),
        const Icon(Icons.schedule, size: 56, color: AppTheme.accent),
        const SizedBox(height: 18),
        const Text("We're checking your payment", style: _heading, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          '${widget.invoice.number} will show as paid, with a receipt, once we find '
          '${formatMoney(widget.invoice.total)} in our account.',
          style: _help,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        ElevatedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back to invoices')),
      ];
}

/// A value to type into a banking app, with a button that copies it.
class _CopyRow extends StatelessWidget {
  final String label;
  final String value;

  /// What to copy when it differs from what is shown.
  final String? copy;
  final bool strong;

  const _CopyRow(this.label, this.value, {this.copy, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                const SizedBox(height: 2),
                SelectableText(value, style: TextStyle(fontSize: strong ? 20 : 15, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy ${label.toLowerCase()}',
            icon: const Icon(Icons.copy_outlined, size: 18),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: copy ?? value));
              if (context.mounted) showMessage(context, '$label copied');
            },
          ),
        ],
      ),
    );
  }
}
