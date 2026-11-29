import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:upskill_consultancy/src/routing/app_routes.dart';
import 'package:upskill_consultancy/src/theme/color_schemes.dart';

// Repositories & Models
import 'package:upskill_consultancy/src/features/courses/data/models/course_model.dart';
import 'package:upskill_consultancy/src/features/courses/data/repositories/courses_repository_impl.dart';
import 'package:upskill_consultancy/src/features/services/data/models/service_model.dart';
import 'package:upskill_consultancy/src/features/services/data/repositories/services_repository_impl.dart';
import 'package:upskill_consultancy/src/features/home/data/models/announcement_model.dart';
import 'package:upskill_consultancy/src/features/home/data/repositories/announcements_repository.dart';

// Home Section Widgets
import 'package:upskill_consultancy/src/features/home/presentation/widgets/home_app_bar.dart';
import 'package:upskill_consultancy/src/features/home/presentation/widgets/home_announcement_card.dart';
import 'package:upskill_consultancy/src/features/home/presentation/widgets/home_banner_carousel.dart';
import 'package:upskill_consultancy/src/features/home/presentation/widgets/home_we_provide_section.dart';
import 'package:upskill_consultancy/src/features/home/presentation/widgets/home_top_courses_section.dart';
import 'package:upskill_consultancy/src/features/home/presentation/widgets/home_top_services_section.dart';

