import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/metal_rates.dart';
import '../models/store_profile.dart';

/// Persists the store profile, daily rates and the logo image.
///
/// The logo is copied into the app's documents directory and only its
/// *file name* is stored, because the absolute container path on iOS can
/// change between app updates.
class SettingsService {
  static const _profileKey = 'store_profile_v1';
  static const _ratesKey = 'metal_rates_v1';
  static const _lastBackupKey = 'last_backup_ms_v1';

  Future<StoreProfile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null) return null;
    return StoreProfile.fromJson(raw);
  }

  Future<void> saveProfile(StoreProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, profile.toJson());
  }

  Future<MetalRates> loadRates() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_ratesKey);
    return raw == null ? const MetalRates() : MetalRates.fromJson(raw);
  }

  Future<void> saveRates(MetalRates rates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ratesKey, rates.toJson());
  }

  /// Copies [source] into app storage and returns the stored file name.
  Future<String> storeLogo(File source) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = p.extension(source.path).isEmpty ? '.png' : p.extension(source.path);
    final name = 'store_logo_${DateTime.now().millisecondsSinceEpoch}$ext';
    await source.copy(p.join(dir.path, name));
    return name;
  }

  Future<File?> resolveLogo(String? fileName) async {
    if (fileName == null || fileName.isEmpty) return null;
    final dir = await getApplicationDocumentsDirectory();
    final f = File(p.join(dir.path, fileName));
    return await f.exists() ? f : null;
  }

  Future<void> deleteLogo(String? fileName) async {
    final f = await resolveLogo(fileName);
    if (f != null) await f.delete();
  }

  /// Writes logo bytes from a backup under the original file name, so the
  /// restored profile's `logoPath` keeps pointing at the right file.
  Future<void> restoreLogo(String fileName, List<int> bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    await File(p.join(dir.path, fileName)).writeAsBytes(bytes, flush: true);
  }

  Future<DateTime?> loadLastBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_lastBackupKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> saveLastBackup(DateTime when) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastBackupKey, when.millisecondsSinceEpoch);
  }
}
