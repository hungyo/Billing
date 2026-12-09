import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/customer.dart';
import '../models/invoice.dart';

/// Local SQLite storage. Works offline on both Android and iOS; every store's
/// data stays on its own device.
class DatabaseService {
  static const fileName = 'jewel_billing.db';

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<String> get filePath async =>
      p.join(await getDatabasesPath(), fileName);

  Future<Database> _open() async => openDatabase(
        await filePath,
        version: 1,
        onCreate: (db, v) async {
          await db.execute('''
          CREATE TABLE customers (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            phone TEXT,
            json TEXT NOT NULL
          )''');
          await db.execute('''
          CREATE TABLE invoices (
            id TEXT PRIMARY KEY,
            number TEXT NOT NULL UNIQUE,
            date_ms INTEGER NOT NULL,
            customer_name TEXT NOT NULL,
            total REAL NOT NULL,
            balance REAL NOT NULL,
            cancelled INTEGER NOT NULL DEFAULT 0,
            json TEXT NOT NULL
          )''');
          await db.execute('CREATE INDEX idx_invoices_date ON invoices(date_ms)');
        },
      );

  /// Closes the connection. The next query reopens it.
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  /// Opens the file at [path] read-only and checks it has this app's tables.
  /// Throws if it cannot be opened or is not a valid database.
  static Future<void> verify(String path) async {
    final d = await openDatabase(path, readOnly: true);
    try {
      final rows = await d.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name IN ('customers', 'invoices')");
      if (rows.length != 2) {
        throw const FormatException('Not a Jewel Billing database');
      }
    } finally {
      await d.close();
    }
  }

  /// Returns the complete database file as bytes, for backup.
  /// The connection is closed first so the file on disk is up to date.
  Future<Uint8List> snapshotBytes() async {
    await db; // make sure the file exists
    await close();
    return File(await filePath).readAsBytes();
  }

  // ---- Customers ----

  Future<List<Customer>> customers() async {
    final rows =
        await (await db).query('customers', orderBy: 'name COLLATE NOCASE');
    return rows
        .map((r) => Customer.fromMap(
            jsonDecode(r['json'] as String) as Map<String, dynamic>))
        .toList();
  }

  Future<void> upsertCustomer(Customer c) async {
    await (await db).insert(
      'customers',
      {
        'id': c.id,
        'name': c.name,
        'phone': c.phone,
        'json': jsonEncode(c.toMap()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCustomer(String id) async {
    await (await db).delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Invoices ----

  Future<List<Invoice>> invoices() async {
    final rows = await (await db).query('invoices', orderBy: 'date_ms DESC');
    return rows.map((r) => Invoice.fromJson(r['json'] as String)).toList();
  }

  Future<void> upsertInvoice(Invoice inv) async {
    final t = inv.totals;
    await (await db).insert(
      'invoices',
      {
        'id': inv.id,
        'number': inv.number,
        'date_ms': inv.date.millisecondsSinceEpoch,
        'customer_name': inv.customer.name,
        'total': t.netPayable,
        'balance': t.balance,
        'cancelled': inv.cancelled ? 1 : 0,
        'json': inv.toJson(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
