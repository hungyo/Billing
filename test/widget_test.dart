import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_billing/models/customer.dart';
import 'package:jewel_billing/models/invoice.dart';
import 'package:jewel_billing/models/metal_rates.dart';
import 'package:jewel_billing/models/store_profile.dart';
import 'package:jewel_billing/services/pdf_service.dart';
import 'package:jewel_billing/utils/formatters.dart';
import 'package:jewel_billing/utils/validators.dart';

void main() {
  group('GSTIN validation', () {
    test('accepts a valid GSTIN (checksum ok)', () {
      expect(Validators.isValidGstin('27AAPFU0939F1ZV'), isTrue);
      expect(Validators.isValidGstin('27aapfu0939f1zv'), isTrue);
    });
    test('rejects bad checksum, format, and state code', () {
      expect(Validators.isValidGstin('27AAPFU0939F1ZA'), isFalse);
      expect(Validators.isValidGstin('27AAPFU0939F1'), isFalse);
      expect(Validators.isValidGstin('99AAPFU0939F1ZV'), isFalse);
    });
  });

  group('Invoice calculation', () {
    const ring = InvoiceItem(
      description: 'Gold ring',
      metal: MetalTypes.gold22,
      grossWeight: 10,
      netWeight: 10,
      ratePerGram: 6000,
      makingType: MakingType.percent,
      makingValue: 10,
      stoneCharges: 500,
    );

    test('line amount = metal + making + stone', () {
      expect(ring.metalValue, 60000);
      expect(ring.makingCharges, 6000);
      expect(ring.amount, 66500);
    });

    test('making charge types', () {
      const perGram = InvoiceItem(
          description: 'x',
          metal: MetalTypes.gold22,
          netWeight: 5,
          ratePerGram: 1000,
          makingType: MakingType.perGram,
          makingValue: 100);
      const flat = InvoiceItem(
          description: 'x',
          metal: MetalTypes.gold22,
          netWeight: 5,
          ratePerGram: 1000,
          makingType: MakingType.flat,
          makingValue: 750);
      expect(perGram.makingCharges, 500);
      expect(flat.makingCharges, 750);
    });

    test('intra-state splits GST into CGST + SGST', () {
      final t = Invoice.calculate(
          items: [ring], discount: 1500, gstRate: 3, interState: false);
      expect(t.subtotal, 66500);
      expect(t.taxable, 65000);
      expect(t.cgst, 975);
      expect(t.sgst, 975);
      expect(t.igst, 0);
      expect(t.total, 66950);
      expect(t.balance, 66950);
    });

    test('inter-state charges IGST only', () {
      final t = Invoice.calculate(items: [ring], gstRate: 3, interState: true);
      expect(t.igst, 1995);
      expect(t.cgst, 0);
      expect(t.sgst, 0);
      expect(t.total, 68495);
    });

    test('rounds total to whole rupee and records round-off', () {
      const item = InvoiceItem(
          description: 'x',
          metal: MetalTypes.other,
          makingType: MakingType.flat,
          makingValue: 1000.40);
      final t = Invoice.calculate(items: [item], gstRate: 3, interState: false);
      expect(t.total, t.total.roundToDouble());
      expect((t.taxable + t.cgst + t.sgst + t.roundOff - t.total).abs(),
          lessThan(0.005));
    });

    test('exchange and payments reduce the balance', () {
      final t = Invoice.calculate(
          items: [ring],
          gstRate: 3,
          interState: false,
          exchange: 20000,
          paid: 10000);
      expect(t.total, 68495);
      expect(t.netPayable, 48495);
      expect(t.balance, 38495);
    });

    test('discount cannot exceed subtotal', () {
      final t = Invoice.calculate(
          items: [ring], discount: 999999, gstRate: 3, interState: false);
      expect(t.taxable, 0);
      expect(t.total, 0);
    });

    test('invoice survives a JSON round trip', () {
      final inv = Invoice(
        id: '1',
        number: 'INV/2026-27/0001',
        date: DateTime(2026, 11, 28),
        customer: Customer(
            id: 'c1', name: 'Test', createdAt: DateTime(2026, 1, 1)),
        items: [ring],
        discount: 1500,
        payments: [
          Payment(
              mode: PaymentMode.upi, amount: 1000, date: DateTime(2026, 11, 28))
        ],
      );
      final back = Invoice.fromJson(inv.toJson());
      expect(back.totals.total, inv.totals.total);
      expect(back.totals.balance, inv.totals.balance);
      expect(back.customer.name, 'Test');
    });
  });

  test('PDF invoice renders', () async {
    const store = StoreProfile(
      brandName: 'Test Jewellers',
      gstin: '27AAPFU0939F1ZV',
      addressLine: '1 Market Road',
      city: 'Pune',
      state: 'Maharashtra',
      pincode: '411001',
      phone: '9876543210',
    );
    final inv = Invoice(
      id: '1',
      number: 'INV/2026-27/0001',
      date: DateTime(2026, 11, 28),
      customer:
          Customer(id: 'c1', name: 'Test', createdAt: DateTime(2026, 1, 1)),
      items: const [
        InvoiceItem(
            description: 'Gold ring',
            metal: MetalTypes.gold22,
            grossWeight: 10,
            netWeight: 10,
            ratePerGram: 6000,
            makingValue: 10)
      ],
    );
    final bytes = await PdfService.buildInvoice(invoice: inv, store: store);
    expect(String.fromCharCodes(bytes.sublist(0, 4)), '%PDF');
  });

  group('Formatting', () {
    test('amount in words uses the Indian system', () {
      expect(amountInWords(0), 'Rupees Zero Only');
      expect(amountInWords(66950), 'Rupees Sixty Six Thousand Nine Hundred Fifty Only');
      expect(amountInWords(125000), 'Rupees One Lakh Twenty Five Thousand Only');
      expect(amountInWords(10000000), 'Rupees One Crore Only');
      expect(amountInWords(10.5), 'Rupees Ten and Fifty Paise Only');
    });

    test('financial year runs April to March', () {
      expect(Fmt.financialYear(DateTime(2026, 3, 31)), '2025-26');
      expect(Fmt.financialYear(DateTime(2026, 4, 1)), '2026-27');
      expect(Fmt.financialYear(DateTime(2026, 11, 28)), '2026-27');
    });
  });
}
