import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/models/course_curriculum_catalog.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/models/enrollment_model.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/repositories/my_learning_repository_impl.dart';
import 'package:upskill_consultancy/src/features/my_learning/presentation/widgets/program_video_player_widget.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';
import 'package:url_launcher/url_launcher.dart';

/// Program Participant / Learning Details Page
/// Updated with User-Friendly UI:
/// - Initially Video is NOT opened: Displays backend response dummy/preview card.
/// - On-demand video toggle ("Watch Lecture Video") when user explicitly chooses.
/// - Horizontal quick class selector for effortless lesson navigation.
/// - Backend data details card (Class Title, Order, Duration, Type, Description, Notes).
/// - Instructors Card (Rasel Alam).
/// - Class Slides & PDF Materials with modern in-app slide deck viewer.
/// - Class Notes & Code Snippets with 1-click clipboard copy.
/// - Web-style bottom navigation ("Previous", "Complete Step" / "Next Class >").
/// - Full Curriculum Stepper Drawer.
class ProgramLearningDetailsPage extends StatefulWidget {
  final String programId;
  final EnrollmentModel? enrollment;

  const ProgramLearningDetailsPage({
    super.key,
    required this.programId,
    this.enrollment,
  });

  @override
  State<ProgramLearningDetailsPage> createState() =>
      _ProgramLearningDetailsPageState();
}

