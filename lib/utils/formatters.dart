import 'package:intl/intl.dart';

class Fmt {
  Fmt._();

  static final _money = NumberFormat.currency(
      locale: 'en_IN', symbol: '\u20B9', decimalDigits: 2);
  static final _moneyPlain =
      NumberFormat.currency(locale: 'en_IN', symbol: '', decimalDigits: 2);
  static final _date = DateFormat('dd MMM yyyy');
  static final _dateTime = DateFormat('dd MMM yyyy, hh:mm a');

  static String money(double v) => _money.format(v);

  /// Amount with Indian digit grouping and no currency symbol (for PDFs).
  static String moneyPlain(double v) => _moneyPlain.format(v).trim();

  static String date(DateTime d) => _date.format(d);
  static String dateTime(DateTime d) => _dateTime.format(d);

  static String weight(double v) => v.toStringAsFixed(3);

  /// Trims trailing zeros: 3.0 -> "3", 1.5 -> "1.5".
  static String compact(double v) {
    final s = v.toStringAsFixed(2);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Financial year label like "2026-27" for a given date (April–March).
  static String financialYear(DateTime d) {
    final start = d.month >= 4 ? d.year : d.year - 1;
    final end = (start + 1) % 100;
    return '$start-${end.toString().padLeft(2, '0')}';
  }
}

/// Converts a rupee amount to words using the Indian numbering system.
String amountInWords(double amount) {
  final rounded = (amount * 100).round();
  final rupees = rounded ~/ 100;
  final paise = rounded % 100;
  final buf = StringBuffer('Rupees ');
  buf.write(rupees == 0 ? 'Zero' : _indianWords(rupees));
  if (paise > 0) {
    buf.write(' and ${_indianWords(paise)} Paise');
  }
  buf.write(' Only');
  return buf.toString();
}

const _ones = [
  '',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
  'Seven',
  'Eight',
  'Nine',
  'Ten',
  'Eleven',
  'Twelve',
  'Thirteen',
  'Fourteen',
  'Fifteen',
  'Sixteen',
  'Seventeen',
  'Eighteen',
  'Nineteen',
];
const _tens = [
  '',
  '',
  'Twenty',
  'Thirty',
  'Forty',
  'Fifty',
  'Sixty',
  'Seventy',
  'Eighty',
  'Ninety',
];

String _below100(int n) {
  if (n < 20) return _ones[n];
  final t = _tens[n ~/ 10];
  final o = _ones[n % 10];
  return o.isEmpty ? t : '$t $o';
}

String _below1000(int n) {
  if (n < 100) return _below100(n);
  final h = '${_ones[n ~/ 100]} Hundred';
  final rest = n % 100;
  return rest == 0 ? h : '$h ${_below100(rest)}';
}

String _indianWords(int n) {
  if (n == 0) return '';
  final parts = <String>[];
  final crore = n ~/ 10000000;
  n %= 10000000;
  final lakh = n ~/ 100000;
  n %= 100000;
  final thousand = n ~/ 1000;
  n %= 1000;
  if (crore > 0) parts.add('${_indianWords(crore)} Crore');
  if (lakh > 0) parts.add('${_below100(lakh)} Lakh');
  if (thousand > 0) parts.add('${_below100(thousand)} Thousand');
  if (n > 0) parts.add(_below1000(n));
  return parts.join(' ');
}
