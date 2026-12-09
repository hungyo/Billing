import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/painting.dart' show Rect;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/metal_rates.dart';
import '../models/store_profile.dart';
import 'database_service.dart';
import 'settings_service.dart';

class BackupException implements Exception {
  final String message;
  BackupException(this.message);

  @override
  String toString() => message;
}

/// Everything inside a backup, after it has been read and checked.
class BackupContents {
  final DateTime createdAt;
  final Uint8List database;
  final StoreProfile profile;
  final MetalRates rates;
  final String? logoFileName;
  final Uint8List? logoBytes;

  const BackupContents({
    required this.createdAt,
    required this.database,
    required this.profile,
    required this.rates,
    this.logoFileName,
    this.logoBytes,
  });
}

/// The backup file format: a zip containing
///   manifest.json        - format id and version
///   jewel_billing.db     - the SQLite database (invoices, customers)
///   store_profile.json   - store settings, including invoice counter
///   metal_rates.json     - today's rates
///   logo/{file name}     - the store logo, if one is set
///
/// Kept free of file-system access so it can be unit tested.
class BackupArchive {
  BackupArchive._();

  static const format = 'jewel_billing_backup';
  static const version = 1;

  static const _manifest = 'manifest.json';
  static const _dbName = 'jewel_billing.db';
  static const _profileName = 'store_profile.json';
  static const _ratesName = 'metal_rates.json';
  static const logoPrefix = 'logo/';

  static Uint8List encode({
    required DateTime createdAt,
    required Uint8List database,
    required StoreProfile profile,
    required MetalRates rates,
    Uint8List? logoBytes,
  }) {
    final archive = Archive()
      ..addFile(ArchiveFile.string(
          _manifest,
          jsonEncode({
            'format': format,
            'version': version,
            'createdAt': createdAt.toIso8601String(),
            'brandName': profile.brandName,
          })))
      ..addFile(ArchiveFile.bytes(_dbName, database))
      ..addFile(ArchiveFile.string(_profileName, profile.toJson()))
      ..addFile(ArchiveFile.string(_ratesName, rates.toJson()));
    if (profile.logoPath != null && logoBytes != null) {
      archive.addFile(
          ArchiveFile.bytes('$logoPrefix${profile.logoPath}', logoBytes));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static BackupContents decode(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw BackupException('This file is not a Jewel Billing backup.');
    }

    final Map<String, dynamic> manifest;
    try {
      manifest = jsonDecode(_text(archive, _manifest)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupException('This file is not a Jewel Billing backup.');
    }
    if (manifest['format'] != format) {
      throw BackupException('This file is not a Jewel Billing backup.');
    }
    final v = (manifest['version'] as num?)?.toInt() ?? 0;
    if (v < 1 || v > version) {
      throw BackupException(
          'This backup was made by a newer version of the app. Update the app and try again.');
    }

    final StoreProfile profile;
    final MetalRates rates;
    try {
      profile = StoreProfile.fromJson(_text(archive, _profileName));
      rates = MetalRates.fromJson(_text(archive, _ratesName));
    } catch (_) {
      throw BackupException('The backup is damaged (settings are unreadable).');
    }

    final dbFile = archive.findFile(_dbName);
    if (dbFile == null) {
      throw BackupException('The backup is damaged (database is missing).');
    }

    // Keep the logo only if the profile refers to it and it is present.
    Uint8List? logo;
    String? logoName;
    if (profile.logoPath != null) {
      final logoFile = archive.findFile('$logoPrefix${profile.logoPath}');
      if (logoFile != null) {
        logo = logoFile.content;
        logoName = profile.logoPath;
      }
    }

    return BackupContents(
      createdAt: DateTime.tryParse(manifest['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      database: dbFile.content,
      profile: logo == null ? profile.copyWith(clearLogo: true) : profile,
      rates: rates,
      logoFileName: logoName,
      logoBytes: logo,
    );
  }

  static String _text(Archive archive, String name) {
    final f = archive.findFile(name);
    if (f == null) throw FormatException('missing $name');
    return utf8.decode(f.content);
  }
}

/// Creates and restores full-device backups. Nothing is uploaded: the backup
/// is a file the user saves or shares wherever they like.
class BackupService {
  BackupService({required this.database, required this.settings});

  final DatabaseService database;
  final SettingsService settings;

  /// Builds a backup file in the temp folder and returns it.
  Future<File> createBackup() async {
    final profile = await settings.loadProfile();
    if (profile == null) {
      throw BackupException('Set up the store before making a backup.');
    }
    final rates = await settings.loadRates();
    final logo = await settings.resolveLogo(profile.logoPath);
    final dbBytes = await database.snapshotBytes();

    final now = DateTime.now();
    final bytes = BackupArchive.encode(
      createdAt: now,
      database: dbBytes,
      profile: profile,
      rates: rates,
      logoBytes: logo == null ? null : await logo.readAsBytes(),
    );

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, backupFileName(now)));
    await file.writeAsBytes(bytes, flush: true);
    await settings.saveLastBackup(now);
    return file;
  }

  static String backupFileName(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'jewel_billing_backup_${t.year}-${two(t.month)}-${two(t.day)}_'
        '${two(t.hour)}${two(t.minute)}.zip';
  }

  Future<void> shareBackup(File file, {Rect? origin}) async {
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/zip')],
      fileNameOverrides: [p.basename(file.path)],
      subject: 'Jewel Billing backup',
      sharePositionOrigin: origin,
    ));
  }

  /// Reads and validates a backup file without changing anything on the device.
  Future<BackupContents> readBackup(String path) async {
    final bytes = await File(path).readAsBytes();
    return BackupArchive.decode(bytes);
  }

  /// Replaces all data on the device with [backup].
  ///
  /// The database is written to a temp file and opened first, so a broken
  /// database never replaces the working one.
  Future<void> restore(BackupContents backup) async {
    final dbPath = await database.filePath;
    final tempDb = File('$dbPath.restore');
    await tempDb.writeAsBytes(backup.database, flush: true);
    try {
      await DatabaseService.verify(tempDb.path);
    } catch (_) {
      await tempDb.delete();
      throw BackupException('The database in this backup is damaged.');
    }

    final previous = await settings.loadProfile();

    await database.close();
    final journal = File('$dbPath-journal');
    if (await journal.exists()) await journal.delete();
    await tempDb.rename(dbPath);

    if (backup.logoFileName != null && backup.logoBytes != null) {
      await settings.restoreLogo(backup.logoFileName!, backup.logoBytes!);
    }
    if (previous?.logoPath != null &&
        previous!.logoPath != backup.profile.logoPath) {
      await settings.deleteLogo(previous.logoPath);
    }

    await settings.saveProfile(backup.profile);
    await settings.saveRates(backup.rates);
  }
}
