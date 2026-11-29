import 'package:upskill_consultancy/src/utils/typedefs.dart';
import 'package:upskill_consultancy/src/features/career/data/models/career_event_model.dart';

abstract class CareerRepository {
  FutureEither<List<CareerEventModel>> getCareerEvents();
  FutureEither<Map<String, dynamic>> submitApplication({
    required String name,
    required String email,
    required String phone,
    required String targetRole,
    required String experience,
    required String resumeLink,
    required String goals,
  });
}
