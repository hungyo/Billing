---
type: Module
title: Billing & Navigation UI
description: Screens and widgets for first-run setup, dashboard, invoice creation, line-item editing, invoice detail, and daily rates.
resource: https://github.com/hungyo/Billing/blob/main/lib/screens/home_screen.dart
tags: [ui, flutter, billing, navigation, screens]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/screens/home_screen.dart
  - lib/screens/setup_screen.dart
  - lib/screens/dashboard_screen.dart
  - lib/screens/invoices_screen.dart
  - lib/screens/invoice_form_screen.dart
  - lib/screens/item_form_screen.dart
  - lib/screens/invoice_detail_screen.dart
  - lib/screens/rates_screen.dart
  - lib/widgets/invoice_tile.dart
  - lib/widgets/share_invoice_sheet.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Should draft invoices be persisted locally if the user backs out of `InvoiceFormScreen` mid-bill?"
---

# Responsibilities

This module implements the primary user-facing billing flows: first-run store onboarding (`SetupScreen`), bottom-navigation shell (`HomeScreen`), sales/rates overview (`DashboardScreen`), searchable invoice history (`InvoicesScreen`), full invoice builder (`InvoiceFormScreen`) with line-item editor (`ItemFormScreen`), invoice detail/print/payment/cancel view (`InvoiceDetailScreen`), daily metal rates editor (`RatesScreen`), and the share bottom sheet (`ShareInvoiceSheet`).

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `SetupScreen` | First-run onboarding screen wrapping `StoreProfileForm` until a store profile is saved. |
| `HomeScreen` | 4-tab `NavigationBar` shell (Home, Invoices, Customers, Settings) with a "New bill" FAB. |
| `DashboardScreen` | Shows store branding, today's/monthly sales, outstanding balance, today's rates, and recent invoices. |
| `InvoicesScreen` | Searchable list of invoices with a "Balance due" filter chip. |
| `InvoiceFormScreen` | Interactive bill creator with live GST/exchange/balance preview before generating an invoice. |
| `ItemFormScreen` | Add/edit screen for a single jewellery `InvoiceItem`, pre-filling rate per gram from `AppState.rates`. |
| `InvoiceDetailScreen` | Displays a saved invoice, supports printing (`Printing.layoutPdf`), sharing, adding payments, and cancelling. |
| `RatesScreen` | Editor for daily per-gram rates across rated metal types. |
| `showShareInvoiceSheet(context, invoice)` | Opens `ShareInvoiceSheet` offering WhatsApp, Email, and Other apps. |
| `InvoiceTile` | Reusable list tile showing customer name, invoice number/date, net payable, and payment/cancelled status. |

# Dependencies

- Reads and mutates state via [App State Provider](../services/app-state.md).
- Prints PDFs via [GST Tax Invoice PDF Service](../services/pdf-service.md) and shares via [Invoice Sharing Service](../services/share-service.md).
- Reuses `StoreProfileForm` and `CustomersScreen` (pick mode) from [Customers & Settings UI](customers-and-settings-ui.md).
- Uses [Invoice, Line Item & Payment Models](../data/invoice-model.md), [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md), and [GST Validation & Indian Formatting](gst-and-formatting.md).
- External packages: `provider`, `printing`.
