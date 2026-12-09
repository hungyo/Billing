# Services

* [App State Provider](app-state.md) - Central ChangeNotifier coordinating store profile, daily metal rates, customers, invoices, and dashboard metrics.
* [Local SQLite Database Service](database-service.md) - Offline SQLite persistence for customers and invoices, with snapshot and verification helpers for backup/restore.
* [Store Settings & Logo Service](settings-service.md) - SharedPreferences persistence for store profile, daily rates, last-backup timestamp, and app-local logo file storage.
* [GST Tax Invoice PDF Service](pdf-service.md) - Generates A4 GST tax invoice PDFs with store branding, itemized weights/making charges, tax breakdown, and amount in words.
* [Invoice Sharing Service](share-service.md) - Shares invoice PDFs and summary messages via the system share sheet (WhatsApp/other apps) and native email composer.
* [Local Backup & Restore Service](backup-service.md) - Creates and restores self-contained `.zip` backups of the SQLite database, store profile, rates, and logo with no cloud sync.
