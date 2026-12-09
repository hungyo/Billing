---
type: Module
title: GST Validation & Indian Formatting
description: Pure utilities for GSTIN check-digit validation, Indian state codes, currency/weight formatting, financial year calculation, and Indian amount-in-words.
resource: https://github.com/hungyo/Billing/blob/main/lib/utils/validators.dart
tags: [gst, validation, formatting, india, utilities]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/utils/gst_states.dart
  - lib/utils/validators.dart
  - lib/utils/formatters.dart
generated_by: catalogify/0.10.1
open_questions:
  - "Should phone validation be relaxed to accept international numbers or landlines in addition to 10-digit Indian mobile numbers?"
---

# Responsibilities

This utility module provides pure, side-effect-free validation and formatting tailored to Indian jewellery billing: the 2-digit GST state/UT lookup table, full 15-character GSTIN regex + modulo-36 check-digit verification, PAN/IFSC/PIN/mobile validators, Indian-grouped currency and 3-decimal gram weight formatters, April–March financial year labels, and Indian numbering system amount-in-words (Lakh / Crore).

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `gstStates` / `gstStateNames` / `stateCodeForName(name)` | Map of 2-digit GST state codes to state/UT names and sorted dropdown list. |
| `Validators.isValidGstin(gstin)` | Verifies GSTIN length, regex, valid state code, and modulo-36 check character. |
| `Validators.gstin` / `pan` / `phone` / `email` / `pincode` / `ifsc` | Form field validators for store and customer forms. |
| `Validators.positiveNumber` / `optionalNumber` | Numeric validators for weights, rates, and charges. |
| `Fmt.money(v)` / `Fmt.moneyPlain(v)` | Formats INR with Indian digit grouping (`en_IN`), with or without `₹` (plain is used in PDFs). |
| `Fmt.date(d)` / `Fmt.dateTime(d)` / `Fmt.weight(v)` / `Fmt.compact(v)` | Date, 3-decimal weight, and trailing-zero-trimmed number formatters. |
| `Fmt.financialYear(d)` | Computes April–March FY label (e.g. `2026-27`). |
| `amountInWords(amount)` | Converts rupees and paise into Indian English words (`Rupees ... Only`). |

# Dependencies

- Used across [App State Provider](../services/app-state.md), [GST Tax Invoice PDF Service](../services/pdf-service.md), [Invoice Sharing Service](../services/share-service.md), [Billing & Navigation UI](billing-ui.md), and [Customers & Settings UI](customers-and-settings-ui.md).
- External packages: `intl`.
