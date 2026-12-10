import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../providers/app_state.dart';
import 'customer_form_screen.dart';

/// Customer list. When [pickMode] is true, tapping a customer returns it.
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key, this.pickMode = false});
  final bool pickMode;

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _query = '';

  Future<void> _add() async {
    final c = await Navigator.of(context).push<Customer>(
      MaterialPageRoute(builder: (_) => const CustomerFormScreen()),
    );
    if (c != null && widget.pickMode && mounted) {
      Navigator.of(context).pop(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final q = _query.trim().toLowerCase();
    final list = app.customers
        .where(
          (c) =>
              q.isEmpty ||
              c.name.toLowerCase().contains(q) ||
              c.phone.contains(q),
        )
        .toList();

    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search customers',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('No customers yet'))
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final c = list[i];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          c.name.isEmpty ? '?' : c.name[0].toUpperCase(),
                        ),
                      ),
                      title: Text(c.name),
                      subtitle: Text(
                        [
                          c.phone,
                          c.state,
                        ].where((s) => s.isNotEmpty).join('  \u2022  '),
                      ),
                      onTap: () async {
                        if (widget.pickMode) {
                          Navigator.of(context).pop(c);
                        } else {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CustomerFormScreen(customer: c),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );

    final fab = FloatingActionButton.extended(
      heroTag: 'customers-add-fab',
      onPressed: _add,
      icon: const Icon(Icons.person_add),
      label: const Text('Add customer'),
    );

    if (widget.pickMode) {
      return Scaffold(
        appBar: AppBar(title: const Text('Select customer')),
        body: body,
        floatingActionButton: fab,
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      body: body,
      floatingActionButton: fab,
    );
  }
}
