import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/session_bloc.dart';
import 'package:upskill_consultancy/src/features/home/data/models/membership_plan_model.dart';
import 'package:upskill_consultancy/src/features/home/data/repositories/plans_repository.dart';
import 'package:upskill_consultancy/src/features/home/presentation/services/stripe_checkout_service.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/shared/widgets/app_brand_logo.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';

/// Membership & Pricing Plans Screen designed to match the UpSkill Consultancy Wix website:
/// - Main Header: "Choose your pricing plan"
/// - Dynamic Plans fetched strictly from Wix PaidPlans API (`/_functions/plans`)
/// - Exact website card design: Plan Name, Bold Price, Tagline, and "Buy Now" button
/// - Fixed persistent Bottom Bar with "Create Account" and "Log In" buttons (fixed at the bottom)
class MembershipScreen extends StatefulWidget {
  final String? courseId;
  final String? courseTitle;

  const MembershipScreen({
    super.key,
    this.courseId,
    this.courseTitle,
  });

  @override
  State<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends State<MembershipScreen> {
  final _plansRepo = PlansRepositoryImpl();
  List<MembershipPlanModel> _plans = MembershipPlanModel.defaultPlans;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPlans();
  }

  Future<void> _fetchPlans() async {
    setState(() => _isLoading = true);
    final result = await _plansRepo.getPlans();
    if (!mounted) return;

    result.fold(
      (_) {
        setState(() {
          _plans = MembershipPlanModel.defaultPlans;
          _isLoading = false;
        });
      },
      (plans) {
        setState(() {
          _plans = plans.isNotEmpty ? plans : MembershipPlanModel.defaultPlans;
          _isLoading = false;
        });
      },
    );
  }

  Future<void> _handleBuyNow(MembershipPlanModel plan) async {
    // Directly launch Stripe checkout (no intermediate dropdown or modal sheet)
    await StripeCheckoutService.openCheckout(
      context: context,
      planId: plan.id,
      planName: plan.name,
      planPrice: plan.price,
      courseId: widget.courseId,
      courseTitle: widget.courseTitle,
    );
  }

  void _openCreateAccount() {
    context.push(AppRoutes.signup);
  }

  void _openLogin() {
    context.push(AppRoutes.login);
  }

  void _proceedToHome() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor =
        isDark ? UCColors.backgroundDark : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 20,
        title: const Align(
          alignment: Alignment.centerLeft,
          child: AppBrandLogo(
            orientation: Axis.horizontal,
            logoSize: 34,
            fontSize: 19,
            mainAxisAlignment: MainAxisAlignment.start,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _proceedToHome,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Skip',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    IconsaxPlusLinear.arrow_right_3,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          color: UCColors.primary,
          onRefresh: _fetchPlans,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 8),

                if (widget.courseTitle != null && widget.courseTitle!.isNotEmpty) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: UCColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: UCColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(IconsaxPlusBold.book_1, size: 18, color: UCColors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Enrolling In Program:',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: UCColors.primary,
                                ),
                              ),
                              Text(
                                widget.courseTitle!,
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Top Heading: Flexible Program Tuition
                Text(
                  'Program Tuition\n& Payment Options',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                    letterSpacing: -0.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  'Choose the payment plan that fits your career path. Full curriculum, live mentorship, and certificates included.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),

                const SizedBox(height: 24),

                // Loading Shimmer or Rendered Cards
                if (_isLoading) ...[
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: CircularProgressIndicator(color: UCColors.primary),
                    ),
                  ),
                ] else ...[
                  // Render pricing plan cards matching exact website style
                  ..._plans.map((plan) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: _buildPricingCard(
                        plan: plan,
                        isDark: isDark,
                        colorScheme: colorScheme,
                      ),
                    );
                  }),
                ],

                // Padding at bottom of scrollable content
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),

      // Fixed Bottom Actions Bar for unauthenticated users (Login & Sign up)
      bottomNavigationBar: BlocBuilder<SessionBloc, SessionState>(
        builder: (context, state) {
          final isAuthenticated =
              state.status == SessionStatus.authenticated && state.user != null;

          if (isAuthenticated) {
            return const SizedBox.shrink();
          }

          return Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: isDark ? UCColors.surfaceDark : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. "Create Account" Button fixed at bottom (White background)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        foregroundColor: colorScheme.onSurface,
                        side: BorderSide(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                          width: 1,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: isDark ? 0 : 0.5,
                        shadowColor: Colors.black12,
                      ),
                      onPressed: _openCreateAccount,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(IconsaxPlusLinear.user_add, size: 18, color: UCColors.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Create Account',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // 2. Secondary Action: "Already a member? Log In" Button fixed at bottom
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _openLogin,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Already a member? ',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'Log in',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: UCColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Pricing card strictly matching the Wix website design from screenshot
  Widget _buildPricingCard({
    required MembershipPlanModel plan,
    required bool isDark,
    required ColorScheme colorScheme,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? UCColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Badge if ribbon present in backend
          if (plan.badge != null && plan.badge!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF223B73).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF223B73).withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                plan.badge!,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF223B73),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Plan Title (e.g. "Academic Unlimited")
          Text(
            plan.name,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 18),

          // Price Row with Superscript Dollar sign
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r'$',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                plan.price == '3000'
                    ? '3,000'
                    : (plan.price == '1000' ? '1,000' : plan.price),
                style: GoogleFonts.poppins(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                  height: 1,
                  letterSpacing: -1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tagline (e.g. "Paid in full" / "Pay over 3 months" / "Pay over 6 months")
          Text(
            plan.tagline,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),

          // Feature Inclusions List (only if provided in exact backend response)
          if (plan.features.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 14),
            ...plan.features.map(
              (feature) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: Color(0xFF223B73),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feature,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 26),

          // Buy Now Action Button (Dark Navy Blue matching website)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF223B73), // UC Navy Blue
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4), // Crisp rectangular border matching Wix
                ),
              ),
              onPressed: () => _handleBuyNow(plan),
              child: Text(
                'Enroll with Plan',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
