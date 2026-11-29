import 'package:upskill_consultancy/src/features/my_learning/data/models/course_curriculum_catalog.dart';
import 'package:upskill_consultancy/src/utils/typedefs.dart';
import 'package:upskill_consultancy/src/features/my_learning/data/models/enrollment_model.dart';

abstract class MyLearningRepository {
  FutureEither<List<EnrollmentModel>> getEnrolledCourses();
  FutureEither<List<EnrollmentModel>> getCompletedCourses();
  FutureEither<EnrollmentModel?> getContinueLearningCourse();
  FutureEither<int> getCertificatesCount();
  FutureEither<List<ProgramModuleModel>> getProgramCurriculum(String programId);
  FutureEither<EnrollmentModel> enrollInCourse({
    required String courseId,
    required String courseTitle,
    String? courseCategory,
    String? instructor,
    int? totalModules,
    String? planName,
    String? planPrice,
    String? planId,
  });
  FutureEither<void> updateCourseProgress({
    required String courseId,
    required double progress,
    required int completedSteps,
    required int totalSteps,
    String? currentModuleTitle,
  });
}
