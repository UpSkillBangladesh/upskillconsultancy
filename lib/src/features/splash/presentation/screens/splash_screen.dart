import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/services/storage_service.dart';
import 'package:upskill_consultancy/src/shared/app_assets.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';

/// Full-screen launch splash displaying the static UC logo for 1 second.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.duration = const Duration(seconds: 1),
  });

  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _navigationTimer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _navigationTimer = Timer(widget.duration, _navigateNext);
  }

  void _navigateNext() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final hasCompletedOnboarding =
        StorageService.instance.getBool('has_completed_onboarding') ?? false;
    final token = StorageService.instance.getString('uc_auth_token') ?? '';
    final userRaw =
        StorageService.instance.getString('uc_auth_user_data') ?? '';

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
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor =
        isDark ? UCColors.backgroundDark : UCColors.surfaceLight;
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: backgroundColor,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: SizedBox.expand(
          child: Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final shortestSide = constraints.biggest.shortestSide;
                final logoSize = (shortestSide * 0.72).clamp(220.0, 420.0);
                return SizedBox(
                  width: logoSize,
                  height: logoSize,
                  child: Image.asset(
                    AppAssets.splashLogo,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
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
