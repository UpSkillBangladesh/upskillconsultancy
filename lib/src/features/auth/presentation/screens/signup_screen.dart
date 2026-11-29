import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:upskill_consultancy/src/imports/core_imports.dart';
import 'package:upskill_consultancy/src/imports/packages_imports.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/auth_bloc.dart';

class SignupScreen extends StatefulWidget {
  final String? from;
  const SignupScreen({super.key, this.from});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignIn() async {
    try {
      final googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
      await googleSignIn.signOut().catchError((_) => null);
      final account = await googleSignIn.signIn();
      if (account == null) {
        // User canceled Google prompt
        return;
      }
      if (mounted) {
        context.read<AuthBloc>().add(
          GoogleLoginRequested(
            context: context,
            email: account.email,
            name: account.displayName ??
                (account.email.contains('@') ? account.email.split('@').first : 'Google Student'),
            photoUrl: account.photoUrl,
            googleId: account.id,
          ),
        );
      }
    } catch (e) {
      AppLogger.error('Google Sign-In Exception: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Google sign-in could not be completed: ${e.toString().split('\n').first}',
              style: const TextStyle(fontSize: 13),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select((AuthBloc bloc) => bloc.state.isLoading);
    final cs = context.theme.colorScheme;
    final tt = context.theme.textTheme;

    Future<void> handleSignup() async {
      if (!(_formKey.currentState?.validate() ?? false)) return;

      context.read<AuthBloc>().add(
        SignUpRequested(
          context: context,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        ),
      );
    }

    return _SignupView(
      from: widget.from,
      formKey: _formKey,
      nameController: _nameController,
      emailController: _emailController,
      passwordController: _passwordController,
      confirmPasswordController: _confirmPasswordController,
      obscurePassword: _obscurePassword,
      obscureConfirmPassword: _obscureConfirmPassword,
      isLoading: isLoading,
      onToggleObscure: () => setState(() => _obscurePassword = !_obscurePassword),
      onToggleConfirmObscure: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
      onSignup: handleSignup,
      onGoogleSignIn: _handleGoogleSignIn,
      cs: cs,
      tt: tt,
    );
  }
}

class _SignupView extends StatelessWidget {
  const _SignupView({
    this.from,
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.obscurePassword,
    required this.obscureConfirmPassword,
    required this.isLoading,
    required this.onToggleObscure,
    required this.onToggleConfirmObscure,
    required this.onSignup,
    required this.onGoogleSignIn,
    required this.cs,
    required this.tt,
  });

  final String? from;
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final bool isLoading;
  final VoidCallback onToggleObscure;
  final VoidCallback onToggleConfirmObscure;
  final VoidCallback onSignup;
  final VoidCallback onGoogleSignIn;
  final ColorScheme cs;
  final TextTheme tt;

  @override
  Widget build(BuildContext context) {
    final isDark = context.theme.brightness == Brightness.dark;
    final isExplore = from == 'onboarding' || from == 'splash' || from == null || !context.canPop();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF12161A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 16,
        toolbarHeight: 64,
        title: const AppBrandLogo(
          orientation: Axis.horizontal,
          logoSize: 36,
          fontSize: 20,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: InkWell(
                onTap: () => context.go(AppRoutes.home),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      width: 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isExplore ? IconsaxPlusLinear.discover : IconsaxPlusLinear.home_2,
                        size: 16,
                        color: const Color(0xFF2BA2DD),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isExplore ? 'Explore' : 'Home',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 32).clamp(0, double.infinity),
                    maxWidth: 440,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Create Account Title
                      Text(
                        'auth.create_account'.tr(),
                        textAlign: TextAlign.start,
                        style: tt.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'auth.create_account_subtitle'.tr(),
                        textAlign: TextAlign.start,
                        style: tt.bodyMedium?.copyWith(
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          fontSize: 13.5,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Signup Form
                      Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Name Field
                            AppTextField(
                              controller: nameController,
                              enabled: !isLoading,
                              textCapitalization: TextCapitalization.words,
                              label: 'auth.name'.tr(),
                              hintText: 'John Doe',
                              borderRadius: BorderRadius.circular(10),
                              prefixIcon: const Icon(IconsaxPlusLinear.user),
                              validator: (v) {
                                if (AppUtils.isBlank(v)) {
                                  return 'auth.name_required'.tr();
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),

                            // Email Field
                            AppTextField(
                              controller: emailController,
                              enabled: !isLoading,
                              keyboardType: TextInputType.emailAddress,
                              label: 'auth.email'.tr(),
                              hintText: 'name@example.com',
                              borderRadius: BorderRadius.circular(10),
                              prefixIcon: const Icon(IconsaxPlusLinear.sms),
                              validator: (v) {
                                if (AppUtils.isBlank(v)) {
                                  return 'auth.email_required'.tr();
                                }
                                if (!AppUtils.isValidEmail(v!)) {
                                  return 'auth.email_invalid'.tr();
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),

                            // Password Field
                            AppTextField(
                              controller: passwordController,
                              enabled: !isLoading,
                              label: 'auth.password'.tr(),
                              hintText: '••••••••',
                              obscureText: obscurePassword,
                              borderRadius: BorderRadius.circular(10),
                              prefixIcon: const Icon(IconsaxPlusLinear.lock),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  obscurePassword
                                      ? IconsaxPlusLinear.eye_slash
                                      : IconsaxPlusLinear.eye,
                                  size: 20,
                                ),
                                onPressed: onToggleObscure,
                              ),
                              validator: (v) {
                                if (AppUtils.isBlank(v)) {
                                  return 'auth.password_required'.tr();
                                }
                                if (v!.length < 6) {
                                  return 'auth.password_too_short'.tr();
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),

                            // Confirm Password Field
                            AppTextField(
                              controller: confirmPasswordController,
                              enabled: !isLoading,
                              label: 'auth.confirm_password'.tr(),
                              hintText: '••••••••',
                              obscureText: obscureConfirmPassword,
                              borderRadius: BorderRadius.circular(10),
                              prefixIcon: const Icon(IconsaxPlusLinear.lock_1),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  obscureConfirmPassword
                                      ? IconsaxPlusLinear.eye_slash
                                      : IconsaxPlusLinear.eye,
                                  size: 20,
                                ),
                                onPressed: onToggleConfirmObscure,
                              ),
                              validator: (v) {
                                if (AppUtils.isBlank(v)) {
                                  return 'auth.confirm_password_required'.tr();
                                }
                                if (v != passwordController.text) {
                                  return 'auth.passwords_do_not_match'.tr();
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 20),

                            // Gradient Create Account Button
                            AppButton(
                              label: 'auth.create_account_button'.tr(),
                              gradient: const LinearGradient(
                            colors: [Color(0xFF2BA2DD), Color(0xFF1E88C7)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          isLoading: isLoading,
                          isFullWidth: true,
                          height: ButtonSize.large,
                          onPressed: isLoading ? null : onSignup,
                          prefixIcon: const Icon(IconsaxPlusLinear.user_add, size: 18, color: Colors.white),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Divider OR
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          'OR',
                          style: tt.bodySmall?.copyWith(
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Continue with Google Button
                  InkWell(
                    onTap: isLoading ? null : onGoogleSignIn,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: double.infinity,
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            AppAssets.googleLogo,
                            height: 22,
                            width: 22,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Continue with Google',
                            style: GoogleFonts.inter(
                              color: cs.onSurface,
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Already Have Account Link
                  Center(
                    child: InkWell(
                      onTap: () {
                        context.push(AppRoutes.login);
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        child: RichText(
                          text: TextSpan(
                            text: 'auth.already_have_account'.tr(),
                            style: tt.bodyMedium?.copyWith(
                              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                              fontSize: 14,
                            ),
                            children: const [
                              TextSpan(
                                text: 'Sign In',
                                style: TextStyle(
                                  color: Color(0xFF2BA2DD),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
