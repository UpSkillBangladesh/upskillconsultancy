import 'dart:convert';
import 'package:fpdart/fpdart.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/models/course_curriculum_catalog.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/models/enrollment_model.dart';
import 'package:upskill_consultancy/src/features/my_learning/domain/repositories/my_learning_repository.dart';
import 'package:upskill_consultancy/src/services/dio_service.dart';
import 'package:upskill_consultancy/src/services/storage_service.dart';
import 'package:upskill_consultancy/src/utils/failure.dart';
import 'package:upskill_consultancy/src/utils/typedefs.dart';

/// Wix API-Connected MyLearning Repository Implementation (Remote-First with Safe User-Scoped Local Cache).
class MyLearningRepositoryImpl implements MyLearningRepository {
  String? _getUserKey() {
    try {
      final rawUser = StorageService.instance.getString('uc_auth_user_data');
      if (rawUser != null && rawUser.isNotEmpty) {
        final map = jsonDecode(rawUser) as Map<String, dynamic>;
        final email = map['email']?.toString() ?? map['loginEmail']?.toString();
        final id = map['id']?.toString() ?? map['_id']?.toString() ?? map['memberId']?.toString();
        final keyId = (email != null && email.isNotEmpty) ? email : id;
        if (keyId != null && keyId.isNotEmpty) {
          return 'uc_enrollments_${keyId.toLowerCase().trim()}';
        }
      }
    } catch (_) {}
    return null;
  }

  static bool _isNonProgram(String courseId, String title, [String? category, String? status]) {
    if (courseId == '1ee19a03-c338-44fc-8fa3-343408f17a5b') return true;
    if (courseId.startsWith('consultancy_') ||
        courseId.startsWith('lead_') ||
        courseId.startsWith('career_')) {
      return true;
    }

    final cat = (category ?? '').toUpperCase().trim();
    if (cat == 'DEMO_REQUEST' ||
        cat == 'CONSULTATION_REQUEST' ||
        cat == 'CAREER_APPLICATION' ||
        cat.startsWith('CAREER') ||
        cat.contains('ITES') ||
        cat.contains('SOLUTION')) {
      return true;
    }

    final st = (status ?? '').toUpperCase().trim();
    if (st == 'NEW_LEAD' || st == 'CONTACTED' || st == 'NEW_CANDIDATE') return true;

    final lower = title.toLowerCase().trim();
    if (lower.isEmpty) return true;
    if (lower.startsWith('career application') ||
        lower == 'motion graphics' ||
        lower.contains('appointment') ||
        lower.contains('consultancy') ||
        lower.contains('consultation') ||
        lower.contains('live demo') ||
        lower.contains('demo request') ||
        lower.contains('upcare') ||
        lower.contains('upsales') ||
        lower.contains('omni smart') ||
        lower.contains('soc defense') ||
        lower.contains('scada') ||
        lower.contains('e-government')) {
      return true;
    }
    return false;
  }

  List<EnrollmentModel> _loadLocal() {
    final key = _getUserKey();
    if (key == null) return [];
    try {
      final raw = StorageService.instance.getString(key);
      if (raw != null && raw.isNotEmpty && raw != '[]') {
        final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
        final parsed = list
            .map((e) => EnrollmentModel.fromJson(e as Map<String, dynamic>))
            .where((e) => !_isNonProgram(e.courseId, e.courseTitle, e.courseCategory))
            .toList();
        if (parsed.isNotEmpty) return parsed;
      }

      // Safe migration check: if scoped key is empty, check legacy global key
      final legacyRaw = StorageService.instance.getString('uc_user_enrollments');
      if (legacyRaw != null && legacyRaw.isNotEmpty && legacyRaw != '[]') {
        final List<dynamic> list = jsonDecode(legacyRaw) as List<dynamic>;
        final parsed = list
            .map((e) => EnrollmentModel.fromJson(e as Map<String, dynamic>))
            .where((e) => !_isNonProgram(e.courseId, e.courseTitle, e.courseCategory))
            .toList();
        if (parsed.isNotEmpty) {
          StorageService.instance.setString(key, legacyRaw);
          StorageService.instance.remove('uc_user_enrollments');
          return parsed;
        }
      }
    } catch (_) {}
    return [];
  }

  Future<void> _saveLocal(List<EnrollmentModel> list) async {
    final key = _getUserKey();
    if (key == null) return;
    try {
      final sanitized = list
          .where((e) => !_isNonProgram(e.courseId, e.courseTitle, e.courseCategory))
          .toList();
      final jsonStr = jsonEncode(sanitized.map((e) => e.toJson()).toList());
      await StorageService.instance.setString(key, jsonStr);
    } catch (_) {}
  }

