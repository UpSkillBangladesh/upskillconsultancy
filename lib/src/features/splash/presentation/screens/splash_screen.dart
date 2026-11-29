import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/services/storage_service.dart';
import 'package:upskill_consultancy/src/shared/app_assets.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lottieController;
  late final Animation<double> _fadeAnimation;
  Timer? _fallbackTimer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    // Dismiss the native launch splash screen so Flutter's animated splash is displayed
    FlutterNativeSplash.remove();

    _lottieController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000), // Default matches uc_splash.json (90 frames @ 30fps)
    );

    _fadeAnimation = CurvedAnimation(
      parent: _lottieController,
      curve: const Interval(0, 0.15, curve: Curves.easeIn),
    );

    _lottieController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        // Hold on the fully revealed logo for a brief moment before navigating
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) _navigateNext();
        });
      }
    });

    // Safety fallback timer in case composition loading is interrupted
    _fallbackTimer = Timer(const Duration(milliseconds: 4500), () {
      if (mounted && !_hasNavigated) {
        _navigateNext();
      }
    });
  }

  Future<void> _navigateNext() async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _fallbackTimer?.cancel();

    final hasCompletedOnboarding =
        StorageService.instance.getBool('has_completed_onboarding') ?? false;
    final token = StorageService.instance.getString('uc_auth_token') ?? '';
    final userRaw = StorageService.instance.getString('uc_auth_user_data') ?? '';

    if (!hasCompletedOnboarding) {
      // 1. First time launch -> show Onboarding
      context.go(AppRoutes.onboarding);
    } else if (token.isNotEmpty || userRaw.isNotEmpty) {
      // 2. User has active token / session in local storage -> navigate directly to Home
      context.go(AppRoutes.home);
    } else {
      // 3. Subsequent launch without active session -> navigate directly to Login
      context.go('${AppRoutes.login}?from=splash');
    }
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _lottieController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? UCColors.backgroundDark : Colors.white,
      body: SizedBox.expand(
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Balanced & elegant size (~65% screen width, around 250px on standard mobile)
                final size = (constraints.maxWidth * 0.65).clamp(220.0, 360.0);
                return SizedBox(
                  width: size,
                  height: size,
                  child: Lottie.asset(
                    isDark
                        ? 'assets/lottie/uc_splash_dark.json'
                        : 'assets/lottie/uc_splash.json',
                    controller: _lottieController,
                    fit: BoxFit.contain,
                    onLoaded: (composition) {
                      _lottieController
                        ..duration = composition.duration
                        ..forward();
                    },
                    errorBuilder: (context, error, stackTrace) {
                      _fallbackTimer?.cancel();
                      _fallbackTimer = Timer(const Duration(milliseconds: 2000), () {
                        if (mounted) _navigateNext();
                      });
                      return Image.asset(
                        isDark ? AppAssets.ucIconDark : AppAssets.logo,
                        fit: BoxFit.contain,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
