---
type: Module
title: Customers & Settings UI
description: Screens and reusable forms for managing customer records, store profile, and local backup/restore.
resource: https://github.com/hungyo/Billing/blob/main/lib/screens/settings_screen.dart
tags: [ui, flutter, customers, settings, backup]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/screens/customers_screen.dart
  - lib/screens/customer_form_screen.dart
  - lib/screens/settings_screen.dart
  - lib/screens/backup_screen.dart
  - lib/widgets/store_profile_form.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Should `StoreProfileForm` allow cropping/resizing the uploaded logo interactively before saving?"
---

# Responsibilities

This module owns customer directory management, store profile configuration, and local backup/restore UI. `StoreProfileForm` is shared between first-run onboarding (`SetupScreen`) and `SettingsScreen` so brand name, logo upload, GSTIN (auto-filling state and PAN), address, invoice numbering, and bank/UPI details are validated consistently in both places. `CustomersScreen` doubles as a standalone tab and a customer picker (`pickMode: true`) for `InvoiceFormScreen`.

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `StoreProfileForm` | Validated form collecting brand, logo (`ImagePicker`), GSTIN/PAN/BIS, address, invoice settings, bank/UPI, and terms. |
| `StoreProfileResult` | Return payload carrying the `StoreProfile` plus optional `newLogo` or `removeLogo` flag. |
| `CustomersScreen` | Searchable customer directory; returns the selected `Customer` when `pickMode` is true. |
| `CustomerFormScreen` | Add/edit/delete screen for a `Customer` including mobile (WhatsApp), email, state, and optional B2B GSTIN. |
| `SettingsScreen` | Hub linking to store profile editing, backup/restore, daily rates, and next invoice number preview. |
| `BackupScreen` | Creates and shares `.zip` backups, picks `.zip` files via `FilePicker`, confirms overwrite, and reloads `AppState`. |

# Dependencies

- Reads and mutates state via [App State Provider](../services/app-state.md).
- Invokes [Local Backup & Restore Service](../services/backup-service.md) and reads last-backup time from [Store Settings & Logo Service](../services/settings-service.md).
- Validates inputs and formats dates via [GST Validation & Indian Formatting](gst-and-formatting.md).
- Uses [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md) and links to `RatesScreen` in [Billing & Navigation UI](billing-ui.md).
- External packages: `provider`, `image_picker`, `file_picker`.
