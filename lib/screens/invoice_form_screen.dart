import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../models/invoice.dart';
import '../providers/app_state.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import 'customers_screen.dart';
import 'invoice_detail_screen.dart';
import 'item_form_screen.dart';

class InvoiceFormScreen extends StatefulWidget {
  const InvoiceFormScreen({super.key});

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  Customer? _customer;
  final List<InvoiceItem> _items = [];
  bool? _interStateOverride; // null = decide from customer state
  PaymentMode _payMode = PaymentMode.cash;
  bool _saving = false;

  late final TextEditingController _discount;
  late final TextEditingController _gstRate;
  late final TextEditingController _exDesc;
  late final TextEditingController _exWeight;
  late final TextEditingController _exRate;
  late final TextEditingController _paid;
  late final TextEditingController _payRef;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppState>().profile!;
    _discount = TextEditingController();
    _gstRate = TextEditingController(text: Fmt.compact(p.defaultGstRate));
    _exDesc = TextEditingController();
    _exWeight = TextEditingController();
    _exRate = TextEditingController();
    _paid = TextEditingController();
    _payRef = TextEditingController();
    _notes = TextEditingController();
    for (final c in [_discount, _gstRate, _exWeight, _exRate, _paid]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [
      _discount, _gstRate, _exDesc, _exWeight, _exRate, _paid, _payRef, _notes
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double _d(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  bool get _interState {
    if (_interStateOverride != null) return _interStateOverride!;
    final storeState = context.read<AppState>().profile!.state;
    final cs = _customer?.state ?? '';
    return cs.isNotEmpty && cs != storeState;
  }

  double get _exchangeValue => round2(_d(_exWeight) * _d(_exRate));

  InvoiceTotals get _totals => Invoice.calculate(
        items: _items,
        discount: _d(_discount),
        gstRate: _d(_gstRate),
        interState: _interState,
        exchange: _exchangeValue,
        paid: _d(_paid),
      );

  Future<void> _pickCustomer() async {
    final c = await Navigator.of(context).push<Customer>(MaterialPageRoute(
        builder: (_) => const CustomersScreen(pickMode: true)));
    if (c != null) setState(() => _customer = c);
  }

  void _walkIn() {
    final app = context.read<AppState>();
    setState(() => _customer = app.newCustomer(
        name: 'Walk-in customer', state: app.profile!.state));
  }

  Future<void> _addItem([int? index]) async {
    final item = await Navigator.of(context).push<InvoiceItem>(
        MaterialPageRoute(
            builder: (_) =>
                ItemFormScreen(item: index == null ? null : _items[index])));
    if (item == null) return;
    setState(() {
      if (index == null) {
        _items.add(item);
      } else {
        _items[index] = item;
      }
    });
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _save() async {
    if (_customer == null) return _snack('Select a customer first');
    if (_items.isEmpty) return _snack('Add at least one item');
    if (!_formKey.currentState!.validate()) return;
    final t = _totals;
    if (t.netPayable < 0) {
      return _snack('Exchange value cannot exceed the invoice total');
    }
    if (t.paid > t.netPayable + 0.005) {
      return _snack('Amount received is more than the amount payable');
    }
    setState(() => _saving = true);
    try {
      final app = context.read<AppState>();
      final invoice = await app.createInvoice(
        customer: _customer!,
        items: List.of(_items),
        discount: t.discount,
        gstRate: _d(_gstRate),
        interState: _interState,
        exchangeDescription: _exDesc.text.trim(),
        exchangeWeight: _d(_exWeight),
        exchangeRate: _d(_exRate),
        payments: _d(_paid) > 0
            ? [
                Payment(
                    mode: _payMode,
                    amount: _d(_paid),
                    date: DateTime.now(),
                    reference: _payRef.text.trim())
              ]
            : const [],
        notes: _notes.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: invoice.id)));
    } catch (e) {
      if (mounted) _snack('Could not save invoice: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _moneyField(String label, TextEditingController c,
      {String? Function(String?)? validator}) {
    return TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}'))
      ],
      decoration: InputDecoration(
          labelText: label,
          prefixText: '\u20B9 ',
          border: const OutlineInputBorder()),
      validator: validator ?? Validators.optionalNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final t = _totals;
    final inter = _interState;
    final gst = _d(_gstRate);

    return Scaffold(
      appBar: AppBar(title: Text('New bill  \u2022  ${app.peekNextInvoiceNumber()}')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Customer
            Text('Customer', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_customer == null)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickCustomer,
                      icon: const Icon(Icons.person_search),
                      label: const Text('Select / add'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _walkIn,
                      icon: const Icon(Icons.directions_walk),
                      label: const Text('Walk-in'),
                    ),
                  ),
                ],
              )
            else
              Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(_customer!.name),
                  subtitle: Text([_customer!.phone, _customer!.state]
                      .where((s) => s.isNotEmpty)
                      .join('  \u2022  ')),
                  trailing: TextButton(
                      onPressed: _pickCustomer, child: const Text('Change')),
                ),
              ),

