---
type: Data Model
title: Invoice, Line Item & Payment Models
description: Domain models and pure GST/making-charge/exchange/round-off calculation engine for jewellery bills.
resource: https://github.com/hungyo/Billing/blob/main/lib/models/invoice.dart
tags: [data-model, invoice, gst, pricing, payments]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/models/invoice.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Is deducting old-metal exchange after GST (as a payment credit against the rounded invoice total) compliant for all target stores, or do some require pre-tax exchange adjustments?"
---

# Responsibilities

Defines the core billing entities (`Invoice`, `InvoiceItem`, `Payment`, `InvoiceTotals`, `MakingType`, `PaymentMode`) and the pure static `Invoice.calculate(...)` pricing engine used both for live UI previews and persisted invoices.

# Schema

## `InvoiceItem`
| Field | Type | Notes |
| --- | --- | --- |
| `description` | `String` | Item name (e.g. Gold necklace). |
| `hsn` | `String` | HSN code, defaults to `7113`. |
| `metal` | `String` | Metal & purity (see `MetalTypes`). |
| `huid` | `String` | Optional BIS Hallmark Unique ID. |
| `pieces` | `int` | Quantity, defaults to `1`. |
| `grossWeight` / `netWeight` | `double` | Weight in grams; `metalValue = netWeight * ratePerGram`. |
| `ratePerGram` | `double` | Metal rate per gram in INR. |
| `makingType` / `makingValue` | `MakingType` / `double` | `% of metal value`, `Per gram`, or `Flat amount`. |
| `stoneCharges` | `double` | Additional stone/other charges in INR. |

## `Invoice`
| Field | Type | Notes |
| --- | --- | --- |
| `id` / `number` / `date` | `String` / `String` / `DateTime` | UUID, sequential GST number, billing timestamp. |
| `customer` | `Customer` | Embedded snapshot at billing time. |
| `items` | `List<InvoiceItem>` | Line items on the bill. |
| `discount` | `double` | Flat pre-GST discount, clamped to `[0, subtotal]`. |
| `gstRate` / `interState` | `double` / `bool` | Total GST % (default 3%); `interState` selects IGST vs equal CGST + SGST. |
| `exchangeDescription` / `exchangeWeight` / `exchangeRate` | `String` / `double` / `double` | Old-metal exchange credit (`weight * rate`), deducted after GST. |
| `payments` | `List<Payment>` | Recorded payments (`cash`, `upi`, `card`, `bank`, `cheque`). |
| `notes` / `cancelled` | `String` / `bool` | Printed notes; `cancelled` excludes invoice from sales totals without deleting it. |

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `Invoice.calculate(...)` | Pure pricing function computing `InvoiceTotals` (subtotal, taxable, CGST/SGST/IGST, rupee round-off, net payable, balance). |
| `InvoiceItem.metalValue` / `makingCharges` / `amount` | Computed line-item figures rounded to 2 decimal places (`round2`). |
| `Invoice.toJson()` / `Invoice.fromJson(s)` | JSON serialization used by [Local SQLite Database Service](../services/database-service.md). |

# Dependencies

- Embeds `Customer` from [Store Profile, Customer & Metal Rates Models](store-and-customer-models.md).
- Consumed by [App State Provider](../services/app-state.md), [Local SQLite Database Service](../services/database-service.md), [GST Tax Invoice PDF Service](../services/pdf-service.md), [Invoice Sharing Service](../services/share-service.md), and [Billing & Navigation UI](../modules/billing-ui.md).