class _ProgramLearningDetailsPageState
    extends State<ProgramLearningDetailsPage> {
  late String _programTitle;
  late String _batchTitle;
  int _selectedModuleIndex = 0;
  int _selectedStepIndex = 0;
  final Set<String> _completedStepIds = {};

  List<ProgramModuleModel> _modules = [];
  bool _isLoading = true;

  final ScrollController _scrollController = ScrollController();
  final ScrollController _stepperScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _programTitle = (widget.enrollment?.courseTitle.isNotEmpty ?? false)
        ? widget.enrollment!.courseTitle
        : '';
    _batchTitle = widget.enrollment?.currentModuleTitle ?? '';

    _fetchCurriculum();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _stepperScrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchCurriculum() async {
    setState(() => _isLoading = true);
    final res =
        await MyLearningRepositoryImpl().getProgramCurriculum(widget.programId);
    if (!mounted) return;
    res.fold(
      (_) => setState(() {
        _modules = [];
        _isLoading = false;
      }),
      (modules) => setState(() {
        _modules = modules;
        _isLoading = false;
      }),
    );
  }

  int get _totalStepsCount {
    var count = 0;
    for (final mod in _modules) {
      count += mod.steps.length;
    }
    return count;
  }

  int get _completedStepsCount => _completedStepIds.length;

  double get _progressPercentage {
    if (_totalStepsCount == 0) return 0;
    return (_completedStepsCount / _totalStepsCount);
  }

  ProgramStepModel? get _currentStep {
    if (_modules.isEmpty) return null;
    if (_selectedModuleIndex >= _modules.length) return null;
    final mod = _modules[_selectedModuleIndex];
    if (mod.steps.isEmpty) return null;
    if (_selectedStepIndex >= mod.steps.length) {
      return mod.steps.first;
    }
    return mod.steps[_selectedStepIndex];
  }

  void _markCurrentStepComplete() {
    final step = _currentStep;
    if (step == null) return;
    setState(() {
      _completedStepIds.add(step.id);
    });

    MyLearningRepositoryImpl().updateCourseProgress(
      courseId: widget.programId,
      progress: _progressPercentage,
      completedSteps: _completedStepsCount,
      totalSteps: _totalStepsCount,
      currentModuleTitle: _modules[_selectedModuleIndex].title,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Class marked complete! Progress: ${(_progressPercentage * 100).toInt()}%',
                style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _selectStep(int modIdx, int stepIdx) {
    setState(() {
      _selectedModuleIndex = modIdx;
      _selectedStepIndex = stepIdx;
    });
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  void _nextStep() {
    if (_modules.isEmpty) return;
    final currentMod = _modules[_selectedModuleIndex];
    if (_selectedStepIndex < currentMod.steps.length - 1) {
      _selectStep(_selectedModuleIndex, _selectedStepIndex + 1);
    } else if (_selectedModuleIndex < _modules.length - 1) {
      _selectStep(_selectedModuleIndex + 1, 0);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Congratulations! You have completed all classes of this program.',
            style:
                GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _prevStep() {
    if (_selectedStepIndex > 0) {
      _selectStep(_selectedModuleIndex, _selectedStepIndex - 1);
    } else if (_selectedModuleIndex > 0) {
      final prevMod = _modules[_selectedModuleIndex - 1];
      _selectStep(_selectedModuleIndex - 1, prevMod.steps.length - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(IconsaxPlusLinear.arrow_left, size: 20),
            onPressed: () => context.pop(),
          ),
          title: Text(
            _programTitle,
            style:
                GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: UCColors.primary),
              const SizedBox(height: 16),
              Text(
                'Loading Course Curriculum...',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_modules.isEmpty || _currentStep == null) {
      return Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(IconsaxPlusLinear.arrow_left, size: 20),
            onPressed: () => context.pop(),
          ),
          title: Text(
            _programTitle,
            style:
                GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    IconsaxPlusBold.video_slash,
                    size: 32,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Curriculum In Progress',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'The curriculum for this program is being prepared. Check back shortly.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _fetchCurriculum,
                      icon: const Icon(IconsaxPlusLinear.refresh, size: 16),
                      label: const Text('Refresh'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 12),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () => context.pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: UCColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                      ),
                      child: Text(
                        'Back to My Learning',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentStep = _currentStep!;
    final isCurrentCompleted = _completedStepIds.contains(currentStep.id);
    final percentInt = (_progressPercentage * 100).toInt();

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(IconsaxPlusLinear.arrow_left, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _programTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            Row(
              children: [
                Text(
                  '$_completedStepsCount/$_totalStepsCount completed',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 3,
                  height: 3,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$percentInt%',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: UCColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: _progressPercentage > 0 ? _progressPercentage : 0.01,
            minHeight: 3,
            backgroundColor:
                isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            valueColor: const AlwaysStoppedAnimation<Color>(UCColors.primary),
          ),
        ),
        actions: [
          Builder(
            builder: (ctx) {
              return IconButton(
                icon: const Icon(IconsaxPlusLinear.menu_board, size: 22),
                tooltip: 'All Classes & Syllabus',
                onPressed: () {
                  Scaffold.of(ctx).openEndDrawer();
                },
              );
            },
          ),
        ],
      ),
      endDrawer: _buildSyllabusDrawer(context, isDark, colorScheme),
      body: SafeArea(
        child: Column(
          children: [
            // Horizontal Class Selector (Stepper)
            _buildHorizontalClassStepper(isDark, colorScheme),

            // Scrollable Content Body
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  // 1. Clean Video Player (if video is present) or Rich Article & Reading Card
                  if (currentStep.videoUrl.trim().isNotEmpty) ...[
                    ProgramVideoPlayerWidget(
                      key: ValueKey('main_${currentStep.id}'),
                      videoUrl: currentStep.videoUrl,
                      title: currentStep.title,
                      thumbnailUrl: widget.enrollment?.imageUrl,
                      onVideoCompleted: _markCurrentStepComplete,
                    ),
                  ] else ...[
                    _buildArticleHeaderCard(currentStep, isDark, colorScheme),
                  ],

                  // 2. Current Class Info from Backend Response
                  _buildClassInfoSection(currentStep, isDark, colorScheme),

                  // 3. Review Class Video (Only if provided by Backend)
                  if (currentStep.reviewVideoUrl.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _buildReviewVideoSection(currentStep, isDark, colorScheme),
                  ],

                  // 4. Class Presentation / Slide Deck (When provided by Backend)
                  if (currentStep.pdfName.trim().isNotEmpty || currentStep.pdfUrl.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _buildClassSlidesSection(currentStep, isDark, colorScheme),
                  ],

                  const SizedBox(height: 16),
                ],
              ),
            ),

            // Fixed Bottom Navigation Bar
            _buildBottomBar(isCurrentCompleted, isDark, colorScheme),
          ],
        ),
      ),
    );
  }

  /// Horizontal Quick Class Selector / Stepper
  Widget _buildHorizontalClassStepper(bool isDark, ColorScheme colorScheme) {
    if (_modules.isEmpty) return const SizedBox.shrink();
    final currentMod = _modules[_selectedModuleIndex];

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: ListView.builder(
        controller: _stepperScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: currentMod.steps.length,
        itemBuilder: (context, index) {
          final step = currentMod.steps[index];
          final isSelected = index == _selectedStepIndex;
          final isCompleted = _completedStepIds.contains(step.id);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => _selectStep(_selectedModuleIndex, index),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? UCColors.primary
                      : (isCompleted
                          ? const Color(0xFF10B981).withValues(alpha: 0.12)
                          : (isDark
                              ? const Color(0xFF0F172A)
                              : const Color(0xFFF1F5F9))),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? UCColors.primary
                        : (isCompleted
                            ? const Color(0xFF10B981).withValues(alpha: 0.4)
                            : (isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFCBD5E1))),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isCompleted) ...[
                      Icon(
                        Icons.check_circle_rounded,
                        size: 13,
                        color:
                            isSelected ? Colors.white : const Color(0xFF10B981),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      'Class ${index + 1}',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : (isCompleted
                                ? const Color(0xFF10B981)
                                : colorScheme.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Article / Reading Lesson Header Card (Rendered when no video stream is attached)
  Widget _buildArticleHeaderCard(
      ProgramStepModel step, bool isDark, ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      UCColors.primary,
                      UCColors.primary.withValues(alpha: 0.75),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  IconsaxPlusBold.book_1,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: UCColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'READING & STUDY TOPIC',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: UCColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.moduleName.isNotEmpty
                          ? step.moduleName
                          : 'Course Curriculum',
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
            step.title,
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'This lesson contains reading materials, code syntax, and hands-on exercises below. Review the notes and mark the lesson complete when done.',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  /// 1. Current Class Info Section (Exact Backend Response Data)
  Widget _buildClassInfoSection(
      ProgramStepModel step, bool isDark, ColorScheme colorScheme) {
    final moduleTitle = step.moduleName.isNotEmpty
        ? step.moduleName
        : (_modules[_selectedModuleIndex].title.isNotEmpty
            ? _modules[_selectedModuleIndex].title
            : _batchTitle);
    final stepOrder = step.order > 0 ? step.order : (_selectedStepIndex + 1);

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Meta row: Batch, Lesson Number, Duration
          Row(
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: UCColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    moduleTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: UCColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Lesson $stepOrder of $_totalStepsCount',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Title
          Text(
            step.title,
            style: GoogleFonts.poppins(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
              height: 1.35,
            ),
          ),

          // Backend Description (only if non-empty)
          if (step.description.isNotEmpty || step.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              step.description.isNotEmpty ? step.description : step.notes,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 2. Review Class Video Section (Only rendered if reviewVideoUrl is present in backend)
  Widget _buildReviewVideoSection(
      ProgramStepModel step, bool isDark, ColorScheme colorScheme) {
    if (step.reviewVideoUrl.trim().isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                const Icon(IconsaxPlusBold.refresh_circle,
                    color: Color(0xFF8B5CF6), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Review & Problem Solving Session',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: ProgramVideoPlayerWidget(
              key: ValueKey('review_${step.id}'),
              videoUrl: step.reviewVideoUrl,
              title: '${step.title} - Review Session',
              thumbnailUrl: widget.enrollment?.imageUrl,
            ),
          ),
        ],
      ),
    );
  }

  /// 3. Class Slides & Presentation Deck (Rendered if pdfName or pdfUrl is present)
  Widget _buildClassSlidesSection(
      ProgramStepModel step, bool isDark, ColorScheme colorScheme) {
    final hasUrl = step.pdfUrl.trim().isNotEmpty;
    final displayName = step.pdfName.trim().isNotEmpty
        ? step.pdfName
        : '${step.title} - Lecture Deck.pptx';

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 0.8,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEA580C).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  IconsaxPlusBold.presention_chart,
                  color: Color(0xFFEA580C),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lecture Presentation & Slides',
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasUrl) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 38,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final uri = Uri.tryParse(step.pdfUrl);
                  if (uri != null) {
                    await launchUrl(uri,
                        mode: LaunchMode.externalApplication);
                  }
                },
                icon: const Icon(IconsaxPlusLinear.document_download, size: 16),
                label: Text(
                  'Download / Preview Slide Deck',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFEA580C),
                  side: const BorderSide(color: Color(0xFFEA580C), width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Curriculum Drawer / Stepper (Listing all Classes)
  Widget _buildSyllabusDrawer(
      BuildContext context, bool isDark, ColorScheme colorScheme) {
    return Drawer(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Program Classes',
                        style: GoogleFonts.poppins(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        '$_completedStepsCount of $_totalStepsCount completed',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: _modules.length,
                itemBuilder: (context, modIdx) {
                  final mod = _modules[modIdx];
                  final isCurrentMod = _selectedModuleIndex == modIdx;

                  return ExpansionTile(
                    initiallyExpanded: true,
                    title: Text(
                      mod.title,
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isCurrentMod
                            ? UCColors.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      '${mod.steps.length} Classes',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: colorScheme.onSurfaceVariant),
                    ),
                    children: mod.steps.asMap().entries.map((entry) {
                      final stepIdx = entry.key;
                      final step = entry.value;
                      final isSelectedStep =
                          isCurrentMod && _selectedStepIndex == stepIdx;
                      final isCompleted = _completedStepIds.contains(step.id);

                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 2),
                        leading: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? const Color(0xFF10B981)
                                    .withValues(alpha: 0.15)
                                : (isSelectedStep
                                    ? UCColors.primary.withValues(alpha: 0.15)
                                    : Colors.grey.withValues(alpha: 0.1)),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              isCompleted
                                  ? Icons.check
                                  : (isSelectedStep
                                      ? IconsaxPlusBold.play
                                      : IconsaxPlusLinear.document),
                              size: 14,
                              color: isCompleted
                                  ? const Color(0xFF10B981)
                                  : (isSelectedStep
                                      ? UCColors.primary
                                      : Colors.grey),
                            ),
                          ),
                        ),
                        title: Text(
                          step.title,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: isSelectedStep
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelectedStep
                                ? UCColors.primary
                                : colorScheme.onSurface,
                          ),
                        ),
                        trailing: isCompleted
                            ? const Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: Color(0xFF10B981),
                              )
                            : null,
                        onTap: () {
                          _selectStep(modIdx, stepIdx);
                          Navigator.pop(context);
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Fixed Web-Style Bottom Navigation Bar
  Widget _buildBottomBar(
      bool isCurrentCompleted, bool isDark, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            width: 0.8,
          ),
        ),
      ),
      child: Row(
        children: [
          // Previous Button
          OutlinedButton.icon(
            onPressed: _prevStep,
            icon: const Icon(IconsaxPlusLinear.arrow_left_2, size: 16),
            label: Text(
              'Previous',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.onSurface,
              side: BorderSide(
                color:
                    isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                width: 0.8,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Complete Step / Next Button
          Expanded(
            child: ElevatedButton.icon(
              onPressed:
                  isCurrentCompleted ? _nextStep : _markCurrentStepComplete,
              icon: Icon(
                isCurrentCompleted
                    ? IconsaxPlusBold.arrow_right_3
                    : Icons.check_circle_rounded,
                size: 18,
                color: Colors.white,
              ),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  isCurrentCompleted ? 'Next Class >' : 'Complete Step',
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isCurrentCompleted
                    ? const Color(0xFF10B981)
                    : const Color(0xFF0F2942), // Deep Navy matching Wix Web
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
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
  }
}
