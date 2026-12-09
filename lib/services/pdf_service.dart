import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/invoice.dart';
import '../models/store_profile.dart';
import '../utils/formatters.dart';

/// Builds a GST tax invoice PDF. The built-in PDF fonts have no rupee glyph,
/// so amounts are printed as plain figures under an "Amount (Rs.)" heading.
class PdfService {
  static Future<Uint8List> buildInvoice({
    required Invoice invoice,
    required StoreProfile store,
    File? logo,
  }) async {
    final doc = pw.Document(title: 'Invoice ${invoice.number}', author: store.brandName);
    final t = invoice.totals;
    final logoImage =
        logo != null ? pw.MemoryImage(await logo.readAsBytes()) : null;

    const grey = PdfColors.grey700;
    final headStyle = pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9);
    const cellStyle = pw.TextStyle(fontSize: 9);

    pw.Widget cell(String text,
            {pw.TextAlign align = pw.TextAlign.left, bool bold = false}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: pw.Text(text,
              textAlign: align,
              style: bold ? headStyle : cellStyle),
        );

    pw.Widget kv(String k, String v, {bool bold = false}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(k,
                  style: bold
                      ? pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)
                      : const pw.TextStyle(fontSize: 9)),
              pw.Text(v,
                  style: bold
                      ? pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)
                      : const pw.TextStyle(fontSize: 9)),
            ],
          ),
        );

    final c = invoice.customer;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          // Header
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logoImage != null)
                pw.Container(
                  width: 64,
                  height: 64,
                  margin: const pw.EdgeInsets.only(right: 12),
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(store.brandName,
                        style: pw.TextStyle(
                            fontSize: 20, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 2),
                    pw.Text(store.fullAddress,
                        style: const pw.TextStyle(fontSize: 9, color: grey)),
                    pw.Text(
                        'Ph: ${store.phone}'
                        '${store.email.isNotEmpty ? '  |  ${store.email}' : ''}',
                        style: const pw.TextStyle(fontSize: 9, color: grey)),
                    pw.Text(
                        'GSTIN: ${store.gstin}'
                        '${store.pan.isNotEmpty ? '  |  PAN: ${store.pan}' : ''}',
                        style: pw.TextStyle(
                            fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    if (store.bisLicense.isNotEmpty)
                      pw.Text('BIS Hallmark Reg. No.: ${store.bisLicense}',
                          style: const pw.TextStyle(fontSize: 9, color: grey)),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(invoice.cancelled ? 'CANCELLED INVOICE' : 'TAX INVOICE',
                      style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: invoice.cancelled ? PdfColors.red : PdfColors.black)),
                  pw.SizedBox(height: 4),
                  pw.Text('No: ${invoice.number}',
                      style: const pw.TextStyle(fontSize: 10)),
                  pw.Text('Date: ${Fmt.date(invoice.date)}',
                      style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ],
          ),
          pw.Divider(thickness: 1.2),

          // Customer
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Billed to',
                        style: const pw.TextStyle(fontSize: 8, color: grey)),
                    pw.Text(c.name,
                        style: pw.TextStyle(
                            fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    if (c.address.isNotEmpty)
                      pw.Text(c.address, style: cellStyle),
                    if (c.phone.isNotEmpty)
                      pw.Text('Ph: ${c.phone}', style: cellStyle),
                    if (c.gstin.isNotEmpty)
                      pw.Text('GSTIN: ${c.gstin}', style: cellStyle),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Place of supply',
                      style: const pw.TextStyle(fontSize: 8, color: grey)),
                  pw.Text(c.state.isNotEmpty ? c.state : store.state,
                      style: cellStyle),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),

          // Items
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
            columnWidths: const {
              0: pw.FixedColumnWidth(18),
              1: pw.FlexColumnWidth(3.2),
              2: pw.FixedColumnWidth(36),
              3: pw.FixedColumnWidth(42),
              4: pw.FixedColumnWidth(42),
              5: pw.FixedColumnWidth(48),
              6: pw.FixedColumnWidth(48),
              7: pw.FixedColumnWidth(60),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  cell('#', bold: true),
                  cell('Description', bold: true),
                  cell('HSN', bold: true),
                  cell('Gross wt (g)', bold: true, align: pw.TextAlign.right),
                  cell('Net wt (g)', bold: true, align: pw.TextAlign.right),
                  cell('Rate/g', bold: true, align: pw.TextAlign.right),
                  cell('Making', bold: true, align: pw.TextAlign.right),
                  cell('Amount (Rs.)', bold: true, align: pw.TextAlign.right),
                ],
              ),
              for (var i = 0; i < invoice.items.length; i++)
                pw.TableRow(children: [
                  cell('${i + 1}'),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(invoice.items[i].description, style: cellStyle),
                        pw.Text(
                          [
                            invoice.items[i].metal,
                            if (invoice.items[i].pieces > 1)
                              'Qty ${invoice.items[i].pieces}',
                            if (invoice.items[i].huid.isNotEmpty)
                              'HUID ${invoice.items[i].huid}',
                            if (invoice.items[i].stoneCharges > 0)
                              'Stone ${Fmt.moneyPlain(invoice.items[i].stoneCharges)}',
                          ].join(' | '),
                          style: const pw.TextStyle(fontSize: 7.5, color: grey),
                        ),
                      ],
                    ),
                  ),
                  cell(invoice.items[i].hsn),
                  cell(Fmt.weight(invoice.items[i].grossWeight),
                      align: pw.TextAlign.right),
                  cell(Fmt.weight(invoice.items[i].netWeight),
                      align: pw.TextAlign.right),
                  cell(Fmt.moneyPlain(invoice.items[i].ratePerGram),
                      align: pw.TextAlign.right),
                  cell(Fmt.moneyPlain(invoice.items[i].makingCharges),
                      align: pw.TextAlign.right),
                  cell(Fmt.moneyPlain(invoice.items[i].amount),
                      align: pw.TextAlign.right),
                ]),
            ],
          ),
          pw.SizedBox(height: 10),

          // Totals
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 5,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Amount in words',
                        style: const pw.TextStyle(fontSize: 8, color: grey)),
                    pw.Text(amountInWords(t.netPayable),
                        style: pw.TextStyle(
                            fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    if (invoice.notes.isNotEmpty) ...[
                      pw.SizedBox(height: 6),
                      pw.Text('Notes: ${invoice.notes}', style: cellStyle),
                    ],
                    if (invoice.payments.isNotEmpty) ...[
                      pw.SizedBox(height: 8),
                      pw.Text('Payments received',
                          style: pw.TextStyle(
                              fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      for (final p in invoice.payments)
                        pw.Text(
                          '${Fmt.date(p.date)}  ${p.mode.label}'
                          '${p.reference.isNotEmpty ? ' (${p.reference})' : ''}'
                          ': Rs. ${Fmt.moneyPlain(p.amount)}',
                          style: cellStyle,
                        ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                flex: 4,
                child: pw.Column(children: [
                  kv('Sub total', Fmt.moneyPlain(t.subtotal)),
                  if (t.discount > 0) kv('Discount', '- ${Fmt.moneyPlain(t.discount)}'),
                  kv('Taxable value', Fmt.moneyPlain(t.taxable)),
                  if (invoice.interState)
                    kv('IGST @ ${Fmt.compact(invoice.gstRate)}%',
                        Fmt.moneyPlain(t.igst))
                  else ...[
                    kv('CGST @ ${Fmt.compact(invoice.gstRate / 2)}%',
                        Fmt.moneyPlain(t.cgst)),
                    kv('SGST @ ${Fmt.compact(invoice.gstRate / 2)}%',
                        Fmt.moneyPlain(t.sgst)),
                  ],
                  if (t.roundOff != 0) kv('Round off', Fmt.moneyPlain(t.roundOff)),
                  pw.Divider(height: 6),
                  kv('Invoice total', Fmt.moneyPlain(t.total), bold: true),
                  if (t.exchange > 0)
                    kv(
                        'Old metal exchange'
                        '${invoice.exchangeDescription.isNotEmpty ? ' (${invoice.exchangeDescription})' : ''}',
                        '- ${Fmt.moneyPlain(t.exchange)}'),
                  if (t.exchange > 0)
                    kv('Net payable', Fmt.moneyPlain(t.netPayable), bold: true),
                  kv('Paid', Fmt.moneyPlain(t.paid)),
                  kv('Balance due', Fmt.moneyPlain(t.balance), bold: true),
                ]),
              ),
            ],
          ),
          pw.SizedBox(height: 14),

          // Bank + terms + signature
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (store.bankName.isNotEmpty || store.upiId.isNotEmpty) ...[
                      pw.Text('Payment details',
                          style: pw.TextStyle(
                              fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      if (store.bankName.isNotEmpty)
                        pw.Text(
                            '${store.bankName}  A/c: ${store.bankAccount}  IFSC: ${store.bankIfsc}',
                            style: cellStyle),
                      if (store.upiId.isNotEmpty)
                        pw.Text('UPI: ${store.upiId}', style: cellStyle),
                      pw.SizedBox(height: 6),
                    ],
                    if (store.terms.isNotEmpty) ...[
                      pw.Text('Terms & conditions',
                          style: pw.TextStyle(
                              fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      pw.Text(store.terms,
                          style: const pw.TextStyle(fontSize: 8, color: grey)),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Column(
                children: [
                  pw.SizedBox(height: 36),
                  pw.Container(width: 130, height: 0.5, color: PdfColors.black),
                  pw.Text('For ${store.brandName}',
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('Authorised signatory',
                      style: const pw.TextStyle(fontSize: 8, color: grey)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Center(
            child: pw.Text('This is a computer generated invoice.',
                style: const pw.TextStyle(fontSize: 7.5, color: grey)),
          ),
        ],
      ),
    );

    return doc.save();
  }
}
