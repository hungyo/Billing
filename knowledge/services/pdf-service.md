---
type: Service
title: GST Tax Invoice PDF Service
description: Generates A4 GST tax invoice PDFs with store branding, itemized weights/making charges, tax breakdown, and amount in words.
resource: https://github.com/hungyo/Billing/blob/main/lib/services/pdf_service.dart
tags: [pdf, invoice, gst, printing]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/services/pdf_service.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Should a bundled Unicode TrueType font (e.g. Noto Sans) be added so the ₹ symbol and regional Indian scripts render in PDFs?"
---

# Responsibilities

`PdfService` builds a printable A4 GST tax invoice as raw PDF bytes (`Uint8List`). Each PDF includes the store logo, brand name, address, GSTIN, PAN, BIS hallmark registration, customer details, place of supply, itemized jewellery table (HSN, gross/net weight, rate/g, making charges, HUID, stone charges), CGST/SGST or IGST breakdown, old-metal exchange credit, payment history, amount in Indian words, bank/UPI details, terms, and signatory block. Because built-in PDF Helvetica fonts lack the rupee glyph, amounts are formatted as plain Indian-grouped numbers under an `Amount (Rs.)` header.

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `buildInvoice({invoice, store, logo})` | Static method returning the rendered A4 PDF document as `Future<Uint8List>`. |

# Dependencies

- Reads [Invoice, Line Item & Payment Models](../data/invoice-model.md) (`Invoice`) and [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md) (`StoreProfile`).
- Formats numbers, dates, weights, and words via [GST Validation & Indian Formatting](../modules/gst-and-formatting.md).
- Called by [Invoice Sharing Service](share-service.md) and [Billing & Navigation UI](../modules/billing-ui.md) (`InvoiceDetailScreen` for printing).
- External packages: `pdf`.
