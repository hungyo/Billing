import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../models/invoice.dart';
import '../providers/app_state.dart';
import '../services/pdf_service.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/share_invoice_sheet.dart';

class InvoiceDetailScreen extends StatelessWidget {
  const InvoiceDetailScreen({super.key, required this.invoiceId});
  final String invoiceId;

  String _fileName(Invoice inv) =>
      '${inv.number.replaceAll('/', '-')}.pdf';

  Future<void> _share(BuildContext context, Invoice inv) =>
      showShareInvoiceSheet(context, inv);

  Future<void> _print(BuildContext context, Invoice inv) async {
    final app = context.read<AppState>();
    await Printing.layoutPdf(
      name: _fileName(inv),
      onLayout: (_) => PdfService.buildInvoice(
          invoice: inv, store: app.profile!, logo: app.logoFile),
    );
  }

  Future<void> _addPayment(BuildContext context, Invoice inv) async {
    final payment = await showModalBottomSheet<Payment>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PaymentSheet(balance: inv.totals.balance),
    );
    if (payment != null && context.mounted) {
      await context.read<AppState>().addPayment(inv, payment);
    }
  }

  Future<void> _cancel(BuildContext context, Invoice inv) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel invoice?'),
        content: Text(
            '${inv.number} will be marked cancelled and excluded from sales '
            'totals. The invoice number is kept on record.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Cancel invoice')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AppState>().cancelInvoice(inv);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final inv = app.invoiceById(invoiceId);
    if (inv == null) {
      return const Scaffold(body: Center(child: Text('Invoice not found')));
    }
    final t = inv.totals;
    final theme = Theme.of(context);

    Widget row(String k, String v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(k),
              Text(v,
                  style: TextStyle(
                      fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(inv.number),
        actions: [
          IconButton(
              tooltip: 'Print',
              onPressed: () => _print(context, inv),
              icon: const Icon(Icons.print_outlined)),
          IconButton(
              tooltip: 'Share',
              onPressed: () => _share(context, inv),
              icon: const Icon(Icons.share_outlined)),
          if (!inv.cancelled)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'cancel') _cancel(context, inv);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'cancel', child: Text('Cancel invoice')),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (inv.cancelled)
            Card(
              color: theme.colorScheme.errorContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('This invoice has been cancelled.'),
              ),
            ),
          Text(inv.customer.name, style: theme.textTheme.titleLarge),
          Text(Fmt.dateTime(inv.date), style: theme.textTheme.bodySmall),
          if (inv.customer.phone.isNotEmpty) Text(inv.customer.phone),
          if (inv.customer.gstin.isNotEmpty)
            Text('GSTIN ${inv.customer.gstin}'),
          const SizedBox(height: 16),
          Text('Items', style: theme.textTheme.titleMedium),
          for (final i in inv.items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(i.description),
              subtitle: Text(
                  '${i.metal}  \u2022  ${Fmt.weight(i.netWeight)} g @ ${Fmt.money(i.ratePerGram)}'
                  '${i.huid.isNotEmpty ? '\nHUID ${i.huid}' : ''}'),
              trailing: Text(Fmt.money(i.amount),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          const Divider(),
          row('Sub total', Fmt.money(t.subtotal)),
          if (t.discount > 0) row('Discount', '- ${Fmt.money(t.discount)}'),
          row('Taxable value', Fmt.money(t.taxable)),
          if (inv.interState)
            row('IGST @ ${Fmt.compact(inv.gstRate)}%', Fmt.money(t.igst))
          else ...[
            row('CGST @ ${Fmt.compact(inv.gstRate / 2)}%', Fmt.money(t.cgst)),
            row('SGST @ ${Fmt.compact(inv.gstRate / 2)}%', Fmt.money(t.sgst)),
          ],
          if (t.roundOff != 0) row('Round off', Fmt.money(t.roundOff)),
          row('Invoice total', Fmt.money(t.total), bold: true),
          if (t.exchange > 0) ...[
            row('Old metal exchange', '- ${Fmt.money(t.exchange)}'),
            row('Net payable', Fmt.money(t.netPayable), bold: true),
          ],
          const Divider(),
          row('Paid', Fmt.money(t.paid)),
          row('Balance due', Fmt.money(t.balance), bold: true),
          const SizedBox(height: 8),
          Text(amountInWords(t.netPayable), style: theme.textTheme.bodySmall),
          if (inv.payments.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Payments', style: theme.textTheme.titleMedium),
            for (final p in inv.payments)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('${p.mode.label}  \u2022  ${Fmt.date(p.date)}'),
                subtitle: p.reference.isEmpty ? null : Text(p.reference),
                trailing: Text(Fmt.money(p.amount)),
              ),
          ],
          if (inv.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Notes: ${inv.notes}'),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _share(context, inv),
                  icon: const Icon(Icons.share),
                  label: const Text('Share'),
                ),
              ),
              if (!inv.cancelled && t.balance > 0.005) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _addPayment(context, inv),
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Add payment'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.balance});
  final double balance;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  final _ref = TextEditingController();
  PaymentMode _mode = PaymentMode.cash;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: widget.balance.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _amount.dispose();
    _ref.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add payment', style: Theme.of(context).textTheme.titleLarge),
            Text('Balance due: ${Fmt.money(widget.balance)}'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))
              ],
              decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '\u20B9 ',
                  border: OutlineInputBorder()),
              validator: (v) {
                final e = Validators.positiveNumber(v);
                if (e != null) return e;
                if (double.parse(v!.trim()) > widget.balance + 0.005) {
                  return 'More than balance due';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PaymentMode>(
              initialValue: _mode,
              decoration: const InputDecoration(
                  labelText: 'Mode', border: OutlineInputBorder()),
              items: [
                for (final m in PaymentMode.values)
                  DropdownMenuItem(value: m, child: Text(m.label)),
              ],
              onChanged: (v) => setState(() => _mode = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ref,
              decoration: const InputDecoration(
                  labelText: 'Reference (optional)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  Navigator.pop(
                    context,
                    Payment(
                      mode: _mode,
                      amount: double.parse(_amount.text.trim()),
                      date: DateTime.now(),
                      reference: _ref.text.trim(),
                    ),
                  );
                },
                child: const Text('Save payment'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
