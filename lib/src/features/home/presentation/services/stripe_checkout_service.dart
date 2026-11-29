import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:upskill_consultancy/src/config/app_config.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/session_bloc.dart';
import 'package:upskill_consultancy/src/features/home/presentation/screens/wix_checkout_webview_page.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/repositories/my_learning_repository_impl.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/shared/helpers/show_toast.dart';
import 'package:upskill_consultancy/src/utils/logger.dart';

/// Direct Stripe Checkout Service
///
/// Initiates Stripe payments without showing intermediate modal sheets or dropdowns.
/// Directly loads the Stripe checkout page in the in-app secure webview.
class StripeCheckoutService {
  static Future<bool> openCheckout({
    required BuildContext context,
    required String planId,
    required String planName,
    required String planPrice,
    String? courseId,
    String? courseTitle,
  }) async {
    final sessionBloc = context.read<SessionBloc>();
    final sessionState = sessionBloc.state;
    final isAuthenticated =
        sessionState.status == SessionStatus.authenticated && sessionState.user != null;

    if (!isAuthenticated) {
      context.push(AppRoutes.login);
      return false;
    }

    final user = sessionState.user!;
    final userEmail = user.email;
    final memberId = user.id;

    // Show a clean loading indicator
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFF6366F1),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  'Opening Stripe Checkout...',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    String? checkoutUrl;

    // Create Stripe checkout session securely via backend endpoint
    try {
      final res = await AppConfig.dio.post<dynamic>(
        '/createStripeSession',
        data: {
          'planName': planName,
          'price': planPrice,
          'email': userEmail,
          'memberId': memberId,
          'planId': planId,
          'courseId': courseId ?? '',
          'courseTitle': courseTitle ?? '',
        },
      );
      if (res.data is Map &&
          res.data['success'] == true &&
          res.data['checkoutUrl'] != null) {
        checkoutUrl = res.data['checkoutUrl'].toString();
      }
    } catch (err) {
      AppLogger.warning('Stripe Session Error: $err');
    }

    // Dismiss loading dialog
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    if (checkoutUrl == null) {
      if (context.mounted) {
        showGlobalToast(
          message: 'Unable to initiate payment session. Please try again.',
          status: 'error',
        );
      }
      return false;
    }

    if (!context.mounted) return false;

    // Directly open Stripe Checkout page in WebView
    final success = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WixCheckoutWebviewPage(
          args: WixCheckoutArgs(
            checkoutUrl: checkoutUrl!,
            title: '$planName Checkout',
            planName: planName,
            planPrice: planPrice.startsWith(r'$') ? planPrice : '\$$planPrice',
            planId: planId,
            courseId: courseId,
            courseTitle: courseTitle,
          ),
        ),
      ),
    );

    if (success ?? false) {
      if (!context.mounted) return true;

      // Update session state with subscription
      sessionBloc.add(
        SessionSubscribeRequested(
          planId: planId,
          planName: planName,
        ),
      );

      // If course context is present, enroll in course
      if (courseId != null && courseId.isNotEmpty) {
        sessionBloc.add(SessionEnrollCourseRequested(courseId));
        await MyLearningRepositoryImpl().enrollInCourse(
          courseId: courseId,
          courseTitle: courseTitle ?? 'UpSkill Training Program',
          courseCategory: 'Academia',
          instructor: 'UpSkill Expert Faculty',
          totalModules: 12,
          planName: planName,
          planPrice: planPrice,
          planId: planId,
        );
      }

      sessionBloc.add(const SessionCheckRequested());

      if (context.mounted) {
        showGlobalToast(
          message: 'Payment Successful! Enrolled in $planName.',
          status: 'success',
        );
        context.go(AppRoutes.myLearning);
      }
      return true;
    }

    return false;
  }
}
