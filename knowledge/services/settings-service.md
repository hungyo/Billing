---
type: Service
title: Store Settings & Logo Service
description: SharedPreferences persistence for store profile, daily rates, last-backup timestamp, and app-local logo file storage.
resource: https://github.com/hungyo/Billing/blob/main/lib/services/settings_service.dart
tags: [settings, shared-preferences, storage, logo]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/services/settings_service.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Should old logo files be garbage-collected on startup if a previous delete failed?"
---

# Responsibilities

`SettingsService` persists store-level configuration in `SharedPreferences` (`store_profile_v1`, `metal_rates_v1`, `last_backup_ms_v1`) and manages the store logo image inside the app's documents directory. Only the logo's filename (not its absolute path) is saved in `StoreProfile`, because iOS container paths can change across app updates.

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `loadProfile()` / `saveProfile(profile)` | Reads or writes the JSON-encoded `StoreProfile`. |
| `loadRates()` / `saveRates(rates)` | Reads or writes daily `MetalRates`. |
| `storeLogo(source)` | Copies a picked image into app documents with a timestamped name and returns the filename. |
| `resolveLogo(fileName)` | Resolves a stored filename to a `File` if it exists on disk. |
| `deleteLogo(fileName)` | Deletes a previously stored logo file. |
| `restoreLogo(fileName, bytes)` | Writes logo bytes from a backup under the exact original filename. |
| `loadLastBackup()` / `saveLastBackup(when)` | Tracks when the user last created a backup. |

# Dependencies

- Serializes [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md) (`StoreProfile`, `MetalRates`).
- Used by [App State Provider](app-state.md), [Local Backup & Restore Service](backup-service.md), and [Customers & Settings UI](../modules/customers-and-settings-ui.md).
- External packages: `shared_preferences`, `path_provider`, `path`.
