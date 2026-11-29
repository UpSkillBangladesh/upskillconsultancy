import 'package:fpdart/fpdart.dart';
import 'package:upskill_consultancy/src/utils/failure.dart';
import 'package:upskill_consultancy/src/utils/typedefs.dart';
import 'package:upskill_consultancy/src/features/courses/data/models/course_model.dart';
import 'package:upskill_consultancy/src/features/courses/domain/repositories/courses_repository.dart';
import 'package:upskill_consultancy/src/services/dio_service.dart';

/// Wix API Courses Repository Implementation.
///
/// Direct Live Endpoints for testing:
/// - GET https://www.upskillconsultancy.com/_functions/programs
/// - GET https://www.upskillconsultancy.com/_functions/programs?active=true&limit=20
/// - GET https://www.upskillconsultancy.com/_functions/program/:id
class CoursesRepositoryImpl implements CoursesRepository {
  static const List<String> _categories = [
    'All',
    'Software Engineering',
    'Cloud & DevOps',
    'QA Automation',
    'Data & AI',
    'Cyber Security',
  ];

  static const List<CourseModel> _mockCourses = [
    CourseModel(
      id: 'course_wix_001',
      title: 'Full Stack Web & Mobile App Development',
      category: 'Software Engineering',
      description:
          'Master modern cross-platform mobile apps with Flutter, along with enterprise REST APIs, database design, and cloud deployments.',
      instructor: 'Md Rasel Ahmed',
      rating: 4.9,
      reviewsCount: 1240,
      duration: '24 Weeks',
      level: 'Beginner to Advanced',
      price: 499,
      originalPrice: 799,
      isFeatured: true,
      isTopCourse: true,
      modulesCount: 24,
      thumbnailUrl:
          'https://images.unsplash.com/photo-1498050108023-c5249f4df085?w=600&auto=format&fit=crop&q=80',
      tags: ['Flutter', 'Dart', 'Node.js', 'PostgreSQL', 'Docker'],
    ),
    CourseModel(
      id: 'course_wix_002',
      title: 'DevOps & Cloud Architecture (AWS / GCP)',
      category: 'Cloud & DevOps',
      description:
          'Learn CI/CD automation pipelines, infrastructure as code with Terraform, Docker containers, and Kubernetes orchestration in cloud environments.',
      instructor: 'Md Rasel Ahmed',
      rating: 4.8,
      reviewsCount: 890,
      duration: '16 Weeks',
      level: 'Intermediate',
      price: 399,
      originalPrice: 599,
      isFeatured: true,
      isTopCourse: true,
      modulesCount: 16,
      thumbnailUrl:
          'https://images.unsplash.com/photo-1667372393119-3d4c48d07fc9?w=600&auto=format&fit=crop&q=80',
      tags: ['AWS', 'GCP', 'Kubernetes', 'Terraform', 'CI/CD'],
    ),
    CourseModel(
      id: 'course_wix_003',
      title: 'QA Automation & SDET Specialization',
      category: 'QA Automation',
      description:
          'Comprehensive quality assurance engineering covering Selenium, Appium, Playwright, API test automation, and performance testing with JMeter.',
      instructor: 'Md Rasel Ahmed',
      rating: 4.9,
      reviewsCount: 980,
      duration: '14 Weeks',
      level: 'Beginner to Advanced',
      price: 349,
      originalPrice: 499,
      isFeatured: true,
      isTopCourse: true,
      modulesCount: 14,
      thumbnailUrl:
          'https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=600&auto=format&fit=crop&q=80',
      tags: ['Selenium', 'Playwright', 'API Testing', 'Java', 'JMeter'],
    ),
    CourseModel(
      id: 'course_wix_004',
      title: 'Data Engineering, Big Data & Applied AI',
      category: 'Data & AI',
      description:
          'Build scalable data pipelines with Apache Spark, Kafka, Python, data warehousing with Snowflake, and LLM-powered enterprise integrations.',
      instructor: 'Md Rasel Ahmed',
      rating: 4.9,
      reviewsCount: 650,
      duration: '20 Weeks',
      level: 'Intermediate',
      price: 549,
      originalPrice: 850,
      isFeatured: true,
      isTopCourse: true,
      modulesCount: 20,
      thumbnailUrl:
          'https://images.unsplash.com/photo-1555949963-aa79dcee981c?w=600&auto=format&fit=crop&q=80',
      tags: ['Python', 'Apache Spark', 'Kafka', 'Snowflake', 'LLMs'],
    ),
    CourseModel(
      id: 'course_wix_005',
      title: 'Cybersecurity Fundamentals & SOC Analyst',
      category: 'Cyber Security',
      description:
          'Learn network defense, ethical penetration testing, SIEM monitoring, threat detection, and incident response for modern enterprise infrastructure.',
      instructor: 'Md Rasel Ahmed',
      rating: 4.8,
      reviewsCount: 520,
      duration: '18 Weeks',
      level: 'Beginner to Intermediate',
      price: 449,
      originalPrice: 650,
      isFeatured: true,
      isTopCourse: true,
      modulesCount: 18,
      thumbnailUrl:
          'https://images.unsplash.com/photo-1550751827-4bd374c3f58b?w=600&auto=format&fit=crop&q=80',
      tags: ['Network Security', 'SOC', 'SIEM', 'Threat Analysis'],
    ),
  ];

