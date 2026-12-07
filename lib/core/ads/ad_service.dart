import 'dart:async';
import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../iap/pro_service.dart';

/// Consent (UMP), interstitial and app open ads. Every call is safe to make
/// when ads are disabled or the SDK is not ready: it simply does nothing.
class AdService {
  static bool _started = false;
  static bool _sdkReady = false;
  static bool _showing = false;

  static InterstitialAd? _interstitial;
  static bool _interstitialLoading = false;
  static int _interstitialDelay = 0;
  static final DateTime _launch = DateTime.now();
  static const _backoff = [
    Duration(seconds: 30),
    Duration(seconds: 60),
    Duration(minutes: 5),
    Duration(minutes: 5),
    Duration(minutes: 5),
  ];
  static DateTime? _lastInterstitial;

  static AppOpenAd? _appOpen;
  static bool _appOpenLoading = false;
  static int _appOpenDelay = 0;
  static DateTime? _appOpenLoadedAt;
  static DateTime? _lastFullScreenClosed;
  static DateTime? _pausedAt;

  /// True when the user denied tracking (iOS) so ads must be non-personalized.
  static bool _nonPersonalized = false;

  static AdRequest request() =>
      AdRequest(nonPersonalizedAds: _nonPersonalized ? true : null);

  static final ValueNotifier<bool> ready = ValueNotifier<bool>(false);

  /// Consent first, then the SDK. Call once at startup (not awaited).
  static Future<void> start() async {
    // Pro users never see ads, so consent is not needed either.
    if (const bool.fromEnvironment('REVIEW_VIDEO')) return; // review-video branch only
    if (!AdConfig.adsEnabled || _started || ProService.isPro.value) return;
    _started = true;
    try {
      final done = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          await ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (error != null) debugPrint('Consent form: ${error.message}');
          });
          if (!done.isCompleted) done.complete();
        },
        (error) {
          debugPrint('Consent info: ${error.message}');
          if (!done.isCompleted) done.complete();
        },
      );
      // Do not let a hung consent call block ads forever (QA: 20 s cap).
      await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
      if (await ConsentInformation.instance.canRequestAds()) {
        await _askTracking();
        await _initSdk();
      }
    } catch (e) {
      debugPrint('Ads start skipped: $e');
    }
  }

  /// iOS App Tracking Transparency prompt, before the ads SDK starts.
  static Future<void> _askTracking() async {
    if (!Platform.isIOS) return;
    try {
      var status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        // The system prompt only shows while the app is active.
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        status = await AppTrackingTransparency.requestTrackingAuthorization();
      }
      _nonPersonalized = status != TrackingStatus.authorized;
    } catch (e) {
      _nonPersonalized = true;
      debugPrint('Tracking prompt skipped: $e');
    }
  }

  static Future<void> _initSdk() async {
    if (_sdkReady) return;
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(
        ageRestrictedTreatment: AdConfig.tagForChildDirectedTreatment
            ? AgeRestrictedTreatment.child
            : AgeRestrictedTreatment.unspecified,
        maxAdContentRating: MaxAdContentRating.pg,
      ),
    );
    await MobileAds.instance.initialize();
    _sdkReady = true;
    ready.value = true;
    _loadInterstitial();
    _loadAppOpen();
    WidgetsBinding.instance.addObserver(_Lifecycle());
  }

  /// True when the privacy options entry must be shown in Settings.
  static Future<bool> privacyOptionsRequired() async {
    if (!AdConfig.adsEnabled) return false;
    try {
      final s = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      return s == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  static Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy options: ${error.message}');
      });
    } catch (e) {
      debugPrint('Privacy options skipped: $e');
    }
  }

  // ── Interstitial ──
  static void _loadInterstitial() {
    if (!_sdkReady || _interstitialLoading || _interstitial != null) return;
    _interstitialLoading = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: request(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _interstitialLoading = false;
          _interstitialDelay = 0;
        },
        onAdFailedToLoad: (error) {
          _interstitialLoading = false;
          debugPrint('Interstitial failed (${error.code}): ${error.message}');
          if (_interstitialDelay < _backoff.length) {
            Future.delayed(_backoff[_interstitialDelay++], _loadInterstitial);
          }
        },
      ),
    );
  }

  /// Shows an interstitial at a natural break, at most once every 3 minutes.
  static void maybeShowInterstitial() {
    final ad = _interstitial;
    if (!_sdkReady || ad == null || _showing || ProService.isPro.value) return;
    // Quiet for the first minute, and never right after another full-screen ad.
    if (DateTime.now().difference(_launch) < const Duration(minutes: 1)) return;
    final closedAt = _lastFullScreenClosed;
    if (closedAt != null &&
        DateTime.now().difference(closedAt) < const Duration(minutes: 1)) {
      return;
    }
    final last = _lastInterstitial;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 3)) {
      return;
    }
    _showing = true;
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _showing = false;
        _lastInterstitial = DateTime.now();
        _lastFullScreenClosed = DateTime.now();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, error) {
        debugPrint(
          'Full-screen ad show failed (${error.code}): ${error.message}',
        );
        a.dispose();
        _showing = false;
        _loadInterstitial();
      },
    );
    ad.show();
  }

  // ── App open ──
  static void _loadAppOpen() {
    if (!_sdkReady || _appOpenLoading || _appOpen != null) return;
    _appOpenLoading = true;
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenUnitId,
      request: request(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpen = ad;
          _appOpenLoading = false;
          _appOpenLoadedAt = DateTime.now();
          _appOpenDelay = 0;
        },
        onAdFailedToLoad: (error) {
          _appOpenLoading = false;
          debugPrint('App open failed (${error.code}): ${error.message}');
          if (_appOpenDelay < _backoff.length) {
            Future.delayed(_backoff[_appOpenDelay++], _loadAppOpen);
          }
        },
      ),
    );
  }

  static void _showAppOpenOnResume() {
    final ad = _appOpen;
    if (!_sdkReady || ad == null || _showing || ProService.isPro.value) return;
    if (DateTime.now().difference(_launch) < const Duration(minutes: 1)) return;
    final paused = _pausedAt;
    if (paused == null ||
        DateTime.now().difference(paused) < const Duration(seconds: 15)) {
      return;
    }
    final closed = _lastFullScreenClosed;
    if (closed != null &&
        DateTime.now().difference(closed) < const Duration(minutes: 1)) {
      return;
    }
    final loaded = _appOpenLoadedAt;
    if (loaded != null &&
        DateTime.now().difference(loaded) > const Duration(hours: 4)) {
      ad.dispose();
      _appOpen = null;
      _loadAppOpen();
      return;
    }
    _showing = true;
    _appOpen = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _showing = false;
        _lastFullScreenClosed = DateTime.now();
        _loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (a, error) {
        debugPrint(
          'Full-screen ad show failed (${error.code}): ${error.message}',
        );
        a.dispose();
        _showing = false;
        _loadAppOpen();
      },
    );
    ad.show();
  }
}

class _Lifecycle extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      AdService._pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      AdService._showAppOpenOnResume();
    }
  }
}
