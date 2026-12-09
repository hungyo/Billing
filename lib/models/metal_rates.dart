import 'dart:convert';

/// Metal / purity options offered on an invoice line.
class MetalTypes {
  MetalTypes._();

  static const gold24 = 'Gold 24K';
  static const gold22 = 'Gold 22K';
  static const gold18 = 'Gold 18K';
  static const silver999 = 'Silver 999';
  static const silver925 = 'Silver 925';
  static const platinum950 = 'Platinum 950';
  static const other = 'Other';

  /// Types that have a daily rate per gram.
  static const rated = [
    gold24,
    gold22,
    gold18,
    silver999,
    silver925,
    platinum950,
  ];

  static const all = [...rated, other];
}

/// Today's rates per gram (INR) keyed by [MetalTypes] value.
class MetalRates {
  final Map<String, double> perGram;
  final DateTime? updatedAt;

  const MetalRates({this.perGram = const {}, this.updatedAt});

  double rateFor(String metal) => perGram[metal] ?? 0;

  MetalRates copyWith({Map<String, double>? perGram, DateTime? updatedAt}) =>
      MetalRates(
        perGram: perGram ?? this.perGram,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  String toJson() => jsonEncode({
        'perGram': perGram,
        'updatedAt': updatedAt?.millisecondsSinceEpoch,
      });

  factory MetalRates.fromJson(String s) {
    final m = jsonDecode(s) as Map<String, dynamic>;
    final raw = (m['perGram'] as Map<String, dynamic>? ?? {});
    final ts = (m['updatedAt'] as num?)?.toInt();
    return MetalRates(
      perGram: raw.map((k, v) => MapEntry(k, (v as num).toDouble())),
      updatedAt: ts == null ? null : DateTime.fromMillisecondsSinceEpoch(ts),
    );
  }
}
