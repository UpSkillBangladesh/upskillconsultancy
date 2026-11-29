import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:upskill_consultancy/src/imports/core_imports.dart';
import 'package:upskill_consultancy/src/imports/packages_imports.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/auth_bloc.dart';

class LoginScreen extends StatefulWidget {
  final String? from;
  const LoginScreen({super.key, this.from});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignIn() async {
    try {
      final googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
      await googleSignIn.signOut().catchError((_) => null);
      final account = await googleSignIn.signIn();
      if (account == null) {
        // User canceled Google sign-in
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

    Future<void> handleLogin() async {
      if (!(_formKey.currentState?.validate() ?? false)) return;

      context.read<AuthBloc>().add(
        LoginRequested(
          context: context,
          email: _emailController.text.trim(),
          password: _passwordController.text,
        ),
      );
    }

    return _LoginView(
      from: widget.from,
      formKey: _formKey,
      emailController: _emailController,
      passwordController: _passwordController,
      obscurePassword: _obscurePassword,
      rememberMe: _rememberMe,
      isLoading: isLoading,
      onToggleObscure: () => setState(() => _obscurePassword = !_obscurePassword),
      onToggleRememberMe: (val) => setState(() => _rememberMe = val ?? false),
      onLogin: handleLogin,
      onGoogleSignIn: _handleGoogleSignIn,
      cs: cs,
      tt: tt,
    );
  }
}

class _LoginView extends StatelessWidget {
  const _LoginView({
    this.from,
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.rememberMe,
    required this.isLoading,
    required this.onToggleObscure,
    required this.onToggleRememberMe,
    required this.onLogin,
    required this.onGoogleSignIn,
    required this.cs,
    required this.tt,
  });

  final String? from;
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool rememberMe;
  final bool isLoading;
  final VoidCallback onToggleObscure;
  final ValueChanged<bool?> onToggleRememberMe;
  final VoidCallback onLogin;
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
                      // Welcome Back Title
                      Text(
                        'auth.log_in'.tr(),
                        textAlign: TextAlign.start,
                        style: tt.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'auth.log_in_subtitle'.tr(),
                        textAlign: TextAlign.start,
                        style: tt.bodyMedium?.copyWith(
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          fontSize: 13.5,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Login Form
                      Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                            const SizedBox(height: 14),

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
                            const SizedBox(height: 10),

                            // Remember Me Row
                            InkWell(
                              onTap: isLoading ? null : () => onToggleRememberMe(!rememberMe),
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: Checkbox(
                                        value: rememberMe,
                                        onChanged: isLoading ? null : onToggleRememberMe,
                                        activeColor: const Color(0xFF2BA2DD),
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'auth.remember_me'.tr(),
                                      style: tt.bodySmall?.copyWith(
                                        color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Gradient Sign In Button
                            AppButton(
                              label: 'auth.sign_in'.tr(),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2BA2DD), Color(0xFF1E88C7)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              isLoading: isLoading,
                              isFullWidth: true,
                              height: ButtonSize.large,
                              onPressed: isLoading ? null : onLogin,
                              prefixIcon: const Icon(IconsaxPlusLinear.login_1, size: 18, color: Colors.white),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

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

                      const SizedBox(height: 18),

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

                      const SizedBox(height: 22),

                      // Sign Up Link
                      Center(
                        child: InkWell(
                          onTap: () {
                            context.push(AppRoutes.signup);
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                            child: RichText(
                              text: TextSpan(
                                text: 'auth.dont_have_account'.tr(),
                                style: tt.bodyMedium?.copyWith(
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                  fontSize: 14,
                                ),
                                children: const [
                                  TextSpan(
                                    text: 'Sign Up',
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
