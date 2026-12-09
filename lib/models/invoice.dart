import 'dart:convert';

import 'customer.dart';

double round2(double v) => (v * 100).round() / 100;

enum MakingType {
  percent('% of metal value'),
  perGram('Per gram'),
  flat('Flat amount');

  final String label;
  const MakingType(this.label);
}

class InvoiceItem {
  final String description;
  final String hsn;
  final String metal; // see MetalTypes
  final String huid; // hallmark unique ID, optional
  final int pieces;
  final double grossWeight; // grams
  final double netWeight; // grams of metal (excl. stones)
  final double ratePerGram;
  final MakingType makingType;
  final double makingValue;
  final double stoneCharges;

  const InvoiceItem({
    required this.description,
    this.hsn = '7113',
    required this.metal,
    this.huid = '',
    this.pieces = 1,
    this.grossWeight = 0,
    this.netWeight = 0,
    this.ratePerGram = 0,
    this.makingType = MakingType.percent,
    this.makingValue = 0,
    this.stoneCharges = 0,
  });

  double get metalValue => round2(netWeight * ratePerGram);

  double get makingCharges {
    switch (makingType) {
      case MakingType.percent:
        return round2(metalValue * makingValue / 100);
      case MakingType.perGram:
        return round2(netWeight * makingValue);
      case MakingType.flat:
        return round2(makingValue);
    }
  }

  /// Value of this line before discount and GST.
  double get amount => round2(metalValue + makingCharges + stoneCharges);

  Map<String, dynamic> toMap() => {
        'description': description,
        'hsn': hsn,
        'metal': metal,
        'huid': huid,
        'pieces': pieces,
        'grossWeight': grossWeight,
        'netWeight': netWeight,
        'ratePerGram': ratePerGram,
        'makingType': makingType.name,
        'makingValue': makingValue,
        'stoneCharges': stoneCharges,
      };

  factory InvoiceItem.fromMap(Map<String, dynamic> m) => InvoiceItem(
        description: m['description'] as String? ?? '',
        hsn: m['hsn'] as String? ?? '7113',
        metal: m['metal'] as String? ?? 'Other',
        huid: m['huid'] as String? ?? '',
        pieces: (m['pieces'] as num?)?.toInt() ?? 1,
        grossWeight: (m['grossWeight'] as num?)?.toDouble() ?? 0,
        netWeight: (m['netWeight'] as num?)?.toDouble() ?? 0,
        ratePerGram: (m['ratePerGram'] as num?)?.toDouble() ?? 0,
        makingType: MakingType.values.firstWhere(
          (t) => t.name == m['makingType'],
          orElse: () => MakingType.percent,
        ),
        makingValue: (m['makingValue'] as num?)?.toDouble() ?? 0,
        stoneCharges: (m['stoneCharges'] as num?)?.toDouble() ?? 0,
      );
}

enum PaymentMode {
  cash('Cash'),
  upi('UPI'),
  card('Card'),
  bank('Bank transfer'),
  cheque('Cheque');

  final String label;
  const PaymentMode(this.label);
}

class Payment {
  final PaymentMode mode;
  final double amount;
  final DateTime date;
  final String reference;

  const Payment({
    required this.mode,
    required this.amount,
    required this.date,
    this.reference = '',
  });

  Map<String, dynamic> toMap() => {
        'mode': mode.name,
        'amount': amount,
        'date': date.millisecondsSinceEpoch,
        'reference': reference,
      };

  factory Payment.fromMap(Map<String, dynamic> m) => Payment(
        mode: PaymentMode.values.firstWhere((p) => p.name == m['mode'],
            orElse: () => PaymentMode.cash),
        amount: (m['amount'] as num).toDouble(),
        date: DateTime.fromMillisecondsSinceEpoch((m['date'] as num).toInt()),
        reference: m['reference'] as String? ?? '',
      );
}

/// All derived money figures for an invoice.
class InvoiceTotals {
  final double subtotal;
  final double discount;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double roundOff;
  final double total; // invoice value (rounded to whole rupee)
  final double exchange; // old metal credit
  final double netPayable;
  final double paid;
  final double balance;

  const InvoiceTotals({
    required this.subtotal,
    required this.discount,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.roundOff,
    required this.total,
    required this.exchange,
    required this.netPayable,
    required this.paid,
    required this.balance,
  });

  double get gstTotal => round2(cgst + sgst + igst);
}

