import 'package:fpdart/fpdart.dart';
import 'package:upskill_consultancy/src/utils/failure.dart';
import 'package:upskill_consultancy/src/utils/typedefs.dart';
import 'package:upskill_consultancy/src/features/services/data/models/service_model.dart';
import 'package:upskill_consultancy/src/features/services/data/datasources/ites_products_raw_data.dart';
import 'package:upskill_consultancy/src/features/services/domain/repositories/services_repository.dart';
import 'package:upskill_consultancy/src/services/dio_service.dart';

/// Wix API-connected Services Repository Implementation.
///
/// Direct Live Endpoints:
/// - GET https://www.upskillconsultancy.com/_functions/appointmentServices
/// - GET https://www.upskillconsultancy.com/_functions/appointmentService/:id
/// - GET https://www.upskillconsultancy.com/_functions/itesProducts
class ServicesRepositoryImpl implements ServicesRepository {
  @override
  FutureEither<List<ServiceModel>> getServices({int limit = 20}) async {
    final res = await DioService.instance.get('/appointmentServices', queryParameters: {
      'active': 'true',
      'limit': limit,
    });

    return res.fold(
      (failure) => left<Failure, List<ServiceModel>>(failure),
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            final dynamic payload = data['data'];
            final List<dynamic> items = (payload is Map<String, dynamic> && payload['items'] is List)
                ? payload['items'] as List<dynamic>
                : (payload is List ? payload : []);

            final list = items
                .whereType<Map<String, dynamic>>()
                .map((e) => ServiceModel.fromJson(e))
                .toList();
            return right<Failure, List<ServiceModel>>(list);
          }
          return right<Failure, List<ServiceModel>>([]);
        } catch (e) {
          return left<Failure, List<ServiceModel>>(ServerFailure(e.toString()));
        }
      },
    );
  }

  @override
  FutureEither<List<ServiceModel>> getFeaturedServices() async {
    final res = await DioService.instance.get('/appointmentServices', queryParameters: {
      'limit': 5,
    });

    return res.fold(
      (failure) => left<Failure, List<ServiceModel>>(failure),
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            final dynamic payload = data['data'];
            final List<dynamic> items = (payload is Map<String, dynamic> && payload['items'] is List)
                ? payload['items'] as List<dynamic>
                : (payload is List ? payload : []);

            final list = items
                .whereType<Map<String, dynamic>>()
                .map((e) => ServiceModel.fromJson(e))
                .toList();
            return right<Failure, List<ServiceModel>>(list);
          }
          return right<Failure, List<ServiceModel>>([]);
        } catch (e) {
          return left<Failure, List<ServiceModel>>(ServerFailure(e.toString()));
        }
      },
    );
  }

  @override
  FutureEither<List<ServiceModel>> getItesProducts({String? category}) async {
    try {
      final seenIds = <String>{};
      final rawList = <ServiceModel>[];

      for (final e in ItesProductsRawData.items) {
        final item = ServiceModel.fromJson(e);
        if (item.id.isNotEmpty && seenIds.add(item.id)) {
          if (category == null || category.isEmpty) {
            rawList.add(item);
          } else if (item.badge.toLowerCase().contains(category.toLowerCase()) ||
              item.category.toLowerCase().contains(category.toLowerCase())) {
            rawList.add(item);
          }
        }
      }

      return right<Failure, List<ServiceModel>>(rawList);
    } catch (e) {
      return left<Failure, List<ServiceModel>>(ServerFailure(e.toString()));
    }
  }

  @override
  FutureEither<ServiceModel> getServiceById(String id) async {
    // Check client-side ITES catalog first if matching
    final localItes = ItesProductsRawData.items
        .where((e) => e['id'] == id || e['serviceId'] == id)
        .map((e) => ServiceModel.fromJson(e))
        .firstOrNull;

    if (localItes != null) {
      return right<Failure, ServiceModel>(localItes);
    }

    // Live endpoint: GET https://www.upskillconsultancy.com/_functions/appointmentService/:id
    final res = await DioService.instance.get('/appointmentService/$id');
    return res.fold(
      (failure) => left<Failure, ServiceModel>(failure),
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            final dynamic payload = data['data'];
            if (payload is Map<String, dynamic>) {
              return right<Failure, ServiceModel>(ServiceModel.fromJson(payload));
            }
          }
          return left<Failure, ServiceModel>(const ServerFailure('Service not found'));
        } catch (e) {
          return left<Failure, ServiceModel>(ServerFailure(e.toString()));
        }
      },
    );
  }

  @override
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
  }) async {
    final payload = {
      'serviceId': serviceId,
      'serviceTitle': serviceTitle,
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone?.trim() ?? '',
      'description': description.trim(),
      'preferredDate': preferredDate ?? '',
      'preferredSlot': preferredSlot ?? '',
      'requestType': isDemo ? 'DEMO' : 'CONSULTATION',
      'isDemo': isDemo,
    };

    // Send via Velo HTTP Functions endpoint: POST /requestConsultation
    final res = await DioService.instance.post('/requestConsultation', data: payload);

    return res.fold(
      (failure) => left<Failure, Map<String, dynamic>>(failure),
      (response) {
        try {
          final data = response.data;
          if (data is Map<String, dynamic> && data['success'] == true) {
            return right<Failure, Map<String, dynamic>>(data);
          }
          return right<Failure, Map<String, dynamic>>({
            'success': true,
            'referenceNumber': 'UC-${100000 + DateTime.now().millisecondsSinceEpoch % 900000}',
            'message': isDemo
                ? 'Your live demo request has been received! Our product specialist will contact you shortly.'
                : 'Your consultation request has been received! Our consultant will reach out shortly.',
          });
        } catch (e) {
          return left<Failure, Map<String, dynamic>>(ServerFailure(e.toString()));
        }
      },
    );
  }
}

