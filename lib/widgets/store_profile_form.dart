import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/store_profile.dart';
import '../utils/gst_states.dart';
import '../utils/validators.dart';

class StoreProfileResult {
  final StoreProfile profile;
  final File? newLogo;
  final bool removeLogo;
  const StoreProfileResult(
    this.profile, {
    this.newLogo,
    this.removeLogo = false,
  });
}

/// Collects brand name, logo, GST/PAN, address, invoice and bank settings.
/// Used both for first-run setup and for editing from Settings.
class StoreProfileForm extends StatefulWidget {
  const StoreProfileForm({
    super.key,
    this.initial,
    this.currentLogo,
    required this.submitLabel,
    required this.onSubmit,
  });

  final StoreProfile? initial;
  final File? currentLogo;
  final String submitLabel;
  final Future<void> Function(StoreProfileResult result) onSubmit;

  @override
  State<StoreProfileForm> createState() => _StoreProfileFormState();
}

class _StoreProfileFormState extends State<StoreProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _brand;
  late final TextEditingController _owner;
  late final TextEditingController _gstin;
  late final TextEditingController _pan;
  late final TextEditingController _bis;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _pincode;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _prefix;
  late final TextEditingController _nextNo;
  late final TextEditingController _gstRate;
  late final TextEditingController _bankName;
  late final TextEditingController _bankAcc;
  late final TextEditingController _ifsc;
  late final TextEditingController _upi;
  late final TextEditingController _terms;

  String? _state;
  File? _pickedLogo;
  bool _removeLogo = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _brand = TextEditingController(text: p?.brandName);
    _owner = TextEditingController(text: p?.ownerName);
    _gstin = TextEditingController(text: p?.gstin);
    _pan = TextEditingController(text: p?.pan);
    _bis = TextEditingController(text: p?.bisLicense);
    _address = TextEditingController(text: p?.addressLine);
    _city = TextEditingController(text: p?.city);
    _pincode = TextEditingController(text: p?.pincode);
    _phone = TextEditingController(text: p?.phone);
    _email = TextEditingController(text: p?.email);
    _prefix = TextEditingController(text: p?.invoicePrefix ?? 'INV');
    _nextNo = TextEditingController(text: '${p?.nextInvoiceNumber ?? 1}');
    _gstRate = TextEditingController(text: '${p?.defaultGstRate ?? 3}');
    _bankName = TextEditingController(text: p?.bankName);
    _bankAcc = TextEditingController(text: p?.bankAccount);
    _ifsc = TextEditingController(text: p?.bankIfsc);
    _upi = TextEditingController(text: p?.upiId);
    _terms = TextEditingController(
      text:
          p?.terms ??
          const StoreProfile(
            brandName: '',
            gstin: '',
            addressLine: '',
            city: '',
            state: '',
            pincode: '',
            phone: '',
          ).terms,
    );
    final savedState = p?.state;
    _state = gstStateNames.contains(savedState) ? savedState : null;
  }

  @override
  void dispose() {
    for (final c in [
      _brand,
      _owner,
      _gstin,
      _pan,
      _bis,
      _address,
      _city,
      _pincode,
      _phone,
      _email,
      _prefix,
      _nextNo,
      _gstRate,
      _bankName,
      _bankAcc,
      _ifsc,
      _upi,
      _terms,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 90,
    );
    if (picked != null) {
      setState(() {
        _pickedLogo = File(picked.path);
        _removeLogo = false;
      });
    }
  }

  void _onGstinChanged(String value) {
    final g = value.trim().toUpperCase();
    if (g.length == 15 && Validators.isValidGstin(g)) {
      setState(() {
        _state = gstStates[g.substring(0, 2)];
        if (_pan.text.trim().isEmpty) _pan.text = g.substring(2, 12);
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix the highlighted fields')),
      );
      return;
    }
    final gstinText = _gstin.text.trim().toUpperCase();
    // The state must agree with the GSTIN's state code, otherwise CGST/SGST
    // vs IGST would be decided wrongly on every invoice.
    final gstinState = gstStates[gstinText.substring(0, 2)];
    if (_state != gstinState) {
      setState(() => _state = gstinState);
    }

    setState(() => _saving = true);
    try {
      final profile = StoreProfile(
        brandName: _brand.text.trim(),
        ownerName: _owner.text.trim(),
        gstin: gstinText,
        pan: _pan.text.trim().toUpperCase(),
        bisLicense: _bis.text.trim(),
        addressLine: _address.text.trim(),
        city: _city.text.trim(),
        state: gstinState ?? _state ?? '',
        pincode: _pincode.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        logoPath: widget.initial?.logoPath,
        invoicePrefix: _prefix.text.trim().toUpperCase(),
        nextInvoiceNumber: int.parse(_nextNo.text.trim()),
        defaultGstRate: double.parse(_gstRate.text.trim()),
        bankName: _bankName.text.trim(),
        bankAccount: _bankAcc.text.trim(),
        bankIfsc: _ifsc.text.trim().toUpperCase(),
        upiId: _upi.text.trim(),
        terms: _terms.text.trim(),
      );
      await widget.onSubmit(
        StoreProfileResult(
          profile,
          newLogo: _pickedLogo,
          removeLogo: _removeLogo,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _section(String title, [String? subtitle]) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (subtitle != null)
          Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Theme.of(context).hintColor),
          ),
      ],
    ),
  );

  Widget _gap() => const SizedBox(height: 12);

  @override
  Widget build(BuildContext context) {
    final logo = _removeLogo ? null : (_pickedLogo ?? widget.currentLogo);
    final upper = [
      TextInputFormatter.withFunction(
        (o, n) => n.copyWith(text: n.text.toUpperCase()),
      ),
    ];

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _section('Brand', 'Shown at the top of every invoice'),
          Center(
            child: Column(
              children: [
                GestureDetector(
                  onTap: _pickLogo,
                  child: CircleAvatar(
                    radius: 52,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    backgroundImage: logo != null ? FileImage(logo) : null,
                    child: logo == null
                        ? const Icon(Icons.add_a_photo_outlined, size: 32)
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      onPressed: _pickLogo,
                      icon: const Icon(Icons.upload),
                      label: Text(logo == null ? 'Upload logo' : 'Change logo'),
                    ),
                    if (logo != null)
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _pickedLogo = null;
                          _removeLogo = true;
                        }),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remove'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          TextFormField(
            controller: _brand,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Brand / shop name *',
              border: OutlineInputBorder(),
            ),
            validator: (v) => Validators.required(v, 'Brand name'),
          ),
          _gap(),
          TextFormField(
            controller: _owner,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Owner name',
              border: OutlineInputBorder(),
            ),
          ),

          _section('Tax & licences'),
          TextFormField(
            controller: _gstin,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [...upper, LengthLimitingTextInputFormatter(15)],
            decoration: const InputDecoration(
              labelText: 'GSTIN *',
              hintText: '22AAAAA0000A1Z5',
              border: OutlineInputBorder(),
            ),
            validator: (v) => Validators.gstin(v),
            onChanged: _onGstinChanged,
          ),
          _gap(),
          TextFormField(
            controller: _pan,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [...upper, LengthLimitingTextInputFormatter(10)],
            decoration: const InputDecoration(
              labelText: 'PAN',
              border: OutlineInputBorder(),
            ),
            validator: (v) => Validators.pan(v),
          ),
          _gap(),
          TextFormField(
            controller: _bis,
            decoration: const InputDecoration(
              labelText: 'BIS hallmark registration no.',
              border: OutlineInputBorder(),
            ),
          ),

          _section('Address & contact'),
          TextFormField(
            controller: _address,
            textCapitalization: TextCapitalization.words,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Shop address *',
              border: OutlineInputBorder(),
            ),
            validator: (v) => Validators.required(v, 'Address'),
          ),
          _gap(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _city,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'City *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => Validators.required(v, 'City'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _pincode,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'PIN code *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => Validators.pincode(v),
                ),
              ),
            ],
          ),
          _gap(),
          DropdownButtonFormField<String>(
            key: ValueKey(_state),
            initialValue: _state,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'State *',
              helperText: 'Auto-filled from GSTIN',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final s in gstStateNames)
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) => setState(() => _state = v),
            validator: (v) => v == null ? 'Select a state' : null,
          ),
          _gap(),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: const InputDecoration(
              labelText: 'Mobile number *',
              prefixText: '+91 ',
              border: OutlineInputBorder(),
            ),
            validator: (v) => Validators.phone(v),
          ),
          _gap(),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
            validator: Validators.email,
          ),

          _section('Invoice settings'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _prefix,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Invoice prefix *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => Validators.required(v, 'Prefix'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _nextNo,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Next invoice no. *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    return (n == null || n < 1) ? 'Must be 1 or more' : null;
                  },
                ),
              ),
            ],
          ),
          _gap(),
          TextFormField(
            controller: _gstRate,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Default GST rate (%) *',
              helperText: '3% on gold, silver & platinum jewellery',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final n = double.tryParse((v ?? '').trim());
              return (n == null || n < 0 || n > 28) ? 'Enter 0 – 28' : null;
            },
          ),

          _section('Bank & payment (optional)', 'Printed on invoices'),
          TextFormField(
            controller: _bankName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Bank name',
              border: OutlineInputBorder(),
            ),
          ),
          _gap(),
          TextFormField(
            controller: _bankAcc,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Account number',
              border: OutlineInputBorder(),
            ),
          ),
          _gap(),
          TextFormField(
            controller: _ifsc,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [...upper, LengthLimitingTextInputFormatter(11)],
            decoration: const InputDecoration(
              labelText: 'IFSC',
              border: OutlineInputBorder(),
            ),
            validator: Validators.ifsc,
          ),
          _gap(),
          TextFormField(
            controller: _upi,
            decoration: const InputDecoration(
              labelText: 'UPI ID',
              border: OutlineInputBorder(),
            ),
          ),

          _section('Terms & conditions'),
          TextFormField(
            controller: _terms,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),

          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(widget.submitLabel),
            ),
          ),
        ],
      ),
    );
  }
}
