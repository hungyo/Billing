---
type: Service
title: Local Backup & Restore Service
description: Creates and restores self-contained `.zip` backups of the SQLite database, store profile, rates, and logo with no cloud sync.
resource: https://github.com/hungyo/Billing/blob/main/lib/services/backup_service.dart
tags: [backup, restore, zip, offline, sqlite]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/services/backup_service.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Should backups support optional password/encryption given they contain customer PII and GST records?"
  - "Is a pre-restore automatic safety snapshot needed in case a user restores the wrong file?"
---

# Responsibilities

`BackupService` and `BackupArchive` implement full-device local backup and restore with no cloud backend. `BackupArchive` is a pure in-memory encoder/decoder for the `.zip` format (`manifest.json`, `jewel_billing.db`, `store_profile.json`, `metal_rates.json`, and optional `logo/{fileName}`). `BackupService` coordinates snapshotting the SQLite database, writing the `.zip` to temp storage, sharing it via the OS share sheet, and safely restoring a user-picked `.zip` by validating the archive and opening the extracted database read-only (`DatabaseService.verify`) before replacing the live database file.

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `BackupArchive.encode(...)` | Pure zip encoder producing a versioned `jewel_billing_backup` archive. |
| `BackupArchive.decode(bytes)` | Pure zip decoder and validator returning `BackupContents` or throwing `BackupException`. |
| `BackupService.createBackup()` | Snapshots DB, settings, rates, and logo into a timestamped `.zip` and records `lastBackup`. |
| `BackupService.backupFileName(t)` | Generates sortable filenames (`jewel_billing_backup_YYYY-MM-DD_HHMM.zip`). |
| `BackupService.shareBackup(file, {origin})` | Shares the backup `.zip` via the system share sheet. |
| `BackupService.readBackup(path)` | Reads and validates a backup file without mutating device state. |
| `BackupService.restore(backup)` | Verifies the DB in a temp file, swaps it atomically into place, and restores logo/profile/rates. |

# Dependencies

- Snapshots, verifies, and closes [Local SQLite Database Service](database-service.md).
- Reads and restores profile, rates, logo, and last-backup timestamp via [Store Settings & Logo Service](settings-service.md).
- Uses [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md).
- Exposed through [App State Provider](app-state.md) and driven by [Customers & Settings UI](../modules/customers-and-settings-ui.md) (`BackupScreen`).
- External packages: `archive`, `share_plus`, `path_provider`, `path`.
