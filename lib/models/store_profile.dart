import 'dart:convert';

/// Everything captured during first-run setup. Each store that installs the
/// app fills this in once; it drives invoice headers, numbering and GST.
class StoreProfile {
  final String brandName;
  final String ownerName;
  final String gstin;
  final String pan;
  final String bisLicense; // BIS hallmarking registration / licence no.
  final String addressLine;
  final String city;
  final String state;
  final String pincode;
  final String phone;
  final String email;
  final String? logoPath; // file name inside the app documents directory
  final String invoicePrefix;
  final int nextInvoiceNumber;
  final double defaultGstRate; // % (3 for jewellery)
  final String bankName;
  final String bankAccount;
  final String bankIfsc;
  final String upiId;
  final String terms;

  const StoreProfile({
    required this.brandName,
    this.ownerName = '',
    required this.gstin,
    this.pan = '',
    this.bisLicense = '',
    required this.addressLine,
    required this.city,
    required this.state,
    required this.pincode,
    required this.phone,
    this.email = '',
    this.logoPath,
    this.invoicePrefix = 'INV',
    this.nextInvoiceNumber = 1,
    this.defaultGstRate = 3,
    this.bankName = '',
    this.bankAccount = '',
    this.bankIfsc = '',
    this.upiId = '',
    this.terms =
        '1. Goods once sold will not be taken back or exchanged.\n'
            '2. Old gold/silver exchange is subject to purity testing.\n'
            '3. Subject to local jurisdiction only.',
  });

  String get fullAddress => [
        addressLine,
        city,
        if (state.isNotEmpty) state,
        pincode,
      ].where((s) => s.trim().isNotEmpty).join(', ');

  StoreProfile copyWith({
    String? brandName,
    String? ownerName,
    String? gstin,
    String? pan,
    String? bisLicense,
    String? addressLine,
    String? city,
    String? state,
    String? pincode,
    String? phone,
    String? email,
    String? logoPath,
    bool clearLogo = false,
    String? invoicePrefix,
    int? nextInvoiceNumber,
    double? defaultGstRate,
    String? bankName,
    String? bankAccount,
    String? bankIfsc,
    String? upiId,
    String? terms,
  }) {
    return StoreProfile(
      brandName: brandName ?? this.brandName,
      ownerName: ownerName ?? this.ownerName,
      gstin: gstin ?? this.gstin,
      pan: pan ?? this.pan,
      bisLicense: bisLicense ?? this.bisLicense,
      addressLine: addressLine ?? this.addressLine,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      logoPath: clearLogo ? null : (logoPath ?? this.logoPath),
      invoicePrefix: invoicePrefix ?? this.invoicePrefix,
      nextInvoiceNumber: nextInvoiceNumber ?? this.nextInvoiceNumber,
      defaultGstRate: defaultGstRate ?? this.defaultGstRate,
      bankName: bankName ?? this.bankName,
      bankAccount: bankAccount ?? this.bankAccount,
      bankIfsc: bankIfsc ?? this.bankIfsc,
      upiId: upiId ?? this.upiId,
      terms: terms ?? this.terms,
    );
  }

  Map<String, dynamic> toMap() => {
        'brandName': brandName,
        'ownerName': ownerName,
        'gstin': gstin,
        'pan': pan,
        'bisLicense': bisLicense,
        'addressLine': addressLine,
        'city': city,
        'state': state,
        'pincode': pincode,
        'phone': phone,
        'email': email,
        'logoPath': logoPath,
        'invoicePrefix': invoicePrefix,
        'nextInvoiceNumber': nextInvoiceNumber,
        'defaultGstRate': defaultGstRate,
        'bankName': bankName,
        'bankAccount': bankAccount,
        'bankIfsc': bankIfsc,
        'upiId': upiId,
        'terms': terms,
      };

  factory StoreProfile.fromMap(Map<String, dynamic> m) => StoreProfile(
        brandName: m['brandName'] as String? ?? '',
        ownerName: m['ownerName'] as String? ?? '',
        gstin: m['gstin'] as String? ?? '',
        pan: m['pan'] as String? ?? '',
        bisLicense: m['bisLicense'] as String? ?? '',
        addressLine: m['addressLine'] as String? ?? '',
        city: m['city'] as String? ?? '',
        state: m['state'] as String? ?? '',
        pincode: m['pincode'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        email: m['email'] as String? ?? '',
        logoPath: m['logoPath'] as String?,
        invoicePrefix: m['invoicePrefix'] as String? ?? 'INV',
        nextInvoiceNumber: (m['nextInvoiceNumber'] as num?)?.toInt() ?? 1,
        defaultGstRate: (m['defaultGstRate'] as num?)?.toDouble() ?? 3,
        bankName: m['bankName'] as String? ?? '',
        bankAccount: m['bankAccount'] as String? ?? '',
        bankIfsc: m['bankIfsc'] as String? ?? '',
        upiId: m['upiId'] as String? ?? '',
        terms: m['terms'] as String? ?? '',
      );

  String toJson() => jsonEncode(toMap());
  factory StoreProfile.fromJson(String s) =>
      StoreProfile.fromMap(jsonDecode(s) as Map<String, dynamic>);
}
