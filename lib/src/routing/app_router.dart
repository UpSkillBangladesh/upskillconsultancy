import 'package:go_router/go_router.dart';
import 'package:upskill_consultancy/src/routing/global_navigator.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/routing/main_shell_scaffold.dart';

import 'package:upskill_consultancy/src/features/splash/presentation/screens/splash_screen.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/screens/login_screen.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/screens/signup_screen.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/screens/edit_profile_screen.dart';

import 'package:upskill_consultancy/src/features/home/presentation/screens/home_page.dart';
import 'package:upskill_consultancy/src/features/courses/data/models/course_model.dart';
import 'package:upskill_consultancy/src/features/courses/presentation/screens/courses_page.dart';
import 'package:upskill_consultancy/src/features/courses/presentation/screens/course_details_page.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/models/enrollment_model.dart';
import 'package:upskill_consultancy/src/features/my_learning/presentation/screens/my_learning_page.dart';
import 'package:upskill_consultancy/src/features/my_learning/presentation/screens/program_learning_details_page.dart';
import 'package:upskill_consultancy/src/features/services/data/models/service_model.dart';
import 'package:upskill_consultancy/src/features/services/presentation/screens/services_page.dart';
import 'package:upskill_consultancy/src/features/services/presentation/screens/service_details_page.dart';
import 'package:upskill_consultancy/src/features/dashboard/presentation/screens/dashboard_page.dart';
import 'package:upskill_consultancy/src/features/onboarding/presentation/screens/onboarding_page.dart';
import 'package:upskill_consultancy/src/features/home/presentation/screens/membership_screen.dart';
import 'package:upskill_consultancy/src/features/career/presentation/screens/careers_page.dart';
import 'package:upskill_consultancy/src/features/career/presentation/screens/career_form_page.dart';
import 'package:upskill_consultancy/src/features/home/presentation/screens/wix_checkout_webview_page.dart';

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: AppRoutes.splash,
  routes: <RouteBase>[
    GoRoute(
      path: AppRoutes.splash,
      name: 'splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      name: 'onboarding',
      builder: (context, state) => const OnboardingPage(),
    ),
    GoRoute(
      path: AppRoutes.membership,
      name: 'membership',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        final courseId = extra?['courseId'] as String? ?? state.uri.queryParameters['courseId'];
        final courseTitle = extra?['courseTitle'] as String? ?? state.uri.queryParameters['courseTitle'];
        return MembershipScreen(courseId: courseId, courseTitle: courseTitle);
      },
    ),
    GoRoute(
      path: AppRoutes.wixCheckout,
      name: 'wix-checkout',
      builder: (context, state) {
        final args = state.extra as WixCheckoutArgs? ??
            WixCheckoutArgs(
              checkoutUrl: state.uri.queryParameters['url'] ?? 'https://www.upskillconsultancy.com/pricing-plans/list',
              title: state.uri.queryParameters['title'] ?? 'Wix Secure Checkout',
            );
        return WixCheckoutWebviewPage(args: args);
      },
    ),
    GoRoute(
      path: AppRoutes.careers,
      name: 'careers',
      builder: (context, state) => const CareersPage(),
    ),
    GoRoute(
      path: AppRoutes.careerForm,
      name: 'career-form',
      builder: (context, state) {
        final role = state.uri.queryParameters['role'] ?? state.extra as String?;
        return CareerFormPage(initialRole: role);
      },
    ),
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      builder: (context, state) {
        final from = state.uri.queryParameters['from'] ?? state.extra as String?;
        return LoginScreen(from: from);
      },
    ),
    GoRoute(
      path: AppRoutes.signup,
      name: 'signup',
      builder: (context, state) {
        final from = state.uri.queryParameters['from'] ?? state.extra as String?;
        return SignupScreen(from: from);
      },
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: 'forgotPassword',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.editProfile,
      name: 'editProfile',
      builder: (context, state) => const EditProfileScreen(),
    ),
    GoRoute(
      path: AppRoutes.courseDetail,
      name: 'courseDetail',
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        final course = state.extra as CourseModel?;
        return CourseDetailsPage(courseId: id, initialCourse: course);
      },
    ),
    GoRoute(
      path: AppRoutes.programLearning,
      name: 'programLearning',
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        final enrollment = state.extra as EnrollmentModel?;
        return ProgramLearningDetailsPage(programId: id, enrollment: enrollment);
      },
    ),
    GoRoute(
      path: AppRoutes.serviceDetail,
      name: 'serviceDetail',
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        final service = state.extra as ServiceModel?;
        return ServiceDetailsPage(serviceId: id, initialService: service);
      },
    ),

    // Bottom Navigation Shell with persistent state
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainShellScaffold(navigationShell: navigationShell);
      },
      branches: [
        // Tab 0: Home
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              name: 'home',
              builder: (context, state) => const HomePage(),
            ),
          ],
        ),

        // Tab 1: Courses
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.courses,
              name: 'courses',
              builder: (context, state) => const CoursesPage(),
            ),
          ],
        ),

        // Tab 2: My Learning (Center Floating Action Button)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.myLearning,
              name: 'myLearning',
              builder: (context, state) => const MyLearningPage(),
            ),
          ],
        ),

        // Tab 3: Services
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.services,
              name: 'services',
              builder: (context, state) {
                final category = state.uri.queryParameters['category'] ?? state.extra as String?;
                return ServicesPage(initialCategory: category);
              },
            ),
          ],
        ),

        // Tab 4: Dashboard
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              name: 'dashboard',
              builder: (context, state) => const DashboardPage(),
            ),
          ],
        ),
      ],
    ),
  ],
);
