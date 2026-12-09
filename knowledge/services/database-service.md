---
type: Service
title: Local SQLite Database Service
description: Offline SQLite persistence for customers and invoices, with snapshot and verification helpers for backup/restore.
resource: https://github.com/hungyo/Billing/blob/main/lib/services/database_service.dart
tags: [sqlite, database, persistence, offline]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - lib/services/database_service.dart
generated_by: catalogify/0.10.1
open_questions:
  - "As invoice volume grows over multiple years, should `invoices()` support pagination or date-range queries instead of loading all rows into memory?"
  - "What schema migration strategy should be used when `version` increments beyond 1?"
---

# Responsibilities

`DatabaseService` manages the local SQLite database (`jewel_billing.db`) using `sqflite`. It stores `customers` and `invoices` as JSON payloads alongside indexed summary columns (`name`, `number`, `date_ms`, `total`, `balance`, `cancelled`). It also provides `close()`, `snapshotBytes()`, and `verify(path)` so [Local Backup & Restore Service](backup-service.md) can safely copy and validate the database file on disk.

# Schema

| Table | Key Columns | Purpose |
| --- | --- | --- |
| `customers` | `id` (PK), `name`, `phone`, `json` | Customer directory ordered case-insensitively by `name`. |
| `invoices` | `id` (PK), `number` (UNIQUE), `date_ms` (indexed), `customer_name`, `total`, `balance`, `cancelled`, `json` | Tax invoices ordered newest-first by `date_ms`. |

# Interfaces

| Symbol | Purpose |
| --- | --- |
| `db` | Lazily opens and returns the `Database` handle. |
| `filePath` | Resolves the full path to `jewel_billing.db`. |
| `close()` | Closes the active connection so the next query reopens it. |
| `verify(path)` | Static check that opens a candidate DB read-only and verifies `customers` and `invoices` tables exist. |
| `snapshotBytes()` | Ensures the DB exists, closes it to flush, and reads the raw file bytes for backup. |
| `customers()` / `upsertCustomer(c)` / `deleteCustomer(id)` | CRUD operations for customer records. |
| `invoices()` / `upsertInvoice(inv)` | Loads all invoices newest-first or upserts an invoice record. |

# Dependencies

- Serializes and deserializes [Store Profile, Customer & Metal Rates Models](../data/store-and-customer-models.md) (`Customer`) and [Invoice, Line Item & Payment Models](../data/invoice-model.md) (`Invoice`).
- Used by [App State Provider](app-state.md) and [Local Backup & Restore Service](backup-service.md).
- External packages: `sqflite`, `path`.
