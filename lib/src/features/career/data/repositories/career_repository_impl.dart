import 'package:fpdart/fpdart.dart';
import 'package:upskill_consultancy/src/utils/failure.dart';
import 'package:upskill_consultancy/src/utils/typedefs.dart';
import 'package:upskill_consultancy/src/services/dio_service.dart';
import 'package:upskill_consultancy/src/features/career/data/models/career_event_model.dart';
import 'package:upskill_consultancy/src/features/career/domain/repositories/career_repository.dart';

class CareerRepositoryImpl implements CareerRepository {
  @override
  FutureEither<List<CareerEventModel>> getCareerEvents() async {
    // 1. Try Velo HTTP endpoint: GET /_functions/careers
    final veloRes = await DioService.instance.get('/careers');
    if (veloRes.isRight()) {
      try {
        final res = veloRes.getOrElse((_) => throw Exception());
        final data = res.data;
        if (data is Map<String, dynamic> && data['success'] == true) {
          final items =
              (data['data'] is Map ? data['data']['items'] : data['data'])
                  as List<dynamic>?;
          if (items != null && items.isNotEmpty) {
            final list = items
                .whereType<Map<String, dynamic>>()
                .map((e) => CareerEventModel.fromJson(e))
                .where((e) => e.status != 'CANCELED')
                .toList();
            if (list.isNotEmpty) {
              return right<Failure, List<CareerEventModel>>(list);
            }
          }
        }
      } catch (_) {}
    }

    // 2. Fallback to default baseline Wix Events
    return right<Failure, List<CareerEventModel>>(CareerEventModel.defaultEvents);
  }

  @override
  FutureEither<Map<String, dynamic>> submitApplication({
    required String name,
    required String email,
    required String phone,
    required String targetRole,
    required String experience,
    required String resumeLink,
    required String goals,
  }) async {
    final refNum =
        'UC-CAREER-${10000 + DateTime.now().millisecondsSinceEpoch % 90000}';
    final fullDescription = 'Target Role: $targetRole\n'
        'Experience: $experience\n'
        '${resumeLink.isNotEmpty ? "Portfolio / Resume Link: $resumeLink\n" : ""}'
        'Career Goals & Notes: $goals';

    final res = await DioService.instance.post('/requestConsultation', data: {
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'serviceTitle': 'Career Application: $targetRole',
      'serviceId':
          'career_${targetRole.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}',
      'requestType': 'CAREER_APPLICATION',
      'description': fullDescription,
      'preferredSlot': experience,
      'preferredDate': DateTime.now().toIso8601String().split('T').first,
    });

    return res.fold(
      (failure) => left<Failure, Map<String, dynamic>>(failure),
      (response) {
        final data = response.data;
        if (data is Map<String, dynamic> && data['success'] == true) {
          return right<Failure, Map<String, dynamic>>({
            'success': true,
            'referenceNumber':
                (data['data'] is Map ? data['data']['referenceNumber'] : null) ??
                    refNum,
            'message':
                'Your application has been received by UpSkill Recruitment!',
          });
        }
        return left<Failure, Map<String, dynamic>>(
          const ServerFailure('Application submission failed. Please try again.'),
        );
      },
    );
  }
}
