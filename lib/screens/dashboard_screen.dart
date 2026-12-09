import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/metal_rates.dart';
import '../providers/app_state.dart';
import '../utils/formatters.dart';
import '../widgets/invoice_tile.dart';
import 'rates_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onViewAllInvoices});
  final VoidCallback onViewAllInvoices;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final profile = app.profile!;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final recent = app.invoices.take(5).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: theme.colorScheme.primaryContainer,
                backgroundImage:
                    app.logoFile != null ? FileImage(app.logoFile!) : null,
                child: app.logoFile == null
                    ? Icon(Icons.diamond_outlined,
                        color: theme.colorScheme.onPrimaryContainer)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.brandName,
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis),
                    Text('GSTIN ${profile.gstin}',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _StatCard(
                      label: "Today's sales",
                      value: Fmt.money(app.salesOn(now)),
                      sub: '${app.invoiceCountOn(now)} invoices')),
              const SizedBox(width: 12),
              Expanded(
                  child: _StatCard(
                      label: 'This month',
                      value: Fmt.money(app.salesInMonth(now)))),
            ],
          ),
          const SizedBox(height: 12),
          _StatCard(
            label: 'Outstanding balance',
            value: Fmt.money(app.totalOutstanding),
            valueColor:
                app.totalOutstanding > 0 ? theme.colorScheme.error : null,
          ),
          const SizedBox(height: 16),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RatesScreen())),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text("Today's rates (per gram)",
                            style: theme.textTheme.titleSmall),
                        const Spacer(),
                        const Icon(Icons.edit_outlined, size: 18),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (app.rates.perGram.isEmpty)
                      const Text('Not set yet. Tap to enter today\'s rates.')
                    else ...[
                      for (final m in MetalTypes.rated)
                        if (app.rates.rateFor(m) > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(m),
                                Text(Fmt.money(app.rates.rateFor(m)),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                      if (app.rates.updatedAt != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                              'Updated ${Fmt.dateTime(app.rates.updatedAt!)}',
                              style: theme.textTheme.bodySmall),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Recent invoices', style: theme.textTheme.titleMedium),
              const Spacer(),
              TextButton(
                  onPressed: onViewAllInvoices, child: const Text('View all')),
            ],
          ),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No invoices yet. Tap "New bill".')),
            )
          else
            Card(
              child: Column(
                children: [for (final i in recent) InvoiceTile(invoice: i)],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(
      {required this.label, required this.value, this.sub, this.valueColor});
  final String label;
  final String value;
  final String? sub;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold, color: valueColor)),
              ),
              if (sub != null) Text(sub!, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
