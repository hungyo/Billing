import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/backup_service.dart';
import '../services/settings_service.dart';
import '../utils/formatters.dart';

/// Makes a backup file of everything on this phone, or restores one.
/// Nothing is uploaded; the user chooses where the file goes.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;
  DateTime? _lastBackup;

  @override
  void initState() {
    super.initState();
    SettingsService().loadLastBackup().then((t) {
      if (mounted) setState(() => _lastBackup = t);
    });
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Rect? _origin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _createBackup() async {
    final service = context.read<AppState>().backup;
    final origin = _origin();
    setState(() => _busy = true);
    try {
      final file = await service.createBackup();
      await service.shareBackup(file, origin: origin);
      if (mounted) {
        setState(() => _lastBackup = DateTime.now());
      }
    } on BackupException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Could not create the backup: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
    );
    final path = picked?.files.single.path;
    if (path == null) return;

    setState(() => _busy = true);
    try {
      // Read and check the file first. Nothing on the phone changes yet.
      final backup = await app.backup.readBackup(path);
      if (!mounted) return;
      setState(() => _busy = false);

      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Restore this backup?'),
          content: Text(
            'Backup for "${backup.profile.brandName}" made on '
            '${Fmt.dateTime(backup.createdAt)}.\n\n'
            'All invoices, customers, store settings and rates on this phone '
            'will be replaced with the backup. This cannot be undone.',
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Replace and restore')),
          ],
        ),
      );
      if (ok != true) return;

      setState(() => _busy = true);
      await app.backup.restore(backup);
      await app.reload();
      navigator.popUntil((r) => r.isFirst);
      messenger.showSnackBar(const SnackBar(
          content: Text('Backup restored. Your data is back.')));
    } on BackupException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Could not restore the backup: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & restore')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('What is included',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text(
                      'Invoices, customers, payments, store details, GST '
                      'settings, logo, today\'s rates and the next invoice '
                      'number.'),
                  const SizedBox(height: 12),
                  const Text(
                      'A backup is one .zip file. Save it somewhere safe, '
                      'such as Google Drive, iCloud Drive, a USB drive or your '
                      'own email. The app does not upload it anywhere.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Last backup'),
              subtitle: Text(_lastBackup == null
                  ? 'Never. Make a backup now.'
                  : Fmt.dateTime(_lastBackup!)),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy ? null : _createBackup,
            icon: const Icon(Icons.backup_outlined),
            label: const Text('Create backup and save'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restoreBackup,
            icon: const Icon(Icons.restore),
            label: const Text('Restore from backup file'),
          ),
          if (_busy) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
          const SizedBox(height: 16),
          Text(
            'Restoring replaces the data on this phone. Make a backup first '
            'if you need the current data.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
