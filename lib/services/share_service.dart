import 'dart:io';

import 'package:flutter/painting.dart' show Rect;
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/invoice.dart';
import '../models/store_profile.dart';
import '../utils/formatters.dart';
import 'pdf_service.dart';

/// Sends invoices to the customer as a PDF with a short message.
///
/// WhatsApp and other messaging apps are reached through the system share
/// sheet, which is the only route that can attach a file. A message can't be
/// sent straight to a phone number with the PDF attached without the WhatsApp
/// Business API.
class ShareService {
  ShareService._();

  static String invoiceFileName(Invoice inv) =>
      '${inv.number.replaceAll('/', '-')}.pdf';

  static String invoiceSubject(Invoice inv, StoreProfile store) =>
      'Invoice ${inv.number} from ${store.brandName}';

  /// Plain-text message that goes with the PDF.
  static String invoiceMessage(Invoice inv, StoreProfile store) {
    final t = inv.totals;
    return [
      'Dear ${inv.customer.name},',
      '',
      'Please find invoice ${inv.number} dated ${Fmt.date(inv.date)} '
          'from ${store.brandName}.',
      'Invoice total: ${Fmt.money(t.netPayable)}',
      if (t.balance > 0.005) 'Balance due: ${Fmt.money(t.balance)}',
      if (store.upiId.isNotEmpty) 'UPI: ${store.upiId}',
      '',
      'Thank you for your purchase.',
      store.brandName,
      if (store.phone.isNotEmpty) store.phone,
    ].join('\n');
  }

  static Future<File> _writePdf(
      Invoice inv, StoreProfile store, File? logo) async {
    final bytes = await PdfService.buildInvoice(
        invoice: inv, store: store, logo: logo);
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, invoiceFileName(inv)));
    return file.writeAsBytes(bytes, flush: true);
  }

  /// Opens the system share sheet with the PDF attached. WhatsApp, Gmail,
  /// Files and other installed apps appear there.
  static Future<void> shareInvoice(
    Invoice inv,
    StoreProfile store, {
    File? logo,
    Rect? origin,
  }) async {
    final pdf = await _writePdf(inv, store, logo);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(pdf.path, mimeType: 'application/pdf')],
      fileNameOverrides: [invoiceFileName(inv)],
      subject: invoiceSubject(inv, store),
      text: invoiceMessage(inv, store),
      sharePositionOrigin: origin,
    ));
  }

  /// Opens the device's email app with the customer's address filled in and
  /// the PDF attached. Falls back to the share sheet if no mail app can be
  /// used (for example, no email account is set up).
  ///
  /// Returns true if the mail composer opened, false if the share sheet was used.
  static Future<bool> emailInvoice(
    Invoice inv,
    StoreProfile store, {
    File? logo,
    Rect? origin,
  }) async {
    final pdf = await _writePdf(inv, store, logo);
    try {
      await FlutterEmailSender.send(Email(
        recipients: [
          if (inv.customer.email.trim().isNotEmpty) inv.customer.email.trim(),
        ],
        subject: invoiceSubject(inv, store),
        body: invoiceMessage(inv, store),
        attachmentPaths: [pdf.path],
        isHTML: false,
      ));
      return true;
    } catch (_) {
      await SharePlus.instance.share(ShareParams(
        files: [XFile(pdf.path, mimeType: 'application/pdf')],
        fileNameOverrides: [invoiceFileName(inv)],
        subject: invoiceSubject(inv, store),
        text: invoiceMessage(inv, store),
        sharePositionOrigin: origin,
      ));
      return false;
    }
  }
}
