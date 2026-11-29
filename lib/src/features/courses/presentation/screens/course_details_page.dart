import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:upskill_consultancy/src/features/auth/domain/entities/user.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/session_bloc.dart';
import 'package:upskill_consultancy/src/features/courses/data/models/course_model.dart';
import 'package:upskill_consultancy/src/features/courses/data/repositories/courses_repository_impl.dart';
import 'package:upskill_consultancy/src/features/courses/domain/repositories/courses_repository.dart';
import 'package:upskill_consultancy/src/features/home/presentation/services/stripe_checkout_service.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/models/course_curriculum_catalog.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/repositories/my_learning_repository_impl.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/shared/helpers/show_toast.dart';
import 'package:upskill_consultancy/src/shared/helpers/wix_media_helper.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';

/// Course / Program Details Screen
/// Displays full details for a Wix Online Program fetched from the live API:
/// GET https://www.upskillconsultancy.com/_functions/program/:id
class CourseDetailsPage extends StatefulWidget {
  final String courseId;
  final CourseModel? initialCourse;

  const CourseDetailsPage({
    super.key,
    required this.courseId,
    this.initialCourse,
  });

  @override
  State<CourseDetailsPage> createState() => _CourseDetailsPageState();
}

class _CourseDetailsPageState extends State<CourseDetailsPage> {
  final CoursesRepository _repository = CoursesRepositoryImpl();
  CourseModel? _course;
  List<ProgramModuleModel> _curriculumModules = [];
  bool _isLoading = true;
  bool _isCurriculumLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialCourse != null) {
      _course = widget.initialCourse;
      _isLoading = false;
    }
    // Always fetch latest program details by ID from API
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    if (_course == null) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    setState(() => _isCurriculumLoading = true);

    final res = await _repository.getCourseById(widget.courseId);
    if (!mounted) return;

    await res.fold(
      (failure) async {
        if (_course == null) {
          setState(() {
            _isLoading = false;
            _isCurriculumLoading = false;
            _errorMessage = failure.message;
          });
        } else {
          setState(() => _isCurriculumLoading = false);
        }
      },
      (course) async {
        final updatedCourse = course;
        final currRes = await MyLearningRepositoryImpl().getProgramCurriculum(widget.courseId);
        final List<ProgramModuleModel> loadedModules = [];
        currRes.fold((_) {}, (modules) {
          loadedModules.addAll(modules);
        });

        final moduleTitles = loadedModules.isNotEmpty
            ? loadedModules.map((m) => m.title).toList()
            : updatedCourse.modules;

        if (!mounted) return;
        setState(() {
          _curriculumModules = loadedModules;
          _isCurriculumLoading = false;
          _course = updatedCourse.copyWith(
            modules: moduleTitles,
            modulesCount: loadedModules.isNotEmpty ? loadedModules.length : updatedCourse.modulesCount,
          );
          _isLoading = false;
          _errorMessage = null;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: _buildBody(context, colorScheme, isDark),
      bottomNavigationBar: _course != null ? _buildBottomBar(context, colorScheme, isDark) : null,
    );
  }

  Widget _buildBody(BuildContext context, ColorScheme colorScheme, bool isDark) {
    if (_isLoading && _course == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: UCColors.primary),
            const SizedBox(height: 16),
            Text(
              'Loading course details...',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (_course == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(IconsaxPlusLinear.box_remove, size: 56, color: colorScheme.outline),
              const SizedBox(height: 16),
              Text(
                'No Data Found',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage ?? 'Unable to find program details for this course ID.',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _fetchDetails,
                icon: const Icon(IconsaxPlusLinear.refresh, size: 16),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: UCColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final course = _course!;
    final sessionState = context.watch<SessionBloc>().state;
    final user = sessionState.user;
    final isAuthenticated = sessionState.status == SessionStatus.authenticated && user != null;
    final isEnrolled = isAuthenticated && user.isEnrolledIn(course.id);
    final hasActivePlan = isAuthenticated &&
        (user.hasActiveSubscription ||
            (user.subscriptionPlan != null && user.subscriptionPlan!.trim().isNotEmpty));

    return CustomScrollView(
      slivers: [
        // Hero App Bar with Full-Color Vibrant Image (NO black overlay)
        SliverAppBar(
          expandedHeight: 250,
          pinned: true,
          backgroundColor: isDark ? const Color(0xFF131920) : Colors.white,
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E252B).withValues(alpha: 0.85)
                    : Colors.white.withValues(alpha: 0.92),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: Icon(
                  IconsaxPlusLinear.arrow_left,
                  color: isDark ? Colors.white : Colors.black87,
                  size: 20,
                ),
                onPressed: () => context.pop(),
              ),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E252B).withValues(alpha: 0.85)
                      : Colors.white.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: Icon(
                    IconsaxPlusLinear.share,
                    color: isDark ? Colors.white : Colors.black87,
                    size: 19,
                  ),
                  onPressed: () {
                    showGlobalToast(message: 'Course link copied to clipboard', status: 'info');
                  },
                ),
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: ColoredBox(
              color: isDark ? const Color(0xFF141920) : const Color(0xFFF8FAFC),
              child: CachedNetworkImage(
                imageUrl: (course.thumbnailUrl != null && course.thumbnailUrl!.isNotEmpty)
                    ? course.thumbnailUrl!
                    : WixMediaHelper.getRelevantFallback(category: course.category, title: course.title),
                fit: BoxFit.cover,
                placeholder: (_, __) => ColoredBox(
                  color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF1F5F9),
                ),
                errorWidget: (_, __, ___) => _buildFallbackHeader(isDark, category: course.category, title: course.title),
              ),
            ),
          ),
        ),

        // Course Content
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Badges Wrap (Track & Required Plan - Wrap prevents horizontal overflow)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: UCColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: UCColors.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        course.trackName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: UCColors.primary,
                        ),
                      ),
                    ),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF10B981).withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            IconsaxPlusBold.crown,
                            size: 11,
                            color: Color(0xFF10B981),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              course.requiredPlanName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Title
                Text(
                  course.title,
                  style: GoogleFonts.poppins(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 14),

                // Key Info Row (Duration, Rating, Level)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildInfoItem(
                          IconsaxPlusBold.clock,
                          course.displayDuration,
                          'Duration',
                          colorScheme,
                        ),
                      ),
                      _buildDivider(colorScheme),
                      Expanded(
                        child: _buildInfoItem(
                          IconsaxPlusBold.star_1,
                          course.ratingText,
                          'Rating',
                          colorScheme,
                          iconColor: (course.rating != null && course.rating! > 0) ? Colors.amber[700] : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      _buildDivider(colorScheme),
                      Expanded(
                        child: _buildInfoItem(
                          IconsaxPlusBold.user,
                          course.displayLevel,
                          'Level',
                          colorScheme,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Instructor Card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1A2228) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: UCColors.primary.withValues(alpha: 0.15),
                        child: const Icon(
                          IconsaxPlusBold.teacher,
                          color: UCColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              course.displayInstructor,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              'Lead Technical Consultant & Instructor',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Description
                Text(
                  'About this Course',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  course.description.trim().isNotEmpty
                      ? course.description
                      : 'No description provided for this course.',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 24),

                // Dynamic Modules from Wix Online Programs API with Shimmer Loading
                if (_isCurriculumLoading) ...[
                  _buildCurriculumShimmer(colorScheme, isDark),
                  const SizedBox(height: 20),
                ] else if (_curriculumModules.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Program Curriculum',
                        style: GoogleFonts.poppins(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: UCColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_curriculumModules.fold<int>(0, (sum, m) => sum + m.steps.length)} Lessons',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: UCColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._curriculumModules.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final mod = entry.value;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: UCColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    '$idx',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: UCColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mod.title,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    Text(
                                      '${mod.steps.length} Lessons Included',
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                (isEnrolled || hasActivePlan)
                                    ? IconsaxPlusLinear.play_circle
                                    : IconsaxPlusLinear.lock_1,
                                size: 18,
                                color: (isEnrolled || hasActivePlan)
                                    ? const Color(0xFF10B981)
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                          if (mod.steps.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Divider(height: 1, color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                            const SizedBox(height: 8),
                            ...mod.steps.take(3).map((step) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Icon(
                                    step.videoUrl.isNotEmpty ? Icons.play_circle_outline_rounded : Icons.article_outlined,
                                    size: 15,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      step.title,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            )),
                            if (mod.steps.length > 3)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '+ ${mod.steps.length - 3} more lessons in this module',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: UCColors.primary,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                ] else if (course.modules.isNotEmpty) ...[
                  Text(
                    'Curriculum & Modules',
                    style: GoogleFonts.poppins(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...course.modules.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final modTitle = entry.value;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E252B) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: UCColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Center(
                              child: Text(
                                '$idx',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: UCColors.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              modTitle,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                ],

                // Dynamic Technologies & Skills from API (if any)
                if (course.tags.isNotEmpty) ...[
                  Text(
                    'Technologies & Skills Covered',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: course.tags.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: UCColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: UCColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          tag,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: UCColors.primary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                ],

                // Academic Pro Membership Plan Access Section
                _buildPlanAccessSection(
                  course: course,
                  hasActivePlan: hasActivePlan,
                  user: user,
                  colorScheme: colorScheme,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCurriculumShimmer(ColorScheme colorScheme, bool isDark) {
    final shimmerBase = isDark ? const Color(0xFF1E252B) : const Color(0xFFF1F5F9);
    final shimmerHighlight = isDark ? const Color(0xFF28323B) : const Color(0xFFE2E8F0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 160,
              height: 18,
              decoration: BoxDecoration(
                color: shimmerBase,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Container(
              width: 70,
              height: 22,
              decoration: BoxDecoration(
                color: shimmerBase,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...List.generate(3, (index) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1B2228) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? const Color(0xFF2E3842) : const Color(0xFFE8EEF5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: shimmerBase,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 180,
                            height: 14,
                            decoration: BoxDecoration(
                              color: shimmerHighlight,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 100,
                            height: 10,
                            decoration: BoxDecoration(
                              color: shimmerBase,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: shimmerBase,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  height: 1,
                  color: isDark ? const Color(0xFF2E3842) : const Color(0xFFEDF2F7),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: shimmerBase,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 140,
                      height: 11,
                      decoration: BoxDecoration(
                        color: shimmerBase,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: shimmerBase,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 200,
                      height: 11,
                      decoration: BoxDecoration(
                        color: shimmerBase,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPlanAccessSection({
    required CourseModel course,
    required bool hasActivePlan,
    AppUser? user,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    final activePlanName = user?.subscriptionPlan ?? course.requiredPlanName;
    final planName = course.requiredPlanName;
    final planPrice = course.requiredPlanPrice;
    final planPeriod = course.requiredPlanPeriod;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: hasActivePlan
            ? const Color(0xFF10B981).withValues(alpha: isDark ? 0.15 : 0.08)
            : (isDark ? const Color(0xFF1A2228) : Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasActivePlan
              ? const Color(0xFF10B981).withValues(alpha: 0.35)
              : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: hasActivePlan
                ? const Color(0xFF10B981).withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: hasActivePlan
                      ? const Color(0xFF10B981).withValues(alpha: 0.2)
                      : UCColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasActivePlan ? IconsaxPlusBold.verify : IconsaxPlusBold.crown,
                  color: hasActivePlan ? const Color(0xFF10B981) : UCColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            hasActivePlan
                                ? 'Included in Your $activePlanName'
                                : '$planName Access',
                            style: GoogleFonts.poppins(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: hasActivePlan ? const Color(0xFF10B981) : colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: hasActivePlan
                                ? const Color(0xFF10B981).withValues(alpha: 0.15)
                                : UCColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            hasActivePlan ? 'Active Access' : planPrice,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: hasActivePlan ? const Color(0xFF10B981) : UCColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasActivePlan
                          ? 'All-Access Academic Membership Active'
                          : planPeriod,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            hasActivePlan
                ? 'As an active $activePlanName member, this online program and all its video classes and curriculum materials are fully covered. Tap "Join Program" below to start learning immediately.'
                : 'This program is covered under the UpSkill $planName membership. Subscribers unlock full access to all 30 online programs, weekly live mentor sessions, guided project reviews, and verified certificates.',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          _buildPlanFeatureRow('Full curriculum with HD video lessons & recordings', colorScheme, hasActivePlan),
          const SizedBox(height: 6),
          _buildPlanFeatureRow('Live interactive sessions & 1-on-1 mentor guidance', colorScheme, hasActivePlan),
          const SizedBox(height: 6),
          _buildPlanFeatureRow('Verified Industry Completion Certificate', colorScheme, hasActivePlan),
          if (!hasActivePlan) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.push(AppRoutes.membership),
                icon: const Icon(IconsaxPlusLinear.ticket_star, size: 16),
                label: Text(
                  'View All Membership Plans',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: UCColors.primary,
                  side: const BorderSide(color: UCColors.primary, width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlanFeatureRow(String text, ColorScheme colorScheme, bool isActive) {
    return Row(
      children: [
        Icon(
          Icons.check_circle_rounded,
          size: 15,
          color: isActive ? const Color(0xFF10B981) : UCColors.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem(
    IconData icon,
    String title,
    String label,
    ColorScheme colorScheme, {
    Color? iconColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: iconColor ?? UCColors.primary),
        const SizedBox(height: 4),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 10.5,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider(ColorScheme colorScheme) {
    return Container(
      height: 24,
      width: 1,
      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
    );
  }

  Widget _buildFallbackHeader(bool isDark, {String? category, String? title}) {
    final fallbackUrl = WixMediaHelper.getRelevantFallback(category: category, title: title);
    return CachedNetworkImage(
      imageUrl: fallbackUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => ColoredBox(
        color: isDark ? const Color(0xFF1E252B) : UCColors.primary.withValues(alpha: 0.15),
      ),
      errorWidget: (_, __, ___) => ColoredBox(
        color: isDark ? const Color(0xFF1E252B) : UCColors.primary.withValues(alpha: 0.15),
        child: const Center(
          child: Icon(IconsaxPlusBold.book_1, size: 50, color: UCColors.primary),
        ),
      ),
    );
  }

  Future<void> _handleEnrollment(BuildContext context) async {
    final sessionState = context.read<SessionBloc>().state;
    final isAuthenticated = sessionState.status == SessionStatus.authenticated && sessionState.user != null;

    if (!isAuthenticated) {
      _showAuthRequiredSheet(context);
      return;
    }

    final user = sessionState.user!;
    final course = _course!;

    if (user.isEnrolledIn(course.id)) {
      context.push('/program-learning/${course.id}');
      return;
    }

    final hasActivePlan = user.hasActiveSubscription ||
        (user.subscriptionPlan != null && user.subscriptionPlan!.trim().isNotEmpty);

    if (hasActivePlan) {
      final planName = user.subscriptionPlan ?? 'Academic Pro';
      String planId = '504d743b-aec0-4c62-98dd-55b152288371';
      if (planName.toLowerCase().contains('crash')) {
        planId = '3e8161f6-1f03-4380-b8f1-cb8394542496';
      }
      try {
        await MyLearningRepositoryImpl().enrollInCourse(
          courseId: course.id,
          courseTitle: course.title,
          courseCategory: course.category,
          instructor: course.instructor,
          planName: planName,
          planPrice: '0',
          planId: planId,
        );

        if (context.mounted) {
          context.read<SessionBloc>().add(SessionEnrollCourseRequested(course.id));
          showGlobalToast(
            message: 'Enrolled in ${course.title} with your $planName plan!',
            status: 'success',
          );
          context.push('/program-learning/${course.id}');
        }
      } catch (e) {
        if (context.mounted) {
          context.push('/program-learning/${course.id}');
        }
      }
      return;
    }

    // User does NOT have required plan -> Launch Stripe Checkout directly (no dropdown / modal)
    if (context.mounted) {
      final planPrice = course.requiredPlanPrice.replaceAll(RegExp(r'[^0-9.]'), '');
      String planId = '99dbdf27-2086-4574-9f05-9e66a5831b1b';
      if (course.requiredPlanName == 'Crash Course') {
        planId = '3e8161f6-1f03-4380-b8f1-cb8394542496';
      } else if (course.requiredPlanName == 'Academic Pro') {
        planId = '504d743b-aec0-4c62-98dd-55b152288371';
      }

      await StripeCheckoutService.openCheckout(
        context: context,
        planId: planId,
        planName: course.requiredPlanName,
        planPrice: planPrice.isNotEmpty ? planPrice : '3000',
        courseId: course.id,
        courseTitle: course.title,
      );
    }
  }

  void _showAuthRequiredSheet(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final courseTitle = _course?.title ?? 'this course';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),

                // Icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: UCColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      IconsaxPlusBold.lock_1,
                      color: UCColors.primary,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  'Sign In to Join Training',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),

                // Description
                Text(
                  'To enroll in "$courseTitle" and access learning materials, please sign in with your UpSkill account or create a new one.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Sign In Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      context.push(AppRoutes.login);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: UCColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Sign In to Continue',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Create Account Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      context.push(AppRoutes.signup);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: UCColors.primary,
                      side: const BorderSide(color: UCColors.primary, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Create Free Account',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomBar(BuildContext context, ColorScheme colorScheme, bool isDark) {
    final sessionState = context.watch<SessionBloc>().state;
    final user = sessionState.user;
    final isAuthenticated = sessionState.status == SessionStatus.authenticated && user != null;
    final course = _course!;

    final isEnrolled = isAuthenticated && user.isEnrolledIn(course.id);
    final hasActivePlan = isAuthenticated &&
        (user.hasActiveSubscription ||
            (user.subscriptionPlan != null && user.subscriptionPlan!.trim().isNotEmpty));

    String buttonLabel;
    IconData buttonIcon;
    String displayPrice;
    String priceLabel;

    if (isEnrolled) {
      buttonLabel = 'Continue Learning';
      buttonIcon = IconsaxPlusBold.play_circle;
      displayPrice = 'Enrolled';
      priceLabel = 'Course Status';
    } else if (hasActivePlan) {
      buttonLabel = 'Join Program';
      buttonIcon = IconsaxPlusBold.book_saved;
      displayPrice = 'Free with Plan';
      priceLabel = user.subscriptionPlan ?? 'Academic Pro';
    } else {
      displayPrice = course.requiredPlanPrice;
      priceLabel = '${course.requiredPlanName} Plan';
      buttonLabel = isAuthenticated ? 'Get ${course.requiredPlanName}' : 'Sign In to Enroll';
      buttonIcon = isAuthenticated ? IconsaxPlusBold.crown : IconsaxPlusBold.lock_1;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    priceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    displayPrice,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: isEnrolled ? const Color(0xFF10B981) : UCColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _handleEnrollment(context),
                icon: Icon(
                  buttonIcon,
                  size: 18,
                ),
                label: Text(
                  buttonLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isEnrolled ? const Color(0xFF10B981) : UCColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

