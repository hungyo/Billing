import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/metal_rates.dart';
import '../providers/app_state.dart';
import '../utils/validators.dart';

/// Daily metal rates (INR per gram). These pre-fill the rate on bill lines.
class RatesScreen extends StatefulWidget {
  const RatesScreen({super.key});

  @override
  State<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends State<RatesScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final rates = context.read<AppState>().rates;
    _controllers = {
      for (final m in MetalTypes.rated)
        m: TextEditingController(
            text: rates.rateFor(m) > 0 ? rates.rateFor(m).toString() : ''),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final map = <String, double>{};
    _controllers.forEach((k, c) {
      final v = double.tryParse(c.text.trim());
      if (v != null && v > 0) map[k] = v;
    });
    await context.read<AppState>().saveRates(map);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Today's rates")),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Enter the rate per gram in \u20B9. Leave blank for '
                'metals you do not sell.'),
            const SizedBox(height: 16),
            for (final m in MetalTypes.rated) ...[
              TextFormField(
                controller: _controllers[m],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: m,
                    prefixText: '\u20B9 ',
                    suffixText: '/ g',
                    border: const OutlineInputBorder()),
                validator: Validators.optionalNumber,
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: const Text('Save rates')),
          ],
        ),
      ),
    );
  }
}
