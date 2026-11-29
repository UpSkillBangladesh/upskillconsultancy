import 'package:upskill_consultancy/src/utils/typedefs.dart';
import 'package:upskill_consultancy/src/features/services/data/models/service_model.dart';

abstract class ServicesRepository {
  FutureEither<List<ServiceModel>> getServices();
  FutureEither<List<ServiceModel>> getFeaturedServices();
  FutureEither<List<ServiceModel>> getItesProducts({String? category});
  FutureEither<ServiceModel> getServiceById(String id);
  FutureEither<Map<String, dynamic>> submitConsultationRequest({
    required String serviceId,
    required String serviceTitle,
    required String name,
    required String email,
    required String description,
    String? phone,
    String? preferredDate,
    String? preferredSlot,
    bool isDemo = false,
  });
}

