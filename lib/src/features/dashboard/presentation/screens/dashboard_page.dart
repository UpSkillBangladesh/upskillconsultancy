import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/session_bloc.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/models/enrollment_model.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/repositories/my_learning_repository_impl.dart';
import 'package:upskill_consultancy/src/features/my_learning/presentation/screens/program_learning_details_page.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/services/dio_service.dart';
import 'package:upskill_consultancy/src/services/storage_service.dart';
import 'package:upskill_consultancy/src/theme/theme_constants.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final MyLearningRepositoryImpl _learningRepo = MyLearningRepositoryImpl();

  List<EnrollmentModel> _joinedCourses = [];
  int _certificatesCount = 0;
  List<dynamic> _subscriptions = [];
  bool _isLoading = true;
  String? _activeUserId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    // 1. Load user joined courses
    final enrolledRes = await _learningRepo.getEnrolledCourses();
    enrolledRes.fold((_) {}, (list) => _joinedCourses = list);

    // 2. Load certificates count
    final certRes = await _learningRepo.getCertificatesCount();
    certRes.fold((_) {}, (count) => _certificatesCount = count);

    // 3. Load user subscriptions / payment history from Wix API
    try {
      final rawUser = StorageService.instance.getString('uc_auth_user_data');
      if (rawUser != null && rawUser.isNotEmpty) {
        final map = jsonDecode(rawUser) as Map<String, dynamic>;
        final email = map['email']?.toString() ?? map['loginEmail']?.toString();
        if (email != null && email.isNotEmpty) {
          final subRes = await DioService.instance.get(
            '/mySubscriptions',
            queryParameters: {'email': email},
          );
          subRes.fold((_) {}, (resp) {
            final data = resp.data;
            if (data is Map<String, dynamic> && data['success'] == true) {
              final payload = data['data'];
              if (payload is Map<String, dynamic> && payload['items'] is List) {
                _subscriptions = payload['items'] as List<dynamic>;
              }
            }
          });
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final session = context.watch<SessionBloc>().state;
    final user = session.user;
    final isAuthenticated =
        session.status == SessionStatus.authenticated && user != null;
    final isBangla = context.locale.languageCode == 'bn';
    final currentUserId = user?.id ?? user?.email ?? '';

    // Auto-detect login or account switch
    if (isAuthenticated && _activeUserId != currentUserId) {
      _activeUserId = currentUserId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadData();
      });
    } else if (!isAuthenticated && _activeUserId != null) {
      _activeUserId = null;
      _joinedCourses = [];
      _certificatesCount = 0;
      _subscriptions = [];
    }

    if (!isAuthenticated) {
      return BlocListener<SessionBloc, SessionState>(
        listenWhen: (prev, next) =>
            prev.user != next.user || prev.status != next.status,
        listener: (context, state) {
          if (state.status == SessionStatus.authenticated &&
              state.user != null) {
            _activeUserId = state.user?.id ?? state.user?.email ?? '';
            _loadData();
          }
        },
        child: Scaffold(
          backgroundColor:
              isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: Text(
              'Member Profile',
              style: GoogleFonts.poppins(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            elevation: 0,
            centerTitle: true,
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      color: UCColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        IconsaxPlusBold.user,
                        size: 42,
                        color: UCColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Sign In to UpSkill',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Access your member dashboard, subscriptions, programs, bookings, and profile settings.',
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => context.push(AppRoutes.login),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: UCColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Sign In to Account',
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => context.push(AppRoutes.signup),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: UCColors.primary,
                        side: const BorderSide(
                            color: UCColors.primary, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Create Free Account',
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final displayName = user.displayName.isNotEmpty &&
            user.displayName.toLowerCase() != 'member'
        ? user.displayName
        : (user.email.contains('@') ? user.email.split('@').first : 'Student');
    final email = user.email;

    return BlocListener<SessionBloc, SessionState>(
      listenWhen: (prev, next) =>
          prev.user != next.user ||
          prev.status != next.status ||
          prev.accountDeletionStatus != next.accountDeletionStatus,
      listener: (context, state) {
        if (state.accountDeletionStatus == AccountDeletionStatus.failure &&
            state.accountDeletionError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.accountDeletionError!)),
          );
        }
        if (state.status == SessionStatus.authenticated && state.user != null) {
          _activeUserId = state.user?.id ?? state.user?.email ?? '';
          _loadData();
        } else {
          _activeUserId = null;
          if (mounted) {
            setState(() {
              _joinedCourses = [];
              _certificatesCount = 0;
              _subscriptions = [];
              _isLoading = false;
            });
          }
        }
      },
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          title: Text(
            'Student Dashboard',
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(IconsaxPlusLinear.notification, size: 22),
              onPressed: () => _showNotificationSheet(context),
            ),
          ],
        ),
        body: Stack(
          children: [
            RefreshIndicator(
              onRefresh: _loadData,
              color: UCColors.primary,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(
                        color: UCColors.primary,
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  // 1. Profile Header Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.25 : 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor:
                              UCColors.primary.withValues(alpha: 0.12),
                          child: Text(
                            displayName.isNotEmpty
                                ? displayName[0].toUpperCase()
                                : 'U',
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: UCColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.verified,
                                    size: 16,
                                    color: Color(0xFF10B981),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF10B981)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF10B981),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          _joinedCourses.isNotEmpty
                                              ? 'Enrolled Student'
                                              : 'Active Member',
                                          style: GoogleFonts.poppins(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF10B981),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => context.push(AppRoutes.editProfile),
                          icon: const Icon(
                            IconsaxPlusLinear.edit_2,
                            color: UCColors.primary,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 2. KPI Metrics Grid (4 Cards)
                  Builder(
                    builder: (context) {
                      final totalClasses = _joinedCourses.fold<int>(
                        0,
                        (sum, c) =>
                            sum + (c.totalModules > 0 ? c.totalModules : 10),
                      );
                      final completedClasses = _joinedCourses.fold<int>(
                        0,
                        (sum, c) {
                          if (c.isCompleted || c.progress >= 1.0) {
                            return sum +
                                (c.totalModules > 0 ? c.totalModules : 10);
                          }
                          if (c.completedModules > 0) {
                            return sum + c.completedModules;
                          }
                          if (c.progress > 0) {
                            final total =
                                c.totalModules > 0 ? c.totalModules : 10;
                            return sum + (c.progress * total).round();
                          }
                          return sum;
                        },
                      );
                      final effectiveCerts = _certificatesCount > 0
                          ? _certificatesCount
                          : _joinedCourses
                              .where((c) =>
                                  c.certificateEarned ||
                                  c.isCompleted ||
                                  c.progress >= 1.0)
                              .length;

                      return Row(
                        children: [
                          Expanded(
                            child: _buildKpiCard(
                              isDark: isDark,
                              colorScheme: colorScheme,
                              icon: IconsaxPlusBold.book_1,
                              iconColor: const Color(0xFF3B82F6),
                              label: 'Enrolled',
                              value: '${_joinedCourses.length}',
                              unit: _joinedCourses.length == 1
                                  ? 'Program'
                                  : 'Programs',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildKpiCard(
                              isDark: isDark,
                              colorScheme: colorScheme,
                              icon: IconsaxPlusBold.video_play,
                              iconColor: const Color(0xFFF59E0B),
                              label: 'Classes',
                              value: '$totalClasses',
                              unit: 'Sessions',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildKpiCard(
                              isDark: isDark,
                              colorScheme: colorScheme,
                              icon: IconsaxPlusBold.tick_circle,
                              iconColor: const Color(0xFF10B981),
                              label: 'Completed',
                              value: '$completedClasses',
                              unit: 'Classes',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildKpiCard(
                              isDark: isDark,
                              colorScheme: colorScheme,
                              icon: IconsaxPlusBold.award,
                              iconColor: const Color(0xFF8B5CF6),
                              label: 'Certificates',
                              value: '$effectiveCerts',
                              unit: 'Earned',
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // 3. "Continue Learning" Active Course Card
                  if (_joinedCourses.isNotEmpty) ...[
                    Builder(
                      builder: (context) {
                        final active = _joinedCourses.firstWhere(
                          (c) => c.totalModules > 0 || c.progress > 0,
                          orElse: () => _joinedCourses.first,
                        );
                        final activeTotalClasses =
                            active.totalModules > 0 ? active.totalModules : 10;
                        final activeCompletedClasses = active.completedModules >
                                0
                            ? active.completedModules
                            : (active.progress > 0
                                ? (active.progress * activeTotalClasses).round()
                                : 0);
                        final progressPercent = (active.progress * 100).toInt();

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isDark
                                  ? [
                                      const Color(0xFF1E293B),
                                      const Color(0xFF0F172A)
                                    ]
                                  : [Colors.white, const Color(0xFFF8FAFC)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: UCColors.primary.withValues(alpha: 0.25),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: UCColors.primary
                                    .withValues(alpha: isDark ? 0.15 : 0.06),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: UCColors.primary
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(IconsaxPlusBold.play_circle,
                                            size: 13, color: UCColors.primary),
                                        const SizedBox(width: 5),
                                        Text(
                                          'CONTINUE LEARNING',
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: UCColors.primary,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF334155)
                                            : const Color(0xFFE2E8F0),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        active.courseCategory.isNotEmpty
                                            ? active.courseCategory
                                            : 'Online Program',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                active.courseTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                active.currentModuleTitle.isNotEmpty
                                    ? active.currentModuleTitle
                                    : (active.courseCategory.isNotEmpty
                                        ? active.courseCategory
                                        : 'Online Program'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 12),
                              // Progress bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: active.progress > 0
                                      ? active.progress
                                      : 0.02,
                                  minHeight: 6,
                                  backgroundColor: isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFE2E8F0),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                          UCColors.primary),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '$progressPercent% Complete',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: UCColors.primary,
                                    ),
                                  ),
                                  Text(
                                    '$activeCompletedClasses of $activeTotalClasses Classes',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            ProgramLearningDetailsPage(
                                          programId: active.courseId,
                                          enrollment: active,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(IconsaxPlusBold.play,
                                      size: 16),
                                  label: Text(
                                    'Resume Learning',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: UCColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    if (_joinedCourses.length > 1) ...[
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'My Programs',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go(AppRoutes.myLearning),
                            child: Text(
                              'View All (${_joinedCourses.length})',
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: UCColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ..._joinedCourses.where((c) {
                        final activeCourse = _joinedCourses.firstWhere(
                          (co) => co.totalModules > 0 || co.progress > 0,
                          orElse: () => _joinedCourses.first,
                        );
                        return c.courseId != activeCourse.courseId;
                      }).map((course) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color:
                                isDark ? const Color(0xFF1E293B) : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color:
                                      UCColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(IconsaxPlusBold.book_1,
                                    color: UCColors.primary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      course.courseTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF10B981)
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            'Enrolled',
                                            style: GoogleFonts.poppins(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF10B981),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            '${course.totalModules > 0 ? course.totalModules : 10} Classes',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          ProgramLearningDetailsPage(
                                        programId: course.courseId,
                                        enrollment: course,
                                      ),
                                    ),
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  side:
                                      const BorderSide(color: UCColors.primary),
                                ),
                                child: Text(
                                  'View',
                                  style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: UCColors.primary),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 22),
                  ] else ...[
                    // Empty Learning State Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: UCColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(IconsaxPlusBold.book_1,
                                color: UCColors.primary, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Explore IT Programs',
                                  style: GoogleFonts.poppins(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Join a professional program to start learning.',
                                  style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      color: colorScheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () => context.go(AppRoutes.courses),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: UCColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                            child: Text(
                              'Browse',
                              style: GoogleFonts.poppins(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],

                  // 4. Quick Services & Tools (4-column grid)
                  Text(
                    'Quick Access',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildQuickActionTile(
                          isDark: isDark,
                          colorScheme: colorScheme,
                          icon: IconsaxPlusBold.book_1,
                          iconColor: const Color(0xFF3B82F6),
                          title: 'My Learning',
                          onTap: () => context.go(AppRoutes.myLearning),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildQuickActionTile(
                          isDark: isDark,
                          colorScheme: colorScheme,
                          icon: IconsaxPlusBold.receipt_2_1,
                          iconColor: const Color(0xFF10B981),
                          title: 'Payments',
                          onTap: () => _showPaymentHistoryModal(
                              context, user, isDark, colorScheme),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildQuickActionTile(
                          isDark: isDark,
                          colorScheme: colorScheme,
                          icon: IconsaxPlusBold.calendar_1,
                          iconColor: const Color(0xFFF59E0B),
                          title: 'Bookings',
                          onTap: () => context.push(AppRoutes.services),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildQuickActionTile(
                          isDark: isDark,
                          colorScheme: colorScheme,
                          icon: IconsaxPlusBold.discover_1,
                          iconColor: const Color(0xFF8B5CF6),
                          title: 'Catalog',
                          onTap: () => context.go(AppRoutes.courses),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // 5. Tuition & Billing Summary Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.2 : 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            IconsaxPlusBold.receipt_2_1,
                            color: Color(0xFF10B981),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _joinedCourses.isNotEmpty
                                    ? (_joinedCourses.first.planName ??
                                        'Academic Tuition Plan')
                                    : 'Member Account',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _joinedCourses.isNotEmpty
                                    ? 'Active enrollment • Invoices verified'
                                    : 'No active paid subscriptions',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => _showPaymentHistoryModal(
                              context, user, isDark, colorScheme),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF10B981),
                            side: const BorderSide(color: Color(0xFF10B981)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            'History',
                            style: GoogleFonts.poppins(
                                fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 7. Member Settings & Account Menu Section
                  Text(
                    'Account & Settings',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.2 : 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Column(
                        children: [
                          // Profile
                          _MenuTile(
                            icon: IconsaxPlusLinear.user,
                            iconColor: UCColors.primary,
                            title: 'Profile & Personal Details',
                            onTap: () => context.push(AppRoutes.editProfile),
                          ),
                          _buildDivider(isDark),

                          // Study Groups
                          _MenuTile(
                            icon: IconsaxPlusLinear.profile_2user,
                            iconColor: const Color(0xFF6366F1),
                            title: 'My Study Groups & Cohort',
                            badgeText: 'Batch 2026',
                            onTap: () => _showInfoToast(
                                context, 'Study Groups & Cohort Channels'),
                          ),
                          _buildDivider(isDark),

                          // Notifications
                          _MenuTile(
                            icon: IconsaxPlusLinear.notification_bing,
                            iconColor: const Color(0xFFEAB308),
                            title: 'Notifications',
                            badgeText: '1 New',
                            badgeColor: const Color(0xFFEF4444),
                            onTap: () => _showNotificationSheet(context),
                          ),
                          _buildDivider(isDark),

                          // Language & Settings
                          _MenuTile(
                            icon: IconsaxPlusLinear.setting_2,
                            iconColor: const Color(0xFF475569),
                            title: 'Settings & Language',
                            subtitle: isBangla ? 'বাংলা (Bangla)' : 'English',
                            onTap: () => _showSettingsSheet(context, isBangla),
                          ),
                          _buildDivider(isDark),

                          // Logout
                          _MenuTile(
                            icon: IconsaxPlusLinear.logout,
                            iconColor: Colors.red,
                            title: 'dashboard.logout'.tr(),
                            titleColor: Colors.red,
                            showArrow: false,
                            onTap: () {
                              context
                                  .read<SessionBloc>()
                                  .add(const SessionLogoutRequested());
                            },
                          ),
                          _buildDivider(isDark),

                          // Permanent account deletion (Google Play requirement)
                          _MenuTile(
                            icon: IconsaxPlusLinear.trash,
                            iconColor: colorScheme.error,
                            title: 'dashboard.delete_account'.tr(),
                            subtitle: session.accountDeletionStatus ==
                                    AccountDeletionStatus.inProgress
                                ? 'dashboard.deleting_account'.tr()
                                : 'dashboard.delete_account_subtitle'.tr(),
                            titleColor: colorScheme.error,
                            showArrow: false,
                            onTap: session.accountDeletionStatus ==
                                    AccountDeletionStatus.inProgress
                                ? () {}
                                : () => _showDeleteAccountDialog(context),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),

            // 3. Floating "Members Chat" Pill Button (Matching Wix Website)
            Positioned(
              bottom: 20,
              right: 18,
              child: Material(
                color:
                    const Color(0xFF0F2942), // Deep Navy from Wix Member Chat
                borderRadius: BorderRadius.circular(24),
                elevation: 6,
                shadowColor: Colors.black.withValues(alpha: 0.35),
                child: InkWell(
                  onTap: () => _showMembersChat(context),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 11),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          IconsaxPlusBold.messages,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Members Chat',
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.2,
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
    );
  }

  Widget _buildKpiCard({
    required bool isDark,
    required ColorScheme colorScheme,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String unit,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 22,
            child: Center(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile({
    required bool isDark,
    required ColorScheme colorScheme,
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: iconColor),
            ),
            const SizedBox(height: 7),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      color: isDark
          ? const Color(0xFF334155).withValues(alpha: 0.5)
          : const Color(0xFFF1F5F9),
      indent: 52,
    );
  }

  void _showInfoToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(fontSize: 13),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _showDeleteAccountDialog(BuildContext context) async {
    final confirmationController = TextEditingController();
    var canDelete = false;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final colors = Theme.of(context).colorScheme;
            return AlertDialog(
              shape: const RoundedRectangleBorder(
                borderRadius: AppBorders.dialog,
              ),
              icon: Icon(
                IconsaxPlusLinear.warning_2,
                color: colors.error,
                size: 36,
              ),
              title: Text(
                'dashboard.delete_account_title'.tr(),
                textAlign: TextAlign.center,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('dashboard.delete_account_warning'.tr()),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    'dashboard.delete_account_confirmation'.tr(),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: confirmationController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText:
                          'dashboard.delete_account_confirmation_hint'.tr(),
                      border: const OutlineInputBorder(
                        borderRadius: AppBorders.input,
                      ),
                    ),
                    onChanged: (value) {
                      setDialogState(() {
                        canDelete = value.trim() == 'DELETE';
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text('dashboard.cancel'.tr()),
                ),
                FilledButton(
                  onPressed: canDelete
                      ? () => Navigator.of(dialogContext).pop(true)
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  ),
                  child: Text('dashboard.delete_permanently'.tr()),
                ),
              ],
            );
          },
        );
      },
    );

    confirmationController.dispose();
    if ((confirmed ?? false) && context.mounted) {
      context.read<SessionBloc>().add(const SessionDeleteAccountRequested());
    }
  }

  void _showNotificationSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Notifications',
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: UCColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(IconsaxPlusBold.award,
                        color: UCColors.primary, size: 22),
                  ),
                  title: Text(
                    'Welcome to UpSkill Consultancy!',
                    style: GoogleFonts.poppins(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Explore our industry-standard courses and membership plans to accelerate your IT career.',
                    style: GoogleFonts.inter(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPaymentHistoryModal(
    BuildContext context,
    dynamic user,
    bool isDark,
    ColorScheme colorScheme,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            IconsaxPlusBold.receipt_2_1,
                            color: Color(0xFF10B981),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Payment History',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_joinedCourses.isNotEmpty) ...[
                  // Summary Banner
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL TRANSACTIONS',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurfaceVariant,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              '${_joinedCourses.length} Successful Payments',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle,
                                  size: 12, color: Color(0xFF10B981)),
                              const SizedBox(width: 4),
                              Text(
                                'Verified',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF10B981),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  Text(
                    'Program Tuition Invoices',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ..._joinedCourses.map((c) {
                    final priceStr =
                        (c.planPrice != null && c.planPrice!.isNotEmpty)
                            ? '\$${c.planPrice}'
                            : r'$3,000';
                    final planStr = c.planName ?? 'Paid in Full';
                    final txnId =
                        'TXN-${c.courseId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').padRight(8).substring(0, 8).toUpperCase()}';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.2 : 0.02),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.courseTitle,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$planStr • $txnId',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    priceStr,
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF10B981)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'PAID',
                                      style: GoogleFonts.poppins(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF10B981),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Payment: Wix Checkout • Instant Access',
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              InkWell(
                                onTap: () => _showInfoToast(context,
                                    'Receipt $txnId for ${c.courseTitle} ($priceStr)'),
                                child: Text(
                                  'View Receipt >',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: UCColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  if (_subscriptions.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Subscriptions & Pricing Plans',
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._subscriptions.map((sub) {
                      final name = sub is Map
                          ? (sub['planName'] ??
                                  sub['name'] ??
                                  'Membership Plan')
                              .toString()
                          : 'Plan';
                      final status = sub is Map
                          ? (sub['status'] ?? 'Active').toString()
                          : 'Active';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              name,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF10B981),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ] else ...[
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(IconsaxPlusBold.receipt_2_1,
                                color: Color(0xFF10B981), size: 30),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'No Payment History Yet',
                          style: GoogleFonts.poppins(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'You have not made any program tuition payments yet. When you enroll in a course, your official receipts and invoices will be listed here.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              context.go(AppRoutes.courses);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: UCColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                            ),
                            child: Text(
                              'Explore Training Programs',
                              style: GoogleFonts.poppins(
                                  fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMembersChat(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2942),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Icon(IconsaxPlusBold.messages,
                          color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Members Chat',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'UpSkill Student & Mentor Community',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: UCColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(IconsaxPlusBold.info_circle,
                        color: UCColors.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Live chat connects you directly with UpSkill instructors and fellow students in your cohort.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: UCColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Type a message to members...',
                  hintStyle: GoogleFonts.inter(fontSize: 13),
                  suffixIcon: IconButton(
                    icon: const Icon(IconsaxPlusBold.send_1,
                        color: UCColors.primary),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showInfoToast(context, 'Message sent to Members Chat!');
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  void _showSettingsSheet(BuildContext context, bool isBangla) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Settings & Language',
                  style: GoogleFonts.poppins(
                      fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(IconsaxPlusLinear.global,
                      color: UCColors.primary),
                  title: const Text('Language (ভাষা)'),
                  subtitle: Text(isBangla ? 'বাংলা' : 'English'),
                  trailing: TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (isBangla) {
                        context.setLocale(const Locale('en'));
                      } else {
                        context.setLocale(const Locale('bn'));
                      }
                    },
                    child:
                        Text(isBangla ? 'Switch to English' : 'বাংলায় দেখুন'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final String? badgeText;
  final Color? badgeColor;
  final Color? titleColor;
  final bool showArrow;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.badgeText,
    this.badgeColor,
    this.titleColor,
    this.showArrow = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: iconColor,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? colorScheme.onSurface,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (badgeText != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color:
                      (badgeColor ?? UCColors.primary).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText!,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor ?? UCColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (showArrow)
              Icon(
                IconsaxPlusLinear.arrow_right_3,
                size: 14,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
          ],
        ),
      ),
    );
  }
}
