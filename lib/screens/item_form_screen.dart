import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/invoice.dart';
import '../models/metal_rates.dart';
import '../providers/app_state.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Add / edit one jewellery line on an invoice. Pops with an [InvoiceItem].
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.item});
  final InvoiceItem? item;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _desc;
  late final TextEditingController _hsn;
  late final TextEditingController _huid;
  late final TextEditingController _pieces;
  late final TextEditingController _gross;
  late final TextEditingController _net;
  late final TextEditingController _rate;
  late final TextEditingController _making;
  late final TextEditingController _stone;
  late String _metal;
  late MakingType _makingType;

  String _n(double v) => v == 0 ? '' : Fmt.compact(v);

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    final rates = context.read<AppState>().rates;
    _metal = i?.metal ?? MetalTypes.gold22;
    _makingType = i?.makingType ?? MakingType.percent;
    _desc = TextEditingController(text: i?.description);
    _hsn = TextEditingController(text: i?.hsn ?? '7113');
    _huid = TextEditingController(text: i?.huid);
    _pieces = TextEditingController(text: '${i?.pieces ?? 1}');
    _gross = TextEditingController(
        text: i == null || i.grossWeight == 0 ? '' : i.grossWeight.toString());
    _net = TextEditingController(
        text: i == null || i.netWeight == 0 ? '' : i.netWeight.toString());
    _rate = TextEditingController(
        text: i != null
            ? _n(i.ratePerGram)
            : _n(rates.rateFor(_metal)));
    _making = TextEditingController(text: _n(i?.makingValue ?? 0));
    _stone = TextEditingController(text: _n(i?.stoneCharges ?? 0));
    for (final c in [_gross, _net, _rate, _making, _stone]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [
      _desc, _hsn, _huid, _pieces, _gross, _net, _rate, _making, _stone
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double _d(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  InvoiceItem _build() => InvoiceItem(
        description: _desc.text.trim(),
        hsn: _hsn.text.trim().isEmpty ? '7113' : _hsn.text.trim(),
        metal: _metal,
        huid: _huid.text.trim().toUpperCase(),
        pieces: int.tryParse(_pieces.text.trim()) ?? 1,
        grossWeight: _d(_gross),
        netWeight: _d(_net) > 0 ? _d(_net) : _d(_gross),
        ratePerGram: _d(_rate),
        makingType: _makingType,
        makingValue: _d(_making),
        stoneCharges: _d(_stone),
      );

  void _onMetalChanged(String? m) {
    if (m == null) return;
    setState(() {
      _metal = m;
      final r = context.read<AppState>().rates.rateFor(m);
      _rate.text = _n(r);
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final item = _build();
    if (item.amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item amount must be greater than 0')));
      return;
    }
    Navigator.of(context).pop(item);
  }

  Widget _num(String label, TextEditingController c,
      {String? prefix,
      String? suffix,
      String? Function(String?)? validator,
      bool decimal = true}) {
    return TextFormField(
      controller: c,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
            decimal ? RegExp(r'^\d*\.?\d{0,3}') : RegExp(r'\d*')),
      ],
      decoration: InputDecoration(
          labelText: label,
          prefixText: prefix,
          suffixText: suffix,
          border: const OutlineInputBorder()),
      validator: validator ?? Validators.optionalNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = _build();
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.item == null ? 'Add item' : 'Edit item')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _desc,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Item description *',
                  hintText: 'e.g. Gold necklace',
                  border: OutlineInputBorder()),
              validator: (v) => Validators.required(v, 'Description'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _metal,
              decoration: const InputDecoration(
                  labelText: 'Metal & purity', border: OutlineInputBorder()),
              items: [
                for (final m in MetalTypes.all)
                  DropdownMenuItem(value: m, child: Text(m)),
              ],
              onChanged: _onMetalChanged,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: _num('Gross wt', _gross,
                        suffix: 'g',
                        validator: (v) => _metal == MetalTypes.other
                            ? Validators.optionalNumber(v)
                            : Validators.positiveNumber(v))),
                const SizedBox(width: 12),
                Expanded(
                  child: _num('Net wt', _net, suffix: 'g', validator: (v) {
                    final e = Validators.optionalNumber(v);
                    if (e != null) return e;
                    final n = double.tryParse((v ?? '').trim());
                    if (n != null && n > _d(_gross)) return '> gross wt';
                    return null;
                  }),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text(
                  'Net weight is the metal weight excluding stones. '
                  'Leave blank if same as gross.',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _num('Rate per gram', _rate,
                      prefix: '\u20B9 ',
                      validator: (v) => _metal == MetalTypes.other
                          ? Validators.optionalNumber(v)
                          : Validators.positiveNumber(v)),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: _num('Pieces', _pieces,
                        decimal: false,
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          return (n == null || n < 1) ? 'Min 1' : null;
                        })),
              ],
            ),
            const SizedBox(height: 16),
            Text('Making charges',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<MakingType>(
              segments: [
                for (final t in MakingType.values)
                  ButtonSegment(
                      value: t,
                      label: Text(
                          t == MakingType.percent
                              ? '%'
                              : t == MakingType.perGram
                                  ? '\u20B9 / g'
                                  : '\u20B9 flat',
                          maxLines: 1)),
              ],
              selected: {_makingType},
              onSelectionChanged: (s) => setState(() => _makingType = s.first),
            ),
            const SizedBox(height: 8),
            _num(_makingType.label, _making,
                prefix: _makingType == MakingType.percent ? null : '\u20B9 ',
                suffix: _makingType == MakingType.percent ? '%' : null),
            const SizedBox(height: 12),
            _num('Stone / other charges', _stone, prefix: '\u20B9 '),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _hsn,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'HSN code', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _huid,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                        labelText: 'HUID', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _row('Metal value', Fmt.money(preview.metalValue)),
                    _row('Making charges', Fmt.money(preview.makingCharges)),
                    if (preview.stoneCharges > 0)
                      _row('Stone / other', Fmt.money(preview.stoneCharges)),
                    const Divider(),
                    _row('Item amount', Fmt.money(preview.amount), bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: _save,
                child: Text(widget.item == null ? 'Add to bill' : 'Update')),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) {
    final s = bold ? const TextStyle(fontWeight: FontWeight.bold) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(k, style: s), Text(v, style: s)],
      ),
    );
  }
}
