# Store metadata (metadata-only upload)

Google Play (`fastlane supply`): `fastlane/metadata/android/<locale>/` with title, short_description, full_description, changelogs/default.txt and images/ (icon 512, featureGraphic 1024x500, phoneScreenshots 1080x1920). Locales: en-US, ar.

App Store (`fastlane deliver`): `fastlane/metadata/<locale>/` with name, subtitle, keywords, description, promotional_text, release_notes and URLs. Locales: en-US, ar-SA. Screenshots: `fastlane/screenshots/<locale>/` (iPhone 6.9", 1290x2796, numbered in display order).
Header (3840x1646) and search (1920x1280) images are marketing assets, not uploaded by deliver.

Languages are listed only when the app UI supports them. FR and ES are phase 2.