            // Items
            const SizedBox(height: 20),
            Row(
              children: [
                Text('Items', style: theme.textTheme.titleMedium),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: () => _addItem(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('No items added')),
              )
            else
              for (var i = 0; i < _items.length; i++)
                Card(
                  child: ListTile(
                    title: Text(_items[i].description),
                    subtitle: Text(
                      '${_items[i].metal}  \u2022  '
                      '${Fmt.weight(_items[i].netWeight)} g @ '
                      '${Fmt.money(_items[i].ratePerGram)}\n'
                      'Making ${Fmt.money(_items[i].makingCharges)}'
                      '${_items[i].stoneCharges > 0 ? '  \u2022  Stone ${Fmt.money(_items[i].stoneCharges)}' : ''}',
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(Fmt.money(_items[i].amount),
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _items.removeAt(i)),
                        ),
                      ],
                    ),
                    onTap: () => _addItem(i),
                  ),
                ),

            // Discount + GST
            const SizedBox(height: 20),
            Text('Tax & discount', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _moneyField('Discount', _discount)),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _gstRate,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'GST rate',
                        suffixText: '%',
                        border: OutlineInputBorder()),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      return (n == null || n < 0 || n > 28) ? '0 – 28' : null;
                    },
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Inter-state sale (IGST)'),
              subtitle: Text(inter
                  ? 'IGST will be charged'
                  : 'CGST + SGST will be charged'),
              value: inter,
              onChanged: (v) => setState(() => _interStateOverride = v),
            ),

            // Exchange
            const SizedBox(height: 12),
            Text('Old metal exchange (optional)',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              controller: _exDesc,
              decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'e.g. Old gold chain 22K',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _exWeight,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,3}'))
                    ],
                    decoration: const InputDecoration(
                        labelText: 'Fine weight',
                        suffixText: 'g',
                        border: OutlineInputBorder()),
                    validator: Validators.optionalNumber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: _moneyField('Rate / g', _exRate)),
              ],
            ),
            if (_exchangeValue > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text('Exchange credit: ${Fmt.money(_exchangeValue)}',
                    style: theme.textTheme.bodySmall),
              ),

            // Payment
            const SizedBox(height: 20),
            Text('Payment received', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            _moneyField('Amount received now', _paid),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<PaymentMode>(
                    initialValue: _payMode,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Mode', border: OutlineInputBorder()),
                    items: [
                      for (final m in PaymentMode.values)
                        DropdownMenuItem(value: m, child: Text(m.label)),
                    ],
                    onChanged: (v) => setState(() => _payMode = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _payRef,
                    decoration: const InputDecoration(
                        labelText: 'Reference',
                        border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(
                  labelText: 'Notes (printed on invoice)',
                  border: OutlineInputBorder()),
            ),

            // Summary
            const SizedBox(height: 20),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _sum('Sub total', Fmt.money(t.subtotal)),
                    if (t.discount > 0)
                      _sum('Discount', '- ${Fmt.money(t.discount)}'),
                    _sum('Taxable value', Fmt.money(t.taxable)),
                    if (inter)
                      _sum('IGST @ ${Fmt.compact(gst)}%', Fmt.money(t.igst))
                    else ...[
                      _sum('CGST @ ${Fmt.compact(gst / 2)}%',
                          Fmt.money(t.cgst)),
                      _sum('SGST @ ${Fmt.compact(gst / 2)}%',
                          Fmt.money(t.sgst)),
                    ],
                    if (t.roundOff != 0)
                      _sum('Round off', Fmt.money(t.roundOff)),
                    const Divider(),
                    _sum('Invoice total', Fmt.money(t.total), bold: true),
                    if (t.exchange > 0) ...[
                      _sum('Old metal exchange', '- ${Fmt.money(t.exchange)}'),
                      _sum('Net payable', Fmt.money(t.netPayable), bold: true),
                    ],
                    _sum('Received', Fmt.money(t.paid)),
                    _sum('Balance', Fmt.money(t.balance), bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check),
                label: const Text('Generate invoice'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sum(String k, String v, {bool bold = false}) {
    final s = bold
        ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(k, style: s), Text(v, style: s)],
      ),
    );
  }
}
