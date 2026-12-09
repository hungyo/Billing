import 'package:flutter/material.dart';

import '../models/invoice.dart';
import '../screens/invoice_detail_screen.dart';
import '../utils/formatters.dart';

class InvoiceTile extends StatelessWidget {
  const InvoiceTile({super.key, required this.invoice});
  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final t = invoice.totals;
    final scheme = Theme.of(context).colorScheme;
    final Widget status;
    if (invoice.cancelled) {
      status = Text('Cancelled', style: TextStyle(color: scheme.error));
    } else if (t.balance > 0.005) {
      status = Text('Due ${Fmt.money(t.balance)}',
          style: TextStyle(color: scheme.error));
    } else {
      status = const Text('Paid', style: TextStyle(color: Colors.green));
    }
    return ListTile(
      title: Text(invoice.customer.name,
          style: TextStyle(
              decoration: invoice.cancelled ? TextDecoration.lineThrough : null)),
      subtitle: Text('${invoice.number}  \u2022  ${Fmt.date(invoice.date)}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(Fmt.money(t.netPayable),
              style: const TextStyle(fontWeight: FontWeight.bold)),
          status,
        ],
      ),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: invoice.id))),
    );
  }
}