  @override
  FutureEither<List<EnrollmentModel>> getEnrolledCourses() async {
    String? email;
    String? memberId;
    List<String> userEnrolledCourseIds = [];
    try {
      final rawUser = StorageService.instance.getString('uc_auth_user_data');
      if (rawUser != null && rawUser.isNotEmpty) {
        final map = jsonDecode(rawUser) as Map<String, dynamic>;
        email = map['email']?.toString() ?? map['loginEmail']?.toString();
        memberId = map['id']?.toString() ??
            map['_id']?.toString() ??
            map['memberId']?.toString();
        final rawIds = map['enrolledCourseIds'];
        if (rawIds is List) {
          userEnrolledCourseIds = rawIds.map((e) => e.toString()).toList();
        }
      }
    } catch (_) {}

    final localList = _loadLocal();

    // Unauthenticated users without any local or remote enrollments
    if ((email == null || email.isEmpty) &&
        (memberId == null || memberId.isEmpty) &&
        localList.isEmpty) {
      return right(<EnrollmentModel>[]);
    }

    // 1. Try remote Wix API for user programs
    final res = await DioService.instance.get(
      '/myPrograms',
      queryParameters: {
        if (email != null && email.isNotEmpty) 'email': email,
        if (memberId != null && memberId.isNotEmpty) 'memberId': memberId,
      },
    );

    return res.fold(
      (_) {
        // Fallback to locally saved enrollments for this specific user if offline or network error
        return right(localList.where((e) => !e.isCompleted).toList());
      },
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            final dynamic payload = data['data'];
            final List<dynamic> items =
                (payload is Map<String, dynamic> && payload['items'] is List)
                    ? payload['items'] as List<dynamic>
                    : (payload is List ? payload : []);

            final Map<String, EnrollmentModel> localMap = {
              for (final local in localList) local.courseId: local,
            };

            final List<EnrollmentModel> remoteList = [];

            // Parse ONLY real Online Programs (strictly exclude services and leads)
            for (final rawItem in items) {
              if (rawItem is Map<String, dynamic>) {
                final courseId = (rawItem['programId'] ??
                        rawItem['_id'] ??
                        rawItem['id'] ??
                        '')
                    .toString();
                final rawTitle = (rawItem['title'] ??
                        rawItem['name'] ??
                        rawItem['courseTitle'] ??
                        '')
                    .toString();
                final rawCat = rawItem['category']?.toString();
                final rawStatus = rawItem['status']?.toString();

                // Skip any booking services or leads
                if (_isNonProgram(courseId, rawTitle, rawCat, rawStatus)) {
                  continue;
                }

                if (courseId.isNotEmpty) {
                  final existing = localMap[courseId];
                  final resolvedTitle = rawTitle.isNotEmpty
                      ? rawTitle
                      : (existing?.courseTitle ?? '');
                  final resolvedCategory = (rawCat != null && rawCat.isNotEmpty)
                      ? rawCat
                      : (existing?.courseCategory ?? '');

                  remoteList.add(EnrollmentModel(
                    id: rawItem['_id'] ??
                        rawItem['id'] ??
                        (existing?.id ?? 'prog_$courseId'),
                    courseId: courseId,
                    courseTitle: resolvedTitle,
                    courseCategory: resolvedCategory,
                    instructor:
                        rawItem['instructor'] ?? (existing?.instructor ?? 'UpSkill Faculty'),
                    progress: (rawItem['progress'] is num)
                        ? (rawItem['progress'] as num).toDouble() / 100
                        : (existing?.progress ?? 0.0),
                    currentModuleTitle: rawItem['currentModule'] ??
                        (existing?.currentModuleTitle ?? ''),
                    completedModules: rawItem['completedSteps'] ??
                        (existing?.completedModules ?? 0),
                    totalModules:
                        rawItem['totalSteps'] ?? (existing?.totalModules ?? 0),
                    isCompleted: rawItem['status'] == 'COMPLETED' ||
                        (existing?.isCompleted ?? false),
                    certificateEarned: rawItem['certificateEarned'] == true ||
                        (existing?.certificateEarned ?? false),
                    planName: rawItem['planName']?.toString() ??
                        rawItem['plan']?.toString() ??
                        existing?.planName,
                    planPrice: rawItem['price']?.toString() ??
                        rawItem['planPrice']?.toString() ??
                        existing?.planPrice,
                    lastAccessedAt: existing?.lastAccessedAt ?? DateTime.now(),
                    imageUrl: rawItem['imageUrl']?.toString() ??
                        rawItem['imageURL']?.toString() ??
                        rawItem['coverImage']?.toString() ??
                        rawItem['thumbnailUrl']?.toString() ??
                        rawItem['image']?.toString() ??
                        existing?.imageUrl,
                  ));
                }
              }
            }

            // MERGE strategy: Never wipe out local courses when remote returns fewer items
            final Map<String, EnrollmentModel> mergedMap = {};

            // A. Keep all local enrollments (ensures immediately enrolled courses never disappear)
            for (final local in localList) {
              if (local.courseId.isNotEmpty) {
                mergedMap[local.courseId] = local;
              }
            }

            // B. Overlay remote items (update progress and authoritative details)
            for (final remote in remoteList) {
              final existing = mergedMap[remote.courseId];
              if (existing != null) {
                mergedMap[remote.courseId] = remote.copyWith(
                  progress: remote.progress > 0 ? remote.progress : existing.progress,
                  completedModules: remote.completedModules > 0
                      ? remote.completedModules
                      : existing.completedModules,
                  totalModules: remote.totalModules > 0
                      ? remote.totalModules
                      : existing.totalModules,
                  currentModuleTitle: remote.currentModuleTitle.isNotEmpty
                      ? remote.currentModuleTitle
                      : existing.currentModuleTitle,
                  imageUrl: (remote.imageUrl != null && remote.imageUrl!.isNotEmpty)
                      ? remote.imageUrl
                      : existing.imageUrl,
                );
              } else {
                mergedMap[remote.courseId] = remote;
              }
            }

            // C. Also verify courses from AppUser.enrolledCourseIds
            for (final courseId in userEnrolledCourseIds) {
              if (courseId.isNotEmpty && !mergedMap.containsKey(courseId)) {
                mergedMap[courseId] = EnrollmentModel(
                  id: 'enr_$courseId',
                  courseId: courseId,
                  courseTitle: 'UpSkill Training Program',
                  courseCategory: 'Academia',
                  instructor: 'UpSkill Faculty',
                  progress: 0,
                  currentModuleTitle: '',
                  completedModules: 0,
                  totalModules: 12,
                  isCompleted: false,
                  certificateEarned: false,
                  lastAccessedAt: DateTime.now(),
                );
              }
            }

            final combinedList = mergedMap.values.toList();
            _saveLocal(combinedList);
            return right(combinedList.where((e) => !e.isCompleted).toList());
          }

          return right(localList.where((e) => !e.isCompleted).toList());
        } catch (_) {
          return right(localList.where((e) => !e.isCompleted).toList());
        }
      },
    );
  }

  @override
  FutureEither<List<EnrollmentModel>> getCompletedCourses() async {
    if (_getUserKey() == null) return right(<EnrollmentModel>[]);
    final all = _loadLocal();
    final completed = all.where((e) => e.isCompleted).toList();
    return right(completed);
  }

  @override
  FutureEither<EnrollmentModel?> getContinueLearningCourse() async {
    if (_getUserKey() == null) return right(null);
    final all = _loadLocal();
    final active = all.where((e) => !e.isCompleted).firstOrNull;
    return right(active);
  }

  @override
  FutureEither<int> getCertificatesCount() async {
    if (_getUserKey() == null) return right(0);
    final all = _loadLocal();
    final count = all.where((e) => e.certificateEarned).length;
    return right(count);
  }

  @override
  FutureEither<EnrollmentModel> enrollInCourse({
    required String courseId,
    required String courseTitle,
    String? courseCategory,
    String? instructor,
    int? totalModules,
    String? planName,
    String? planPrice,
    String? planId,
  }) async {
    final all = _loadLocal();
    final existingIdx = all.indexWhere((e) => e.courseId == courseId);

    if (existingIdx >= 0) {
      return right(all[existingIdx]);
    }

    final selectedPlan = planName ?? 'Paid in Full';
    final selectedPrice = planPrice ?? '3000';

    // Retrieve active student's email and memberId from local storage
    String? email;
    String? memberId;
    try {
      final rawUser = StorageService.instance.getString('uc_auth_user_data');
      if (rawUser != null && rawUser.isNotEmpty) {
        final map = jsonDecode(rawUser) as Map<String, dynamic>;
        email = map['email']?.toString() ?? map['loginEmail']?.toString();
        memberId = map['id']?.toString() ??
            map['_id']?.toString() ??
            map['memberId']?.toString();
      }
    } catch (_) {}

    // Post to Wix backend with user credentials
    await DioService.instance.post('/joinProgram', data: {
      'programId': courseId,
      'courseTitle': courseTitle,
      if (email != null && email.isNotEmpty) 'email': email,
      if (memberId != null && memberId.isNotEmpty) 'memberId': memberId,
      'planName': selectedPlan,
      'price': selectedPrice,
      if (planId != null && planId.isNotEmpty) 'planId': planId,
      'status': 'ACTIVE',
      'joinedAt': DateTime.now().toIso8601String(),
    });

    final newEnrollment = EnrollmentModel(
      id: 'enroll_${DateTime.now().millisecondsSinceEpoch}',
      courseId: courseId,
      courseTitle: courseTitle,
      courseCategory: courseCategory ?? '',
      instructor: instructor ?? '',
      progress: 0,
      currentModuleTitle: '',
      completedModules: 0,
      totalModules: totalModules ?? 0,
      isCompleted: false,
      certificateEarned: false,
      planName: selectedPlan,
      planPrice: selectedPrice,
      lastAccessedAt: DateTime.now(),
    );

    all.insert(0, newEnrollment);
    await _saveLocal(all);

    return right(newEnrollment);
  }

  @override
  FutureEither<void> updateCourseProgress({
    required String courseId,
    required double progress,
    required int completedSteps,
    required int totalSteps,
    String? currentModuleTitle,
  }) async {
    final all = _loadLocal();
    final idx = all.indexWhere((e) => e.courseId == courseId);
    if (idx >= 0) {
      final existing = all[idx];
      all[idx] = existing.copyWith(
        progress: progress,
        completedModules: completedSteps,
        totalModules: totalSteps,
        currentModuleTitle: currentModuleTitle ?? existing.currentModuleTitle,
        isCompleted: completedSteps >= totalSteps && totalSteps > 0,
        certificateEarned: completedSteps >= totalSteps && totalSteps > 0,
      );
      await _saveLocal(all);
    }
    return right(null);
  }

  @override
  FutureEither<List<ProgramModuleModel>> getProgramCurriculum(
      String programId) async {
    final res = await DioService.instance.get(
      '/programCurriculum',
      queryParameters: {'programId': programId},
    );

    return res.fold(
      (failure) async {
        // Fallback try with path param
        final retry = await DioService.instance.get('/programCurriculum/$programId');
        return retry.fold(
          (_) => right<Failure, List<ProgramModuleModel>>([]),
          (response) => _parseCurriculum(response.data),
        );
      },
      (response) => _parseCurriculum(response.data),
    );
  }

  Either<Failure, List<ProgramModuleModel>> _parseCurriculum(dynamic data) {
    try {
      List<dynamic> stepsRaw = [];

      if (data is Map<String, dynamic>) {
        final payload = data['data'];
        if (payload is Map<String, dynamic> && payload['steps'] is List) {
          stepsRaw = payload['steps'] as List<dynamic>;
        } else if (payload is Map<String, dynamic> && payload['curriculum'] is List) {
          stepsRaw = payload['curriculum'] as List<dynamic>;
        } else if (payload is List) {
          stepsRaw = payload;
        } else if (data['curriculum'] is List) {
          stepsRaw = data['curriculum'] as List<dynamic>;
        } else if (data['steps'] is List) {
          stepsRaw = data['steps'] as List<dynamic>;
        }
      } else if (data is List) {
        stepsRaw = data;
      }

      if (stepsRaw.isEmpty) {
        return right([]);
      }

      final Map<String, List<ProgramStepModel>> moduleMap = {};

      for (var i = 0; i < stepsRaw.length; i++) {
        final step = stepsRaw[i];
        if (step is Map<String, dynamic>) {
          final modName = (step['moduleName'] ?? 'Curriculum').toString();
          final stepModel = ProgramStepModel.fromJson(step, i + 1);
          moduleMap.putIfAbsent(modName, () => []).add(stepModel);
        }
      }

      final List<ProgramModuleModel> modules = [];
      var modIdx = 1;
      moduleMap.forEach((title, steps) {
        modules.add(
          ProgramModuleModel(
            id: 'mod_$modIdx',
            title: title,
            isOverview: modIdx == 1,
            steps: steps,
          ),
        );
        modIdx++;
      });

      return right(modules);
    } catch (_) {
      return right([]);
    }
  }
}
