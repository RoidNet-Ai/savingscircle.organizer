# Purchases setup (RevenueCat)

Nothing is created yet. Until the keys below are set, purchases are off and every feature is free.

## Build keys (never commit)
`--dart-define=RC_KEY_ANDROID=goog_...` and `--dart-define=RC_KEY_IOS=appl_...` (RevenueCat public SDK keys).

## Products (id pattern com.roidnet.<app>.<product>)
| Product | Store id | Type | Price | Notes |
| --- | --- | --- | --- | --- |
| Monthly | com.roidnet.savingscircle.pro_monthly | subscription | $3.99 | |
| Yearly (default) | com.roidnet.savingscircle.pro_yearly | subscription | $19.99 | 3-day free trial offer |
| Lifetime | com.roidnet.savingscircle.pro_lifetime | non-consumable | $39.99 | |
| Welcome offer yearly | create a separate discounted yearly product, about 45% off | subscription | about $10.99 | no trial |

## RevenueCat
- Entitlement id: `pro` (attach all products above, including the welcome one).
- Offering `default` (current): packages Annual, Monthly, Lifetime.
- Offering `welcome`: one Annual package with the discounted product. Shown once, when the first paywall is closed.

## App behavior
Free: 1 circle and ads. Pro: unlimited circles, reminders, CSV export and statements, ads removed.
Paywall opens after onboarding, when a free user adds a 2nd circle, and on export or reminders.
Restore purchases is on the paywall. Existing users with 2 or more circles keep them.
