import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upskill_consultancy/src/features/splash/presentation/screens/splash_screen.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/services/storage_service.dart';
import 'package:upskill_consultancy/src/shared/app_assets.dart';

Widget _buildSplashTestApp() {
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const Scaffold(body: Text('onboarding')),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => Scaffold(
          body: Text('login:${state.uri.queryParameters['from']}'),
        ),
      ),
    ],
  );

  return MaterialApp.router(routerConfig: router);
}

void main() {
  testWidgets('SplashScreen renders uc_splash_logo and navigates to onboarding after 1s',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.instance.init();

    await tester.pumpWidget(_buildSplashTestApp());

    final imageFinder = find.byType(Image);
    expect(imageFinder, findsOneWidget);
    final imageWidget = tester.widget<Image>(imageFinder);
    expect(
      (imageWidget.image as AssetImage).assetName,
      AppAssets.splashLogo,
    );

    // Still on splash before 1 second elapses.
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('onboarding'), findsNothing);

    // Navigates once 1 second completes.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('onboarding'), findsOneWidget);
  });

  testWidgets('SplashScreen navigates to home when auth token exists',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'has_completed_onboarding': true,
      'uc_auth_token': 'sample-token',
    });
    await StorageService.instance.init();

    await tester.pumpWidget(_buildSplashTestApp());
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('SplashScreen navigates to login when onboarding completed without session',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'has_completed_onboarding': true,
    });
    await StorageService.instance.init();

    await tester.pumpWidget(_buildSplashTestApp());
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('login:splash'), findsOneWidget);
  });
}
