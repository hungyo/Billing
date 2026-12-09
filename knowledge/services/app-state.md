---
type: Service
title: App State Provider
description: Central ChangeNotifier coordinating store profile, daily metal rates, customers, invoices, and dashboard metrics.
resource: https://github.com/hungyo/Billing/blob/main/lib/providers/app_state.dart
tags: [state, provider, invoicing, dashboard]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/providers/app_state.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Should `nextInvoiceNumber` reset automatically to 1 on April 1 (new financial year), or remain manually reset by the store in Settings?"
  - "If `createInvoice` succeeds in SQLite but `saveProfile` fails to increment `nextInvoiceNumber`, what recovery behavior is expected?"
---

# Responsibilities

`AppState` is the single `ChangeNotifier` backing the entire UI. It loads the store profile, logo file, daily metal rates, customers, and invoices on startup, exposes write operations that keep in-memory lists synchronized with local storage, and computes dashboard aggregates (daily sales, monthly sales, and total outstanding balance) over non-cancelled invoices.

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `load()` | Initial boot loader; calls `reload()`, clears `loading`, and notifies listeners. |
| `reload()` | Re-reads profile, logo, rates, customers, and invoices from disk (used after backup restore). |
| `saveProfile(updated, {newLogo, removeLogo})` | Persists store profile changes and manages logo file replacement or deletion. |
| `saveRates(perGram)` | Updates daily metal rates per gram with a current timestamp. |
| `newCustomer({name, phone, email, address, state, gstin})` | Constructs a new `Customer` with a UUID v4 identifier. |
| `saveCustomer(c)` | Upserts a customer in SQLite and keeps the in-memory list sorted alphabetically. |
| `deleteCustomer(id)` | Deletes a customer record without affecting historical invoice snapshots. |
| `peekNextInvoiceNumber([on])` | Formats the next invoice number as `<PREFIX>/<FY>/<0001>`. |
| `createInvoice(...)` | Persists a new invoice, prepends it to the list, and increments `nextInvoiceNumber`. |
| `addPayment(inv, payment)` | Appends a payment to an invoice and persists the updated record. |
| `cancelInvoice(inv)` | Marks an invoice `cancelled: true` so sequential GST numbering is preserved. |
| `salesOn(day)` / `salesInMonth(day)` / `totalOutstanding` | Dashboard aggregates excluding cancelled invoices. |

# Dependencies

- Reads from and writes to [Local SQLite Database Service](database-service.md) for customers and invoices.
- Reads from and writes to [Store Settings & Logo Service](settings-service.md) for profile, rates, and logo files.
- Instantiates and exposes [Local Backup & Restore Service](backup-service.md) via `backup`.
- Uses [Invoice, Line Item & Payment Models](../data/invoice-model.md), [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md), and [GST Validation & Indian Formatting](../modules/gst-and-formatting.md).
- External packages: `flutter/foundation`, `uuid`.
