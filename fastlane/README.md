# Store metadata (metadata-only upload)

Google Play (`fastlane supply`): `fastlane/metadata/android/<locale>/` with title, short_description, full_description, changelogs/default.txt and images/ (icon 512, featureGraphic 1024x500, phoneScreenshots 1080x1920). Locales: en-US, ar.

App Store (`fastlane deliver`): `fastlane/metadata/<locale>/` with name, subtitle, keywords, description, promotional_text, release_notes and URLs. Locales: en-US, ar-SA. Screenshots: `fastlane/screenshots/<locale>/` (iPhone 6.9", 1290x2796, numbered in display order).
Header (3840x1646) and search (1920x1280) images are marketing assets, not uploaded by deliver.

Languages: en-US, ar, fr-FR, es-419 (Play); en-US, ar-SA, fr-FR, es-MX (App Store). FR and ES screenshots are added after the screenshots workflow runs for fr and es.

iOS metadata: `fastlane/metadata/ios/<locale>/` is the canonical iOS source; top-level `fastlane/metadata/<locale>/` dirs are synced copies of it.
