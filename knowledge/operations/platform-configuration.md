---
type: Configuration
title: Android & iOS Platform Configuration
description: Platform manifests, permissions, intent queries, and pubspec dependency overrides required for Android and iOS builds.
resource: https://github.com/hungyo/Billing/blob/main/pubspec.yaml
tags: [configuration, android, ios, pubspec, permissions]
timestamp: 2026-11-30T12:17:58+05:30
source_files:
  - pubspec.yaml
  - android/app/src/main/AndroidManifest.xml
  - ios/Runner/Info.plist
generated_by: catalogify/0.10.1
open_questions:
  - "When `pdf` updates its transitive `image`/`archive` constraints, can the `dependency_overrides` in `pubspec.yaml` be removed?"
---

# Responsibilities

Captures the cross-platform Flutter manifest (`pubspec.yaml`) and native Android/iOS metadata required for logo picking, PDF sharing, and email composition.

# Platform Details

- **App display name**: Configured as `Jewel Billing` in both `android/app/src/main/AndroidManifest.xml` (`android:label`) and `ios/Runner/Info.plist` (`CFBundleDisplayName`).
- **iOS permissions (`ios/Runner/Info.plist`)**: Declares `NSPhotoLibraryUsageDescription` and `NSCameraUsageDescription` so `image_picker` can select or capture the store logo.
- **Android intent visibility (`android/app/src/main/AndroidManifest.xml`)**: Declares `<queries>` for `ACTION_SENDTO` (`mailto`) and `ACTION_SEND` (`application/pdf`) so Android 11+ package visibility allows [Invoice Sharing Service](../services/share-service.md) to discover installed mail and PDF-capable apps.
- **Dependency overrides (`pubspec.yaml`)**: Pins `archive: ^4.7.1` and `image: ^4.13.1` in `dependency_overrides` to resolve a compile-time mismatch (`ZLibDecoder.decodeLazy`) between transitive dependencies of `pdf`.

# Dependencies

- Supports [GST Tax Invoice PDF Service](../services/pdf-service.md), [Invoice Sharing Service](../services/share-service.md), [Local Backup & Restore Service](../services/backup-service.md), and [Customers & Settings UI](../modules/customers-and-settings-ui.md).
