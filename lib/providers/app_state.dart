import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/metal_rates.dart';
import '../models/store_profile.dart';
import '../services/backup_service.dart';
import '../services/database_service.dart';
import '../services/settings_service.dart';
import '../utils/formatters.dart';

class AppState extends ChangeNotifier {
  AppState({DatabaseService? database, SettingsService? settings})
      : _database = database ?? DatabaseService(),
        _settings = settings ?? SettingsService();

  final DatabaseService _database;
  final SettingsService _settings;
  final _uuid = const Uuid();

  bool loading = true;
  StoreProfile? profile;
  File? logoFile;
  MetalRates rates = const MetalRates();
  List<Customer> customers = [];
  List<Invoice> invoices = [];

  late final BackupService backup =
      BackupService(database: _database, settings: _settings);

  bool get isSetupComplete => profile != null;

  Future<void> load() async {
    await reload();
    loading = false;
    notifyListeners();
  }

  /// Re-reads everything from storage. Used after a backup is restored.
  Future<void> reload() async {
    profile = await _settings.loadProfile();
    logoFile = await _settings.resolveLogo(profile?.logoPath);
    rates = await _settings.loadRates();
    customers = await _database.customers();
    invoices = await _database.invoices();
    notifyListeners();
  }

  // ---- Store profile ----

  /// Saves the store profile. If [newLogo] is given it replaces the old logo;
  /// if [removeLogo] is true the logo is cleared.
  Future<void> saveProfile(
    StoreProfile updated, {
    File? newLogo,
    bool removeLogo = false,
  }) async {
    var result = updated;
    final oldLogo = profile?.logoPath;
    if (newLogo != null) {
      final name = await _settings.storeLogo(newLogo);
      result = result.copyWith(logoPath: name);
      await _settings.deleteLogo(oldLogo);
    } else if (removeLogo) {
      result = result.copyWith(clearLogo: true);
      await _settings.deleteLogo(oldLogo);
    }
    await _settings.saveProfile(result);
    profile = result;
    logoFile = await _settings.resolveLogo(result.logoPath);
    notifyListeners();
  }

  // ---- Rates ----

  Future<void> saveRates(Map<String, double> perGram) async {
    rates = MetalRates(perGram: perGram, updatedAt: DateTime.now());
    await _settings.saveRates(rates);
    notifyListeners();
  }

  // ---- Customers ----

  Customer newCustomer({
    required String name,
    String phone = '',
    String email = '',
    String address = '',
    String state = '',
    String gstin = '',
  }) =>
      Customer(
        id: _uuid.v4(),
        name: name,
        phone: phone,
        email: email,
        address: address,
        state: state,
        gstin: gstin,
        createdAt: DateTime.now(),
      );

  Future<void> saveCustomer(Customer c) async {
    await _database.upsertCustomer(c);
    final i = customers.indexWhere((x) => x.id == c.id);
    if (i >= 0) {
      customers[i] = c;
    } else {
      customers.add(c);
    }
    customers.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
  }

  Future<void> deleteCustomer(String id) async {
    // Invoices keep their own customer snapshot, so history is unaffected.
    await _database.deleteCustomer(id);
    customers.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // ---- Invoices ----

  /// Builds the next invoice number, e.g. `INV/2026-27/0001`.
  String peekNextInvoiceNumber([DateTime? on]) {
    final p = profile!;
    final seq = p.nextInvoiceNumber.toString().padLeft(4, '0');
    return '${p.invoicePrefix}/${Fmt.financialYear(on ?? DateTime.now())}/$seq';
  }

  Future<Invoice> createInvoice({
    required Customer customer,
    required List<InvoiceItem> items,
    required double discount,
    required double gstRate,
    required bool interState,
    String exchangeDescription = '',
    double exchangeWeight = 0,
    double exchangeRate = 0,
    List<Payment> payments = const [],
    String notes = '',
  }) async {
    final now = DateTime.now();
    final invoice = Invoice(
      id: _uuid.v4(),
      number: peekNextInvoiceNumber(now),
      date: now,
      customer: customer,
      items: items,
      discount: discount,
      gstRate: gstRate,
      interState: interState,
      exchangeDescription: exchangeDescription,
      exchangeWeight: exchangeWeight,
      exchangeRate: exchangeRate,
      payments: payments,
      notes: notes,
    );
    await _database.upsertInvoice(invoice);
    invoices.insert(0, invoice);
    final p = profile!;
    await saveProfile(p.copyWith(nextInvoiceNumber: p.nextInvoiceNumber + 1));
    return invoice;
  }

  Future<void> _replaceInvoice(Invoice inv) async {
    await _database.upsertInvoice(inv);
    final i = invoices.indexWhere((x) => x.id == inv.id);
    if (i >= 0) invoices[i] = inv;
    notifyListeners();
  }

  Future<Invoice> addPayment(Invoice inv, Payment payment) async {
    final updated = inv.copyWith(payments: [...inv.payments, payment]);
    await _replaceInvoice(updated);
    return updated;
  }

  /// Invoice numbers must stay sequential for GST, so invoices are cancelled
  /// (kept on record, excluded from totals) rather than deleted.
  Future<Invoice> cancelInvoice(Invoice inv) async {
    final updated = inv.copyWith(cancelled: true);
    await _replaceInvoice(updated);
    return updated;
  }

  Invoice? invoiceById(String id) {
    for (final i in invoices) {
      if (i.id == id) return i;
    }
    return null;
  }

  // ---- Dashboard figures ----

  Iterable<Invoice> get _active => invoices.where((i) => !i.cancelled);

  double salesOn(DateTime day) => _active
      .where((i) =>
          i.date.year == day.year &&
          i.date.month == day.month &&
          i.date.day == day.day)
      .fold<double>(0, (s, i) => s + i.totals.netPayable);

  double salesInMonth(DateTime day) => _active
      .where((i) => i.date.year == day.year && i.date.month == day.month)
      .fold<double>(0, (s, i) => s + i.totals.netPayable);

  double get totalOutstanding =>
      _active.fold<double>(0, (s, i) => s + i.totals.balance);

  int invoiceCountOn(DateTime day) => _active
      .where((i) =>
          i.date.year == day.year &&
          i.date.month == day.month &&
          i.date.day == day.day)
      .length;
}
