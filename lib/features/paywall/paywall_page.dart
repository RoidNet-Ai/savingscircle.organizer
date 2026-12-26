import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/config/iap_config.dart';
import '../../core/iap/paywall_gate.dart';
import '../../core/iap/pro_service.dart';
import '../../core/l10n/strings.dart';
import '../../core/money.dart';
import '../../core/format.dart';

/// Full-screen paywall. Plans come from RevenueCat offerings, so prices and
/// trial terms are always the store's own. The close button is always shown.
class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key, this.reason = PaywallReason.onboarding});

  final PaywallReason reason;

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  bool _loading = true;
  bool _busy = false;
  bool _failed = false;
  List<Package> _packages = [];
  Package? _selected;
  Package? _regularYearly;

  bool get _welcome => widget.reason == PaywallReason.welcome;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Package? _byType(List<Package> list, PackageType t) {
    for (final p in list) {
      if (p.packageType == t) return p;
    }
    return null;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final offerings = await ProService.offerings();
    if (!mounted) return;
    final offering = _welcome
        ? offerings?.all[IAPConfig.welcomeOfferingId]
        : offerings?.current;
    final list = offering?.availablePackages ?? <Package>[];
    if (list.isEmpty) {
      setState(() {
        _loading = false;
        _failed = true;
      });
      return;
    }
    // Order: yearly first (the default), then monthly, then lifetime.
    final ordered = <Package>[
      ?_byType(list, PackageType.annual),
      ?_byType(list, PackageType.monthly),
      ?_byType(list, PackageType.lifetime),
    ];
    for (final p in list) {
      if (!ordered.contains(p)) ordered.add(p);
    }
    setState(() {
      _packages = ordered;
      _selected = ordered.first;
      _regularYearly = _welcome && offerings != null
          ? _byType(offerings.current?.availablePackages ?? [], PackageType.annual)
          : null;
      _loading = false;
    });
  }

  /// Free-trial length in days read from the store product, or null when the
  /// plan has no trial (or the length cannot be read). Never a fixed number.
  int? _trialDaysOf(Package p) {
    if (p.packageType != PackageType.annual) return null;
    try {
      final dynamic option = (p.storeProduct as dynamic).defaultOption;
      final dynamic period = option?.freePhase?.billingPeriod;
      if (period == null) return null;
      final int v = period.value as int;
      final String u = period.unit.toString().toLowerCase();
      final days = u.contains('week')
          ? v * 7
          : u.contains('month')
              ? v * 30
              : u.contains('year')
                  ? v * 365
                  : v;
      return days > 0 ? days : null;
    } catch (_) {
      return null;
    }
  }

  bool _hasTrial(Package p) => _trialDaysOf(p) != null;

  String _perMonth(Package p, String lang) => formatSimpleCurrency(
        p.storeProduct.price / 12,
        numericLocale(lang),
        p.storeProduct.currencyCode,
      );

  int? _savePct(Package yearly, Package? reference) {
    if (reference == null) return null;
    final base = reference.packageType == PackageType.monthly
        ? reference.storeProduct.price * 12
        : reference.storeProduct.price;
    if (base <= 0) return null;
    final pct = ((1 - yearly.storeProduct.price / base) * 100).round();
    return pct >= 5 ? pct : null;
  }

  Future<void> _buy() async {
    final p = _selected;
    if (p == null || _busy) return;
    setState(() => _busy = true);
    final outcome = await ProService.purchase(p);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (outcome) {
      case PurchaseOutcome.success:
        Navigator.of(context).pop();
      case PurchaseOutcome.cancelled:
        break;
      case PurchaseOutcome.failed:
        _snack(context.tr('purchaseFailed'));
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    final pro = await ProService.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    if (pro) {
      _snack(context.tr('purchaseRestored'));
      Navigator.of(context).pop();
    } else {
      _snack(context.tr('nothingToRestore'));
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  String _reasonText(BuildContext context) => switch (widget.reason) {
        PaywallReason.circles => context.tr('paywallReasonCircle'),
        PaywallReason.members => context.tr('paywallReasonMembers'),
        PaywallReason.export => context.tr('paywallReasonExport'),
        PaywallReason.reminders => context.tr('paywallReasonReminders'),
        PaywallReason.welcome => context.tr('welcomeBody'),
        PaywallReason.onboarding => context.tr('proSubtitle'),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final selected = _selected;
    final trial = selected != null && _hasTrial(selected);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: context.tr('close'),
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.workspace_premium_rounded,
                          size: 40, color: scheme.onPrimaryContainer),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _welcome
                        ? context.tr('welcomeTitle')
                        : context.tr('proTitle'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _reasonText(context),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  for (final k in const [
                    'proBenefit1',
                    'proBenefit2',
                    'proBenefit3',
                    'proBenefit4'
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_rounded,
                              color: scheme.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(context.tr(k),
                                style: theme.textTheme.titleMedium),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_failed)
                    Column(
                      children: [
                        Text(context.tr('paywallUnavailable'),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _load,
                          child: Text(context.tr('retry')),
                        ),
                      ],
                    )
                  else
                    for (final p in _packages) _planCard(context, p, lang),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected != null)
                    FilledButton(
                      onPressed: _busy ? null : _buy,
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54)),
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : Text(
                              trial
                                  ? context.tr('trialCta',
                                      {'days': '${_trialDaysOf(selected) ?? 0}'})
                                  : context.tr('continueCta'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                  color: scheme.onPrimary,
                                  fontWeight: FontWeight.w800),
                            ),
                    ),
                  if (selected != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _legalLine(context, selected, trial),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton(
                        onPressed: _busy ? null : _restore,
                        child: Text(context.tr('restorePurchases')),
                      ),
                      TextButton(
                        onPressed: () => _open(AppConfig.termsOfUseUrl),
                        child: Text(context.tr('termsOfUse')),
                      ),
                      TextButton(
                        onPressed: () => _open(AppConfig.privacyPolicyUrl),
                        child: Text(context.tr('privacyPolicy')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _legalLine(BuildContext context, Package p, bool trial) {
    if (p.packageType == PackageType.lifetime) {
      return context.tr('lifetimeLine');
    }
    if (trial) {
      return context.tr('trialLine', {
        'days': '${_trialDaysOf(p) ?? 0}',
        'price': p.storeProduct.priceString,
      });
    }
    return context.tr('renewLine');
  }

  Widget _planCard(BuildContext context, Package p, String lang) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = identical(p, _selected);
    final type = p.packageType;
    final isYearly = type == PackageType.annual;
    final title = switch (type) {
      PackageType.annual => context.tr('planYearly'),
      PackageType.monthly => context.tr('planMonthly'),
      PackageType.lifetime => context.tr('planLifetime'),
      _ => p.storeProduct.title,
    };
    final sub = switch (type) {
      PackageType.annual =>
        context.tr('billedYearly', {'price': p.storeProduct.priceString}),
      PackageType.monthly =>
        context.tr('billedMonthly', {'price': p.storeProduct.priceString}),
      PackageType.lifetime => context.tr('lifetimeSub'),
      _ => '',
    };
    final trailing = isYearly
        ? context.tr('perMonthEquiv', {'price': _perMonth(p, lang)})
        : p.storeProduct.priceString;

    int? pct;
    if (isYearly) {
      pct = _welcome
          ? _savePct(p, _regularYearly)
          : _savePct(p, _byType(_packages, PackageType.monthly));
    }
    final badge = _welcome && pct != null
        ? context.tr('welcomeBadge', {'pct': '$pct'})
        : isYearly
            ? (pct != null
                ? '${context.tr('bestValue')} · ${context.tr('saveBadge', {
                      'pct': '$pct'
                    })}'
                : context.tr('bestValue'))
            : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: selected ? scheme.primary : Colors.transparent, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _selected = p),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (badge != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(badge,
                        style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onPrimary,
                            fontWeight: FontWeight.w800)),
                  ),
                Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800)),
                          if (sub.isNotEmpty)
                            Text(sub, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    Text(trailing,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
