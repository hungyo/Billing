---
type: Service
title: Invoice Sharing Service
description: Shares invoice PDFs and summary messages via the system share sheet (WhatsApp/other apps) and native email composer.
resource: https://github.com/hungyo/Billing/blob/main/lib/services/share-service.dart
tags: [sharing, whatsapp, email, pdf]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/services/share_service.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Should temporary PDF files written to `getTemporaryDirectory()` be cleaned up after sharing, or left to OS cache eviction?"
---

# Responsibilities

`ShareService` renders an invoice PDF to a temporary file and dispatches it alongside a plain-text summary (customer greeting, invoice number/date, total, any balance due, and store UPI ID). WhatsApp and other messaging apps are reached via the OS share sheet (`SharePlus`), because WhatsApp does not support opening a specific phone number with a PDF attachment without the WhatsApp Business API. Email uses `FlutterEmailSender` to pre-fill the customer's email address and attach the PDF, falling back to the OS share sheet if no mail client is configured.

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `invoiceFileName(inv)` | Produces a filesystem-safe PDF filename by replacing `/` with `-`. |
| `invoiceSubject(inv, store)` | Builds the email subject / share title (`Invoice <number> from <brand>`). |
| `invoiceMessage(inv, store)` | Builds the plain-text message body, omitting the balance line when fully paid. |
| `shareInvoice(inv, store, {logo, origin})` | Writes the PDF and opens the system share sheet (WhatsApp, Files, Drive, etc.). |
| `emailInvoice(inv, store, {logo, origin})` | Opens the native email composer with PDF attached; returns `false` if it fell back to the share sheet. |

# Dependencies

- Generates PDFs via [GST Tax Invoice PDF Service](pdf-service.md).
- Reads [Invoice, Line Item & Payment Models](../data/invoice-model.md) and [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md).
- Formats dates and currency via [GST Validation & Indian Formatting](../modules/gst-and-formatting.md).
- Invoked by [Billing & Navigation UI](../modules/billing-ui.md) (`ShareInvoiceSheet`).
- External packages: `share_plus`, `flutter_email_sender`, `path_provider`, `path`.
