import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_billing/models/customer.dart';
import 'package:jewel_billing/models/invoice.dart';
import 'package:jewel_billing/models/metal_rates.dart';
import 'package:jewel_billing/models/store_profile.dart';
import 'package:jewel_billing/services/backup_service.dart';
import 'package:jewel_billing/services/share_service.dart';

const _store = StoreProfile(
  brandName: 'Test Jewellers',
  gstin: '27AAPFU0939F1ZV',
  addressLine: '1 Market Road',
  city: 'Pune',
  state: 'Maharashtra',
  pincode: '411001',
  phone: '9876543210',
  upiId: 'shop@upi',
  logoPath: 'store_logo_1.png',
);

final _db = Uint8List.fromList(List.generate(64, (i) => i));
final _logo = Uint8List.fromList([137, 80, 78, 71]);

Uint8List _backup({StoreProfile? profile, Uint8List? logo}) =>
    BackupArchive.encode(
      createdAt: DateTime(2026, 11, 30, 10, 15),
      database: _db,
      profile: profile ?? _store,
      rates: const MetalRates(perGram: {MetalTypes.gold22: 6000}),
      logoBytes: logo,
    );

Uint8List _zip(Map<String, String> files) {
  final archive = Archive();
  files.forEach((name, text) => archive.addFile(ArchiveFile.string(name, text)));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Invoice _invoice({double paid = 0}) => Invoice(
      id: '1',
      number: 'INV/2026-27/0007',
      date: DateTime(2026, 11, 30),
      customer: Customer(
          id: 'c1',
          name: 'Asha',
          email: 'asha@example.com',
          createdAt: DateTime(2026, 1, 1)),
      items: const [
        InvoiceItem(
            description: 'Gold ring',
            metal: MetalTypes.gold22,
            netWeight: 10,
            ratePerGram: 6000,
            makingValue: 10),
      ],
      payments: paid > 0
          ? [Payment(mode: PaymentMode.cash, amount: paid, date: DateTime(2026, 11, 30))]
          : const [],
    );

void main() {
  group('Backup archive', () {
    test('round trip keeps database, settings, rates and logo', () {
      final back = BackupArchive.decode(_backup(logo: _logo));

      expect(back.database, _db);
      expect(back.profile.brandName, 'Test Jewellers');
      expect(back.profile.gstin, '27AAPFU0939F1ZV');
      expect(back.profile.upiId, 'shop@upi');
      expect(back.rates.rateFor(MetalTypes.gold22), 6000);
      expect(back.logoFileName, 'store_logo_1.png');
      expect(back.logoBytes, _logo);
      expect(back.createdAt, DateTime(2026, 11, 30, 10, 15));
    });

    test('profile without a logo file is restored without one', () {
      final back = BackupArchive.decode(_backup());
      expect(back.logoBytes, isNull);
      expect(back.logoFileName, isNull);
      expect(back.profile.logoPath, isNull);
    });

    test('rejects files that are not zips', () {
      expect(
        () => BackupArchive.decode(Uint8List.fromList([1, 2, 3, 4])),
        throwsA(isA<BackupException>()),
      );
    });

    test('rejects a zip that is not a billing backup', () {
      final bytes = _zip({'manifest.json': '{"format":"something_else"}'});
      expect(() => BackupArchive.decode(bytes), throwsA(isA<BackupException>()));
    });

    test('rejects a backup from a newer app version', () {
      final bytes = _zip({
        'manifest.json':
            '{"format":"${BackupArchive.format}","version":99}',
        'jewel_billing.db': 'x',
        'store_profile.json': _store.toJson(),
        'metal_rates.json': const MetalRates().toJson(),
      });
      expect(() => BackupArchive.decode(bytes), throwsA(isA<BackupException>()));
    });

    test('rejects a backup with no database', () {
      final bytes = _zip({
        'manifest.json':
            '{"format":"${BackupArchive.format}","version":1}',
        'store_profile.json': _store.toJson(),
        'metal_rates.json': const MetalRates().toJson(),
      });
      expect(() => BackupArchive.decode(bytes), throwsA(isA<BackupException>()));
    });

    test('backup file names are sortable and carry the date', () {
      expect(BackupService.backupFileName(DateTime(2026, 3, 5, 7, 9)),
          'jewel_billing_backup_2026-03-05_0709.zip');
    });
  });

  group('Invoice sharing', () {
    test('message includes number, total and balance when unpaid', () {
      final msg = ShareService.invoiceMessage(_invoice(), _store);
      expect(msg, contains('invoice INV/2026-27/0007'));
      expect(msg, contains('Dear Asha,'));
      expect(msg, contains('Balance due:'));
      expect(msg, contains('UPI: shop@upi'));
    });

    test('message omits balance line when fully paid', () {
      final inv = _invoice();
      final paid = _invoice(paid: inv.totals.netPayable);
      final msg = ShareService.invoiceMessage(paid, _store);
      expect(msg, isNot(contains('Balance due')));
    });

    test('file name is safe for sharing', () {
      expect(ShareService.invoiceFileName(_invoice()),
          'INV-2026-27-0007.pdf');
    });
  });

  group('Customer email', () {
    test('survives a map round trip', () {
      final c = Customer(
          id: 'c1',
          name: 'Asha',
          email: 'asha@example.com',
          createdAt: DateTime(2026, 1, 1));
      final back = Customer.fromMap(jsonDecode(jsonEncode(c.toMap())) as Map<String, dynamic>);
      expect(back.email, 'asha@example.com');
    });

    test('older records without email load as empty', () {
      final c = Customer.fromMap({'id': 'c1', 'name': 'Old'});
      expect(c.email, '');
    });
  });
}
