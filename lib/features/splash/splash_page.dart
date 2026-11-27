import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../onboarding/onboarding_page.dart';

/// Standardized boot screen: brand mark, progress bar, localized status
/// texts, and a minimum 1.8 s delay before landing on Home.
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  String _statusKey = 'splashPreparing';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    _controller.addListener(() {
      final v = _controller.value;
      final key = v < 0.4
          ? 'splashPreparing'
          : v < 0.85
              ? 'splashLoadingData'
              : 'splashReady';
      if (key != _statusKey && mounted) setState(() => _statusKey = key);
    });

    // Minimum boot delay keeps the brand moment readable (RoidNet standard).
    Future.delayed(const Duration(milliseconds: 1800), () async {
      final route = await _firstRoute();
      if (mounted) context.go(route);
    });
  }

  /// First launch with no circles goes through onboarding. People who already
  /// have circles never see it.
  Future<String> _firstRoute() async {
    try {
      if (ref.read(appProvider).circles.isNotEmpty) return '/home';
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(kOnboardedKey) ?? false) return '/home';
      return '/onboarding';
    } catch (_) {
      return '/home';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(
                  Icons.groups_rounded,
                  size: 52,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                context.tr('appName'),
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => LinearProgressIndicator(
                  value: _controller.value,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(_statusKey),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
