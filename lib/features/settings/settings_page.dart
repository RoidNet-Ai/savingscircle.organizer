import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ads/ad_service.dart';
import '../../core/iap/paywall_gate.dart';
import '../../core/iap/pro_service.dart';
import '../../core/config/app_config.dart';
import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/money.dart';
import '../../core/reminders.dart';
import '../circles/circle_editor_page.dart' show kCircleColors;
import '../../core/store/app_store.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final ctrl = ref.read(appProvider.notifier);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;

    Widget header(String text) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 4),
          child: Text(text,
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: theme.colorScheme.primary)),
        );

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settingsTitle'))),
      body: SafeArea(
        child: ListView(
          children: [
            header(context.tr('sectionCircles')),
            ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: Text(context.tr('defaultCurrency')),
              subtitle: Text(
                  '${app.defaultCurrency} · ${currencyInfo(app.defaultCurrency).name(lang)}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _pickCurrency(context, ref),
            ),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: Text(context.tr('accentColor')),
              subtitle: Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final c in kCircleColors)
                    GestureDetector(
                      onTap: () => ctrl.setAccent(c),
                      child: Container(
                        width: 30,
                        height: 30,
                        margin: const EdgeInsetsDirectional.only(top: 8),
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: app.accentColor == c
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.lightbulb_outline_rounded),
              title: Text(context.tr('guideTitle')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/guide'),
            ),
            ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: Text(context.tr('backupTitle')),
              subtitle: Text(context.tr('backupSub')),
              onTap: () {
                final box = context.findRenderObject() as RenderBox?;
                SharePlus.instance.share(ShareParams(
                  text: ctrl.backupJson(),
                  sharePositionOrigin: box == null
                      ? null
                      : box.localToGlobal(Offset.zero) & box.size,
                ));
              },
            ),
            ListTile(
              leading: const Icon(Icons.restore_rounded),
              title: Text(context.tr('restoreTitle')),
              subtitle: Text(context.tr('restoreSub')),
              onTap: () => _restoreDialog(context, ref),
            ),
            if (IAPConfig.enabled)
              ValueListenableBuilder<bool>(
                valueListenable: ProService.isPro,
                builder: (context, pro, _) => ListTile(
                  leading: Icon(pro
                      ? Icons.workspace_premium_rounded
                      : Icons.workspace_premium_outlined),
                  title: Text(
                      pro ? context.tr('proActive') : context.tr('goPro')),
                  subtitle: pro ? null : Text(context.tr('proSub')),
                  onTap: pro
                      ? null
                      : () => openPaywall(context, PaywallReason.onboarding),
                ),
              ),
            header(context.tr('sectionGeneral')),
            ListTile(
              leading: const Icon(Icons.language_rounded),
              title: Text(context.tr('language')),
              subtitle: Text(switch (app.localeCode) {
                'en' => context.tr('langEn'),
                'ar' => context.tr('langAr'),
                'fr' => context.tr('langFr'),
                'es' => context.tr('langEs'),
                _ => context.tr('langSystem'),
              }),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  showDragHandle: true,
                  builder: (context) => SafeArea(
                    child: RadioGroup<String>(
                      groupValue: app.localeCode,
                      onChanged: (v) {
                        ctrl.setLocale(v ?? 'system');
                        Navigator.pop(context);
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RadioListTile<String>(
                              value: 'system',
                              title: Text(context.tr('langSystem'))),
                          RadioListTile<String>(
                              value: 'en', title: Text(context.tr('langEn'))),
                          RadioListTile<String>(
                              value: 'ar', title: Text(context.tr('langAr'))),
                          RadioListTile<String>(
                              value: 'fr', title: Text(context.tr('langFr'))),
                          RadioListTile<String>(
                              value: 'es', title: Text(context.tr('langEs'))),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_outlined),
              title: Text(context.tr('remindersTitle')),
              subtitle: Text(context.tr('remindersSub')),
              value: app.remindersOn,
              onChanged: (on) async {
                if (!on) {
                  ctrl.setReminders(false);
                  return;
                }
                if (ProService.limited) {
                  final ok = await openPaywall(context, PaywallReason.reminders);
                  if (!ok || !context.mounted) return;
                }
                if (!await Reminders.requestPermission()) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(SnackBar(
                          content:
                              Text(context.tr('notificationsDenied'))));
                  }
                  return;
                }
                ctrl.setReminders(true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode_outlined),
              title: Text(context.tr('theme')),
              subtitle: Text(switch (app.themeCode) {
                'light' => context.tr('themeLight'),
                'dark' => context.tr('themeDark'),
                _ => context.tr('themeSystem'),
              }),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  showDragHandle: true,
                  builder: (context) => SafeArea(
                    child: RadioGroup<String>(
                      groupValue: app.themeCode,
                      onChanged: (v) {
                        ctrl.setTheme(v ?? 'system');
                        Navigator.pop(context);
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RadioListTile<String>(
                              value: 'system',
                              title: Text(context.tr('themeSystem'))),
                          RadioListTile<String>(
                              value: 'light',
                              title: Text(context.tr('themeLight'))),
                          RadioListTile<String>(
                              value: 'dark',
                              title: Text(context.tr('themeDark'))),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            header(context.tr('sectionSupport')),
            ListTile(
              leading: const Icon(Icons.star_outline_rounded),
              title: Text(context.tr('rateApp')),
              onTap: () async {
                final review = InAppReview.instance;
                if (await review.isAvailable()) {
                  await review.requestReview();
                } else {
                  await review.openStoreListing(
                      appStoreId: AppConfig.appStoreId);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: Text(context.tr('shareApp')),
              onTap: () {
                final box = context.findRenderObject() as RenderBox?;
                SharePlus.instance.share(ShareParams(
                  text: context.tr('shareText', {
                    'name': context.tr('appName'),
                    'url': Platform.isIOS ? AppConfig.appStoreUrl : AppConfig.playStoreUrl,
                  }),
                  sharePositionOrigin: box == null
                      ? null
                      : box.localToGlobal(Offset.zero) & box.size,
                ));
              },
            ),
            ListTile(
              leading: const Icon(Icons.feedback_outlined),
              title: Text(context.tr('feedback')),
              onTap: () => _feedbackSheet(context),
            ),
            ListTile(
              leading: const Icon(Icons.apps_rounded),
              title: Text(context.tr('ourApps')),
              onTap: () => _open(AppConfig.ourAppsUrl),
            ),
            ListTile(
              leading: const Icon(Icons.campaign_outlined),
              title: Text(context.tr('ourChannel')),
              subtitle: Text(context.tr('ourChannelSub')),
              onTap: () => _open(AppConfig.whatsappChannelUrl),
            ),
            header(context.tr('sectionLegal')),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(context.tr('privacyPolicy')),
              onTap: () => _open(AppConfig.privacyPolicyUrl),
            ),
            FutureBuilder<bool>(
              future: AdService.privacyOptionsRequired(),
              builder: (context, snap) => snap.data == true
                  ? ListTile(
                      leading: const Icon(Icons.tune_rounded),
                      title: Text(context.tr('adPrivacyOptions')),
                      onTap: AdService.showPrivacyOptions,
                    )
                  : const SizedBox.shrink(),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(context.tr('termsOfUse')),
              onTap: () => _open(AppConfig.termsOfUseUrl),
            ),
            ListTile(
              leading: const Icon(Icons.gavel_rounded),
              title: Text(context.tr('licenses')),
              onTap: () => showLicensePage(
                context: context,
                applicationName: context.tr('appName'),
              ),
            ),
            // ── Developer branding card (RoidNet standard) ──
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('developedBy'),
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(context.tr('customAppPitch'),
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () =>
                                _open(AppConfig.getWhatsappUrl(lang)),
                            icon: const Icon(Icons.chat_rounded, size: 18),
                            label: Text(context.tr('contactWhatsapp')),
                          ),
                          TextButton.icon(
                            onPressed: () => _open(AppConfig.roidnetUrl),
                            icon: const Icon(Icons.public_rounded, size: 18),
                            label: Text(context.tr('website')),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      FutureBuilder<PackageInfo>(
                        future: PackageInfo.fromPlatform(),
                        builder: (context, snap) => Text(
                          context.tr('version', {
                            'version': snap.hasData
                                ? '${snap.data!.version}+${snap.data!.buildNumber}'
                                : '—',
                          }),
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCurrency(BuildContext context, WidgetRef ref) async {
    final lang = Localizations.localeOf(context).languageCode;
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in kCurrencies)
              ListTile(
                title: Text('${c.code} · ${c.name(lang)}'),
                trailing: Text(c.symbol),
                onTap: () => Navigator.pop(context, c.code),
              ),
          ],
        ),
      ),
    );
    if (picked != null) ref.read(appProvider.notifier).setCurrency(picked);
  }

  Future<void> _restoreDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('restoreTitle')),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: InputDecoration(hintText: context.tr('restoreHint')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: Text(context.tr('restoreAction'))),
        ],
      ),
    );
    controller.dispose();
    if (text == null || text.trim().isEmpty) return;
    final ok = ref.read(appProvider.notifier).restore(text);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(ok ? 'restoreDone' : 'restoreFailed'))));
    }
  }

  Future<void> _feedbackSheet(BuildContext context) async {
    final controller = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsetsDirectional.only(
          start: 20,
          end: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('feedback'),
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              autofocus: true,
              decoration:
                  InputDecoration(hintText: context.tr('feedbackHint')),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                final text = controller.text.trim();
                if (text.isEmpty) return;
                // Feedback goes to RoidNet support email via the user's
                // mail client: no backend, no account needed.
                final uri = Uri(
                  scheme: 'mailto',
                  path: AppConfig.supportEmail,
                  queryParameters: {
                    'subject': '${AppConfig.appNameEn} feedback',
                    'body': text,
                  },
                );
                await launchUrl(uri);
                if (context.mounted) Navigator.pop(context, true);
              },
              child: Text(context.tr('send')),
            ),
          ],
        ),
      ),
    );
    if (sent == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('feedbackThanks'))));
    }
  }
}
