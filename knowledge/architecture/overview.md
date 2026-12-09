---
type: Reference
title: Jewel Billing Architecture Overview
description: System overview of the offline-first Flutter jewellery billing app for Android and iOS.
resource: https://github.com/hungyo/Billing/blob/main/lib/main.dart
tags: [architecture, flutter, offline-first, gst, billing]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/main.dart
  - pubspec.yaml
generated_by: catalogify/0.10.1
open_questions:
  - "Will the app remain strictly single-device offline, or is multi-device sync planned for larger jewellery stores?"
  - "Should the app support multiple GST rates per invoice (e.g. mixed jewellery and non-jewellery items) in future versions?"
---

# Purpose

**Jewel Billing** is a generic, offline-first Flutter billing application designed to be installable across any Indian jewellery store on both Android and iOS. On first launch, each store configures its own brand name, logo, GSTIN, PAN, BIS hallmark registration, address, invoice numbering, and bank/UPI details; all billing, PDF generation, and data storage happen locally on the device with no cloud backend.

# High-Level Architecture

The application follows a layered Provider-based architecture:

1. **Entry point (`lib/main.dart`)**: Initializes `ChangeNotifierProvider<AppState>` and routes to either `SetupScreen` (first run, when no store profile exists) or `HomeScreen` (normal operation).
2. **State coordination**: [App State Provider](../services/app-state.md) holds in-memory lists of customers and invoices, the active store profile, logo file, and daily metal rates, and delegates persistence to the storage services.
3. **Persistence & I/O services**:
   - [Local SQLite Database Service](../services/database-service.md) stores customers and invoices in `jewel_billing.db`.
   - [Store Settings & Logo Service](../services/settings-service.md) stores the store profile, daily metal rates, last-backup timestamp, and logo image in `SharedPreferences` and app documents storage.
   - [GST Tax Invoice PDF Service](../services/pdf-service.md) renders A4 GST tax invoices.
   - [Invoice Sharing Service](../services/share-service.md) dispatches PDFs via the system share sheet (WhatsApp and other apps) or native email composer.
   - [Local Backup & Restore Service](../services/backup-service.md) packages all local data into a portable `.zip` archive and restores it safely.
4. **Domain models & utilities**:
   - [Invoice, Line Item & Payment Models](../data/invoice-model.md) encapsulate jewellery-specific pricing (gross/net weight, making charges, stone charges, old-metal exchange) and GST math (CGST/SGST vs IGST, rupee rounding).
   - [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md) define store identity, customer records, and daily rates.
   - [GST Validation & Indian Formatting](../modules/gst-and-formatting.md) provides GSTIN checksum validation, Indian state codes, currency/weight formatters, financial-year calculation, and Indian amount-in-words.
5. **UI layer**:
   - [Billing & Navigation UI](../modules/billing-ui.md) implements setup, dashboard, invoice creation, line-item editing, invoice detail, and daily rates.
   - [Customers & Settings UI](../modules/customers-and-settings-ui.md) implements customer management, store profile editing, and backup/restore.
6. **Platform configuration**: [Android & iOS Platform Configuration](../operations/platform-configuration.md) configures permissions, intent queries, and dependency overrides.

# Key Design Invariants

- **Sequential GST numbering**: Invoices are never deleted; they are marked `cancelled: true` so the financial-year sequence (`<PREFIX>/<FY>/<0001>`) has no gaps.
- **Customer snapshots**: Each invoice embeds a snapshot of the `Customer` at billing time, so editing or deleting a customer later does not mutate historical tax invoices.
- **No cloud sync**: Backup and restore are strictly file-based (`.zip`) under user control.