/// Professional Home Page for UpSkill Consultancy:
/// 1. App Bar (Brand Logo & UpSkill Dual-color Typography, Announcement Badge)
/// 2. Gradient Announcement Banner (Real announcement with Dismiss and Join action)
/// 3. Top Banner Carousel (4 Hero cards: Career, Courses, Membership, Services)
/// 4. "We Provide" 2x2 Interactive Services Matrix
/// 5. Top Training Courses (Live Online Programs from Wix API with real media & GIFs)
/// 6. Top ITES Products (Services data: SaaS, ERP, EHR)
/// 7. Enterprise Solutions (Services data: Enterprise & Gov systems)
/// 8. AI Products (Services data: AI platforms & intelligent systems)
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _announcementsRepo = AnnouncementsRepositoryImpl();
  final _coursesRepo = CoursesRepositoryImpl();
  final _servicesRepo = ServicesRepositoryImpl();

  List<AnnouncementModel> _announcements = [];
  AnnouncementModel? _latestAnnouncement;
  List<CourseModel> _featuredCourses = [];
  List<ServiceModel> _itesProducts = [];
  List<ServiceModel> _enterpriseSolutions = [];
  List<ServiceModel> _aiProducts = [];

  bool _isCoursesLoading = true;
  bool _isServicesLoading = true;
  bool _isAnnouncementDismissed = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isCoursesLoading = true;
      _isServicesLoading = true;
    });

    // 1. Announcements (in background)
    _announcementsRepo.getAnnouncements().then((res) {
      if (!mounted) return;
      setState(() {
        _announcements = res.getOrElse((_) => []);
        _latestAnnouncement = _announcements.firstOrNull;
      });
    });

    // 2. Featured Training Programs (Wix Online Programs API)
    _coursesRepo.getFeaturedCourses().then((res) {
      if (!mounted) return;
      setState(() {
        _featuredCourses = res.getOrElse((_) => []);
        _isCoursesLoading = false;
      });
    });

    // 3. Services Data (Local products catalog with rich local cover assets)
    _servicesRepo.getItesProducts().then((res) {
      if (!mounted) return;
      final rawItes = res.getOrElse((_) => []);

      // 1. AI Products (AI & intelligent automation tools with local images)
      final itesAi = rawItes.where((p) {
        final text = '${p.title} ${p.category} ${p.badge} ${p.subtitle}'.toLowerCase();
        return text.contains('ai') || text.contains('intelligent') || text.contains('smart');
      }).toList();
      final seenAi = <String>{};
      final aiList = itesAi
          .where((s) => s.id.isNotEmpty && seenAi.add(s.id))
          .take(5)
          .toList();

      // 2. Enterprise Solutions (Enterprise systems, ERP, CRM, SCM, HRMS with local images)
      final itesEnterprise = rawItes.where((p) {
        final text = '${p.title} ${p.category} ${p.badge} ${p.subtitle}'.toLowerCase();
        return text.contains('enterprise') ||
            text.contains('erp') ||
            text.contains('crm') ||
            text.contains('scm') ||
            text.contains('hrms') ||
            text.contains('board') ||
            text.contains('gov');
      }).toList();
      final seenEnterprise = <String>{};
      final enterpriseList = itesEnterprise
          .where((s) => s.id.isNotEmpty && seenEnterprise.add(s.id))
          .take(5)
          .toList();

      // 3. Top ITES Products (Flagship SaaS & software solutions with local images)
      final usedIds = <String>{...seenAi, ...seenEnterprise};
      final seenItes = <String>{};
      final itesList = rawItes
          .where((s) => s.id.isNotEmpty && !usedIds.contains(s.id) && seenItes.add(s.id))
          .take(5)
          .toList();
      if (itesList.length < 5) {
        final fallbackSeen = itesList.map((e) => e.id).toSet();
        for (final p in rawItes) {
          if (itesList.length >= 5) break;
          if (fallbackSeen.add(p.id)) {
            itesList.add(p);
          }
        }
      }

      setState(() {
        _itesProducts = itesList;
        _enterpriseSolutions = enterpriseList;
        _aiProducts = aiList;
        _isServicesLoading = false;
      });
    });
  }

  void _handleJoinCourse(CourseModel course) {
    context.push(AppRoutes.courseDetailPath(course.id), extra: course);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? UCColors.backgroundDark : UCColors.backgroundLight,
      appBar: HomeAppBar(
        announcements: _announcements,
      ),
      body: RefreshIndicator(
        color: UCColors.primary,
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 6),

              // 1. Gradient Announcement Banner
              if (_latestAnnouncement != null && !_isAnnouncementDismissed)
                HomeAnnouncementCard(
                  announcement: _latestAnnouncement!,
                  onDismiss: () {
                    setState(() => _isAnnouncementDismissed = true);
                  },
                  onJoin: () {
                    context.push(AppRoutes.membership);
                  },
                ),

              const SizedBox(height: 8),

              // 2. Top Banner Carousel (Instant Render - 0ms delay)
              HomeBannerCarousel(
                onJoinCareer: () => context.push(AppRoutes.careers),
                onExploreCourses: () => context.go(AppRoutes.courses),
                onGetMembership: () => context.push(AppRoutes.membership),
                onSeeServices: () => context.go(AppRoutes.services),
              ),

              const SizedBox(height: 8),

              // 3. What We Provide (2x2 Matrix - Instant Render)
              HomeWeProvideSection(
                onItesTap: () => context.go(AppRoutes.services, extra: 'ITES Services'),
                onDigitalServicesTap: () => context.go(AppRoutes.services, extra: 'Digital Services'),
                onPublicEnterpriseTap: () => context.go(AppRoutes.services, extra: 'Enterprise Solutions'),
                onAcademiaTap: () => context.go(AppRoutes.courses),
              ),

              const SizedBox(height: 8),

              // 4. API-Driven Featured Training Programs (Live online programs from Wix API)
              HomeTopCoursesSection(
                courses: _featuredCourses,
                isLoading: _isCoursesLoading,
                onViewAll: () => context.go(AppRoutes.courses),
                onJoinCourse: _handleJoinCourse,
                onCourseTap: (course) =>
                    context.push(AppRoutes.courseDetailPath(course.id), extra: course),
              ),

              const SizedBox(height: 8),

              // 5. Top ITES Products (Data from Services tab)
              HomeTopServicesSection(
                title: 'Top ITES Products',
                services: _itesProducts,
                isLoading: _isServicesLoading,
                onViewAll: () => context.go(AppRoutes.services, extra: 'ITES Services'),
                onServiceTap: (service) =>
                    context.push(AppRoutes.serviceDetailPath(service.id), extra: service),
              ),

              const SizedBox(height: 8),

              // 6. Enterprise Solutions (Data from Services tab)
              HomeTopServicesSection(
                title: 'Enterprise Solutions',
                services: _enterpriseSolutions,
                isLoading: _isServicesLoading,
                onViewAll: () => context.go(AppRoutes.services, extra: 'Enterprise Solutions'),
                onServiceTap: (service) =>
                    context.push(AppRoutes.serviceDetailPath(service.id), extra: service),
              ),

              const SizedBox(height: 8),

              // 7. AI Products (Data from Services tab)
              HomeTopServicesSection(
                title: 'AI Products',
                services: _aiProducts,
                isLoading: _isServicesLoading,
                onViewAll: () => context.go(AppRoutes.services, extra: 'AI Services'),
                onServiceTap: (service) =>
                    context.push(AppRoutes.serviceDetailPath(service.id), extra: service),
              ),

              // Comfortable bottom padding above the bottom navbar
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