  static List<CourseModel> _getFallbackCourses(String? category, String? searchQuery) {
    var list = _mockCourses;
    if (category != null && category.isNotEmpty && category != 'All') {
      final catLower = category.toLowerCase().trim();
      list = list.where((c) => c.category.toLowerCase().contains(catLower)).toList();
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.toLowerCase().trim();
      list = list.where((c) =>
        c.title.toLowerCase().contains(q) ||
        c.description.toLowerCase().contains(q)
      ).toList();
    }
    return list;
  }

  static bool _isService(String id, String title) {
    if (id == '1ee19a03-c338-44fc-8fa3-343408f17a5b') return true;
    final t = title.toLowerCase().trim();
    if (t == 'motion graphics' || t.contains('appointment') || t.contains('service')) {
      return true;
    }
    return false;
  }

  static CourseModel _mapCourseItem(Map<String, dynamic> raw) {
    return CourseModel.fromJson(raw);
  }

  @override
  FutureEither<List<CourseModel>> getCourses({
    String? category,
    String? searchQuery,
  }) async {
    final queryParams = <String, dynamic>{
      'active': 'true',
      'limit': 50,
    };
    if (category != null && category.isNotEmpty && category != 'All') {
      queryParams['category'] = category;
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      queryParams['search'] = searchQuery.trim();
    }

    // Live endpoint: GET https://www.upskillconsultancy.com/_functions/programs
    final res = await DioService.instance.get('/programs', queryParameters: queryParams);
    return res.fold(
      (failure) => left<Failure, List<CourseModel>>(failure),
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            final dynamic payload = data['data'];
            final List<dynamic> items = (payload is Map<String, dynamic> && payload['items'] is List)
                ? payload['items'] as List<dynamic>
                : (payload is List ? payload : []);

            final courses = items
                .whereType<Map<String, dynamic>>()
                .where((e) {
                  final id = (e['_id'] ?? e['id'] ?? '').toString();
                  final title = (e['title'] ?? e['name'] ?? '').toString();
                  return !_isService(id, title);
                })
                .map(_mapCourseItem)
                .toList();

            var filtered = courses;

            // 1. Client-side category filtering
            if (category != null && category.isNotEmpty && category != 'All') {
              final catLower = category.toLowerCase().trim();
              filtered = filtered.where((c) {
                final cCat = c.category.toLowerCase().trim();
                final cTrack = c.trackName.toLowerCase().trim();
                final cTitle = c.title.toLowerCase().trim();
                return cCat == catLower ||
                    cCat.contains(catLower) ||
                    cTrack.contains(catLower) ||
                    (catLower.contains('qa') && (cTrack.contains('qa') || cCat.contains('qa') || cTitle.contains('qa') || cTitle.contains('test'))) ||
                    (catLower.contains('cloud') && (cTrack.contains('cloud') || cCat.contains('cloud') || cTitle.contains('aws') || cTitle.contains('cloud') || cTitle.contains('devops'))) ||
                    (catLower.contains('cyber') && (cTrack.contains('cyber') || cCat.contains('cyber') || cTitle.contains('security') || cTitle.contains('cyber'))) ||
                    (catLower.contains('data') && (cTrack.contains('data') || cCat.contains('data') || cTitle.contains('data') || cTitle.contains('ai'))) ||
                    (catLower.contains('software') && (cTrack.contains('software') || cCat.contains('software') || cTitle.contains('full stack') || cTitle.contains('react') || cTitle.contains('python')));
              }).toList();
            }

            // 2. Client-side tokenized search query filtering
            if (searchQuery != null && searchQuery.trim().isNotEmpty) {
              final q = searchQuery.toLowerCase().trim();
              final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
              filtered = filtered.where((c) {
                final searchableText = '${c.title} ${c.trackName} ${c.category} ${c.description} ${c.displayInstructor} ${c.tags.join(" ")} ${c.requiredPlanName}'.toLowerCase();
                return tokens.every((token) => searchableText.contains(token));
              }).toList();
            }

            if (filtered.isNotEmpty) {
              return right<Failure, List<CourseModel>>(filtered);
            }
            return right<Failure, List<CourseModel>>(_getFallbackCourses(category, searchQuery));
          }
          return right<Failure, List<CourseModel>>(_getFallbackCourses(category, searchQuery));
        } catch (e) {
          return right<Failure, List<CourseModel>>(_getFallbackCourses(category, searchQuery));
        }
      },
    );
  }

  @override
  FutureEither<List<CourseModel>> getTopCourses() async {
    return getFeaturedCourses();
  }

  @override
  FutureEither<List<CourseModel>> getFeaturedCourses() async {
    // Live endpoint: GET https://www.upskillconsultancy.com/_functions/programs?limit=5
    final res = await DioService.instance.get('/programs', queryParameters: {
      'limit': 5,
    });

    return res.fold(
      (failure) => right<Failure, List<CourseModel>>(_mockCourses),
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            final dynamic payload = data['data'];
            final List<dynamic> items = (payload is Map<String, dynamic> && payload['items'] is List)
                ? payload['items'] as List<dynamic>
                : (payload is List ? payload : []);

            final courses = items
                .whereType<Map<String, dynamic>>()
                .where((e) {
                  final id = (e['_id'] ?? e['id'] ?? '').toString();
                  final title = (e['title'] ?? e['name'] ?? '').toString();
                  return !_isService(id, title);
                })
                .map(_mapCourseItem)
                .toList();
            if (courses.isNotEmpty) {
              return right<Failure, List<CourseModel>>(courses);
            }
          }
          return right<Failure, List<CourseModel>>(_mockCourses);
        } catch (e) {
          return right<Failure, List<CourseModel>>(_mockCourses);
        }
      },
    );
  }

  @override
  FutureEither<CourseModel> getCourseById(String id) async {
    // 1. Direct Live endpoint: GET https://www.upskillconsultancy.com/_functions/program/:id
    final res = await DioService.instance.get('/program/$id');
    final result = res.fold<CourseModel?>(
      (_) => null,
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            final dynamic payload = data['data'];
            if (payload is Map<String, dynamic>) {
              return CourseModel.fromJson(payload);
            }
          }
          return null;
        } catch (_) {
          return null;
        }
      },
    );

    if (result != null) {
      return right<Failure, CourseModel>(result);
    }

    // 2. Search in mock courses
    final mockMatch = _mockCourses.where((c) => c.id == id).firstOrNull;
    if (mockMatch != null) {
      return right<Failure, CourseModel>(mockMatch);
    }

    // 3. Fallback: Search in full programs catalog
    final allProgramsRes = await getCourses();
    return allProgramsRes.fold(
      (failure) => left<Failure, CourseModel>(failure),
      (courses) {
        final match = courses.where((c) => c.id == id).firstOrNull;
        if (match != null) {
          return right<Failure, CourseModel>(match);
        }
        return left<Failure, CourseModel>(const ServerFailure('Course not found'));
      },
    );
  }

  @override
  FutureEither<List<String>> getCategories() async {
    return right<Failure, List<String>>(_categories);
  }
}
