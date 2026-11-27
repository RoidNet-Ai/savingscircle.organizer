import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';

/// Remote update control. Only READS the Firestore document config/app_control
/// (never writes). The document may be keyed by package (com_roidnet_x), by
/// platform (android / ios) or flat: latest_version, min_version, force_update,
/// store_url, update_title_en/ar, update_msg_en/ar.
class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static bool _checkedThisLaunch = false;

  /// One check per launch; call from the home screen after the first frame.
  void checkOnce(BuildContext context) {
    // Firebase starts in the background; retry on the next build until ready.
    if (_checkedThisLaunch || Firebase.apps.isEmpty) return;
    _checkedThisLaunch = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) checkForUpdates(context);
    });
  }

  Future<void> checkForUpdates(BuildContext context,
      {bool isManualCheck = false}) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('config')
          .doc('app_control')
          .get()
          .timeout(const Duration(seconds: 8));
      final data = doc.data();
      if (!doc.exists || data == null) {
        if (isManualCheck && context.mounted) _snack(context);
        return;
      }
      final info = await PackageInfo.fromPlatform();
      final key = info.packageName.replaceAll('.', '_');
      Map<String, dynamic> config = data;
      for (final k in [key, info.packageName, AppConfig.packageSuffix]) {
        if (data[k] is Map) {
          config = Map<String, dynamic>.from(data[k] as Map);
          break;
        }
      }
      final platformKey = Platform.isIOS ? 'ios' : 'android';
      Map<String, dynamic> platformConfig = config;
      if (config[platformKey] is Map) {
        platformConfig = Map<String, dynamic>.from(config[platformKey] as Map);
      }
      dynamic field(String k) => platformConfig[k] ?? config[k] ?? data[k];

      final latest = (field('latest_version') ?? '').toString().trim();
      final minV = (field('min_version') ?? '').toString().trim();
      final rawForce = field('force_update');
      final forceFalse =
          rawForce == false || rawForce.toString().toLowerCase() == 'false';
      final forceTrue =
          rawForce == true || rawForce.toString().toLowerCase() == 'true';
      if (latest.isEmpty) {
        if (isManualCheck && context.mounted) _snack(context);
        return;
      }
      final needs = _lower(info.version, latest);
      final belowMin = minV.isNotEmpty && _lower(info.version, minV);
      final mandatory = !forceFalse && (forceTrue || belowMin);
      if (!needs) {
        if (isManualCheck && context.mounted) _snack(context);
        return;
      }
      if (!context.mounted) return;
      final ar = Localizations.localeOf(context).languageCode == 'ar';
      final title = (field(ar ? 'update_title_ar' : 'update_title_en') ??
              context.tr('updTitle'))
          .toString();
      final msg = (field(ar ? 'update_msg_ar' : 'update_msg_en') ??
              context.tr('updMsg', {'v': latest}))
          .toString();
      final defaultUrl =
          Platform.isIOS ? AppConfig.appStoreUrl : AppConfig.playStoreUrl;
      final storeUrl = (Platform.isIOS
              ? (field('store_url_ios') ?? field('store_url'))
              : (field('store_url_android') ?? field('store_url')) ) ??
          defaultUrl;

      if (Platform.isAndroid && mandatory) {
        try {
          final upd = await InAppUpdate.checkForUpdate();
          if (upd.updateAvailability == UpdateAvailability.updateAvailable) {
            await InAppUpdate.performImmediateUpdate();
            return;
          }
        } catch (e) {
          debugPrint('In-app update failed, using the dialog: $e');
        }
      }
      if (!context.mounted) return;
      _dialog(context, title, msg, storeUrl.toString(), mandatory);
    } catch (e) {
      debugPrint('AppUpdateService: $e');
      if (isManualCheck && context.mounted) _snack(context);
    }
  }

  bool _lower(String current, String target) {
    List<int> parts(String v) => v
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final c = parts(current);
    final t = parts(target);
    final n = c.length > t.length ? c.length : t.length;
    for (var i = 0; i < n; i++) {
      final a = i < c.length ? c[i] : 0;
      final b = i < t.length ? t[i] : 0;
      if (a < b) return true;
      if (a > b) return false;
    }
    return false;
  }

  void _snack(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(context.tr('updLatest')),
      duration: const Duration(seconds: 2),
    ));
  }

  void _dialog(BuildContext context, String title, String msg, String url,
      bool mandatory) {
    showDialog<void>(
      context: context,
      barrierDismissible: !mandatory,
      builder: (ctx) => PopScope(
        canPop: !mandatory,
        child: AlertDialog(
          title: Text(title,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          content: Text(msg, style: const TextStyle(fontSize: 16, height: 1.4)),
          actions: [
            if (!mandatory)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('updLater')),
              ),
            FilledButton(
              onPressed: () async {
                final uri = Uri.parse(url);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              child: Text(context.tr('updNow')),
            ),
          ],
        ),
      ),
    );
  }
}
