import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/invoice.dart';
import '../providers/app_state.dart';
import '../services/share_service.dart';

/// Opens the share options for [invoice] as a bottom sheet.
Future<void> showShareInvoiceSheet(BuildContext context, Invoice invoice) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => ShareInvoiceSheet(invoice: invoice),
  );
}

class ShareInvoiceSheet extends StatelessWidget {
  const ShareInvoiceSheet({super.key, required this.invoice});
  final Invoice invoice;

  /// iPad needs an anchor point for the share popover.
  Rect? _originOf(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Closes the sheet, then runs [action] so the share UI is not hidden
  /// behind it. Errors are shown as a snackbar.
  Future<void> _run(
    BuildContext context,
    Future<void> Function(AppState app, Rect? origin) action,
  ) async {
    final app = context.read<AppState>();
    final origin = _originOf(context);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    try {
      await action(app, origin);
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text('Could not share the invoice: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final store = app.profile!;
    final email = invoice.customer.email.trim();
    final phone = invoice.customer.phone.trim();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Send ${invoice.number}',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF25D366),
                child: Icon(Icons.chat, color: Colors.white),
              ),
              title: const Text('WhatsApp'),
              subtitle: Text(phone.isEmpty
                  ? 'PDF and message, then pick the chat'
                  : 'PDF and message, then pick +91 $phone'),
              onTap: () => _run(context, (app, origin) =>
                  ShareService.shareInvoice(invoice, store,
                      logo: app.logoFile, origin: origin)),
            ),
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.email_outlined)),
              title: const Text('Email'),
              subtitle: Text(email.isEmpty
                  ? 'PDF attached. Type the customer\'s email address'
                  : 'PDF attached, to $email'),
              onTap: () => _run(context, (app, origin) async {
                await ShareService.emailInvoice(invoice, store,
                    logo: app.logoFile, origin: origin);
              }),
            ),
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.ios_share)),
              title: const Text('Other apps'),
              subtitle: const Text('Files, Google Drive, Telegram, and more'),
              onTap: () => _run(context, (app, origin) =>
                  ShareService.shareInvoice(invoice, store,
                      logo: app.logoFile, origin: origin)),
            ),
          ],
        ),
      ),
    );
  }
}
