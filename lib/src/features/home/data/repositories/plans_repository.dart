import 'package:fpdart/fpdart.dart';
import 'package:upskill_consultancy/src/features/home/data/models/membership_plan_model.dart';
import 'package:upskill_consultancy/src/services/dio_service.dart';
import 'package:upskill_consultancy/src/utils/failure.dart';
import 'package:upskill_consultancy/src/utils/typedefs.dart';

abstract class PlansRepository {
  FutureEither<List<MembershipPlanModel>> getPlans();
}

class PlansRepositoryImpl implements PlansRepository {
  @override
  FutureEither<List<MembershipPlanModel>> getPlans() async {
    // Wix endpoint: GET https://www.upskillconsultancy.com/_functions/plans
    final res = await DioService.instance.get('/plans');

    return res.fold(
      (failure) {
        // Return default fallback plans if network is unreachable
        return right<Failure, List<MembershipPlanModel>>(MembershipPlanModel.defaultPlans);
      },
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            final dynamic payload = data['data'];
            final List<dynamic> items = (payload is Map<String, dynamic> && payload['items'] is List)
                ? payload['items'] as List<dynamic>
                : (payload is List ? payload : []);

            if (items.isNotEmpty) {
              final plans = items
                  .whereType<Map<String, dynamic>>()
                  .map((e) => MembershipPlanModel.fromJson(e))
                  .toList();

              // Sort so that Academic Unlimited or highest value is featured
              plans.sort((a, b) {
                final priceA = double.tryParse(a.price) ?? 0;
                final priceB = double.tryParse(b.price) ?? 0;
                return priceB.compareTo(priceA); // Highest first ($3000, $1000, $500)
              });

              return right<Failure, List<MembershipPlanModel>>(plans);
            }
          }
          return right<Failure, List<MembershipPlanModel>>(MembershipPlanModel.defaultPlans);
        } catch (_) {
          return right<Failure, List<MembershipPlanModel>>(MembershipPlanModel.defaultPlans);
        }
      },
    );
  }
}
