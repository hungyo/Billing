---
type: Data Model
title: Store Profile, Customer & Metal Rates Models
description: Core data models for store branding/tax configuration, customer records, and daily metal rates per gram.
resource: https://github.com/hungyo/Billing/blob/main/lib/models/store_profile.dart
tags: [data-model, store-profile, customer, metal-rates]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/models/store_profile.dart
  - lib/models/customer.dart
  - lib/models/metal_rates.dart
generated_by: catalogify/0.10.1
---

# Responsibilities

Defines the immutable configuration and directory models: `StoreProfile` (captured during first-run setup and printed on every invoice), `Customer` (stored in SQLite and snapshotted onto invoices), and `MetalRates` / `MetalTypes` (daily per-gram metal rates used to pre-fill invoice line items).

# Schema

## `StoreProfile`
| Field | Type | Notes |
| --- | --- | --- |
| `brandName` / `ownerName` | `String` | Store identity shown in app header and PDF invoices. |
| `gstin` / `pan` / `bisLicense` | `String` | Tax and BIS hallmark registration numbers. |
| `addressLine` / `city` / `state` / `pincode` | `String` | Store address; `state` determines intra-state vs inter-state GST. |
| `phone` / `email` | `String` | Contact details printed on invoices. |
| `logoPath` | `String?` | Filename only (resolved inside app documents directory). |
| `invoicePrefix` / `nextInvoiceNumber` / `defaultGstRate` | `String` / `int` / `double` | Defaults: `INV`, `1`, `3%`. |
| `bankName` / `bankAccount` / `bankIfsc` / `upiId` / `terms` | `String` | Optional payment instructions and invoice terms. |

## `Customer`
| Field | Type | Notes |
| --- | --- | --- |
| `id` / `name` / `phone` / `email` | `String` | UUID, name, mobile (WhatsApp), and email (for email sharing). |
| `address` / `state` / `gstin` | `String` | Place of supply (`state`) and optional B2B GSTIN. |
| `createdAt` | `DateTime` | Creation timestamp. |

## `MetalRates` & `MetalTypes`
- `MetalTypes.rated`: `Gold 24K`, `Gold 22K`, `Gold 18K`, `Silver 999`, `Silver 925`, `Platinum 950`.
- `MetalTypes.all`: `rated` plus `Other`.
- `MetalRates`: `Map<String, double> perGram` and `DateTime? updatedAt`.

# Dependencies

- Used by [App State Provider](../services/app-state.md), [Store Settings & Logo Service](../services/settings-service.md), [Local SQLite Database Service](../services/database-service.md), [Local Backup & Restore Service](../services/backup-service.md), [GST Tax Invoice PDF Service](../services/pdf-service.md), and [Invoice, Line Item & Payment Models](invoice-model.md).
