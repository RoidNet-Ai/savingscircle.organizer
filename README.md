# Savings Circle & Jamiya (جمعية - تنظيم الجمعيات المالية)

Offline-first organizer for rotating savings circles (jamiya, ROSCA, susu,
chit fund). Flutter, Android first, EN/AR with RTL.

- **Package:** `com.roidnet.savingscircle.organizer`
- **Store title (EN):** Savings Circle & Jamiya Organizer
- **Store title (AR):** جمعية - تنظيم الجمعيات المالية

## Features

- Unlimited circles: name, contribution, currency (38), weekly / every 2 weeks / monthly
- Members with payout order: drag to reorder or random draw
- Per-round checklist: who paid, one-tap mark all paid, mark pot as given
- Schedule tab: current round of every circle, soonest first, with due badges
- Share round status, reminders for unpaid members and the payout schedule
  as plain text (WhatsApp friendly)
- Quick-start templates, rules and notes, circle colors
- Backup and restore as text, no account needed
- Everything stays on the device. Ads (banner, interstitial, app-open) are
  wired through `AdConfig`; Pro upgrades (monthly, yearly, lifetime) through
  `IAPConfig` remove all ads and lift the free circle/member limits

## CI

- `ci.yml`: analyze, test, debug-signed release build (push to main)
- `screenshots.yml`: store golden screenshots (manual)
- `android_release.yml`: signed release + Telegram delivery (manual)

Versioning: `pubspec.yaml` 1.0.0+1 is a placeholder; `android_release.yml` sets version name/code from its manual workflow inputs at build time (internal builds have used vc3-vc6).