class Invoice {
  final String id;
  final String number;
  final DateTime date;
  final Customer customer; // snapshot at time of billing
  final List<InvoiceItem> items;
  final double discount; // flat amount, before GST
  final double gstRate; // total GST %, e.g. 3
  final bool interState; // IGST instead of CGST + SGST
  final String exchangeDescription;
  final double exchangeWeight;
  final double exchangeRate;
  final List<Payment> payments;
  final String notes;
  final bool cancelled;

  const Invoice({
    required this.id,
    required this.number,
    required this.date,
    required this.customer,
    required this.items,
    this.discount = 0,
    this.gstRate = 3,
    this.interState = false,
    this.exchangeDescription = '',
    this.exchangeWeight = 0,
    this.exchangeRate = 0,
    this.payments = const [],
    this.notes = '',
    this.cancelled = false,
  });

  double get exchangeValue => round2(exchangeWeight * exchangeRate);

  InvoiceTotals get totals => calculate(
        items: items,
        discount: discount,
        gstRate: gstRate,
        interState: interState,
        exchange: exchangeValue,
        paid: payments.fold<double>(0, (s, p) => round2(s + p.amount)),
      );

  /// Pure calculation so the editor can preview totals before saving.
  static InvoiceTotals calculate({
    required List<InvoiceItem> items,
    double discount = 0,
    required double gstRate,
    required bool interState,
    double exchange = 0,
    double paid = 0,
  }) {
    final subtotal = round2(items.fold<double>(0, (s, i) => s + i.amount));
    final disc = discount.clamp(0, subtotal).toDouble();
    final taxable = round2(subtotal - disc);
    final gst = round2(taxable * gstRate / 100);
    double cgst = 0, sgst = 0, igst = 0;
    if (interState) {
      igst = gst;
    } else {
      cgst = round2(gst / 2);
      sgst = round2(gst - cgst);
    }
    final raw = round2(taxable + cgst + sgst + igst);
    final total = raw.roundToDouble();
    final roundOff = round2(total - raw);
    final netPayable = round2(total - exchange);
    return InvoiceTotals(
      subtotal: subtotal,
      discount: disc,
      taxable: taxable,
      cgst: cgst,
      sgst: sgst,
      igst: igst,
      roundOff: roundOff,
      total: total,
      exchange: exchange,
      netPayable: netPayable,
      paid: paid,
      balance: round2(netPayable - paid),
    );
  }

  Invoice copyWith({
    List<Payment>? payments,
    bool? cancelled,
  }) =>
      Invoice(
        id: id,
        number: number,
        date: date,
        customer: customer,
        items: items,
        discount: discount,
        gstRate: gstRate,
        interState: interState,
        exchangeDescription: exchangeDescription,
        exchangeWeight: exchangeWeight,
        exchangeRate: exchangeRate,
        payments: payments ?? this.payments,
        notes: notes,
        cancelled: cancelled ?? this.cancelled,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'number': number,
        'date': date.millisecondsSinceEpoch,
        'customer': customer.toMap(),
        'items': items.map((i) => i.toMap()).toList(),
        'discount': discount,
        'gstRate': gstRate,
        'interState': interState,
        'exchangeDescription': exchangeDescription,
        'exchangeWeight': exchangeWeight,
        'exchangeRate': exchangeRate,
        'payments': payments.map((p) => p.toMap()).toList(),
        'notes': notes,
        'cancelled': cancelled,
      };

  factory Invoice.fromMap(Map<String, dynamic> m) => Invoice(
        id: m['id'] as String,
        number: m['number'] as String,
        date: DateTime.fromMillisecondsSinceEpoch((m['date'] as num).toInt()),
        customer: Customer.fromMap(m['customer'] as Map<String, dynamic>),
        items: (m['items'] as List)
            .map((e) => InvoiceItem.fromMap(e as Map<String, dynamic>))
            .toList(),
        discount: (m['discount'] as num?)?.toDouble() ?? 0,
        gstRate: (m['gstRate'] as num?)?.toDouble() ?? 3,
        interState: m['interState'] as bool? ?? false,
        exchangeDescription: m['exchangeDescription'] as String? ?? '',
        exchangeWeight: (m['exchangeWeight'] as num?)?.toDouble() ?? 0,
        exchangeRate: (m['exchangeRate'] as num?)?.toDouble() ?? 0,
        payments: (m['payments'] as List? ?? [])
            .map((e) => Payment.fromMap(e as Map<String, dynamic>))
            .toList(),
        notes: m['notes'] as String? ?? '',
        cancelled: m['cancelled'] as bool? ?? false,
      );

  String toJson() => jsonEncode(toMap());
  factory Invoice.fromJson(String s) =>
      Invoice.fromMap(jsonDecode(s) as Map<String, dynamic>);
}
