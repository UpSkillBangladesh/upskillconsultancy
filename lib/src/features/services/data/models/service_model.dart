import 'package:equatable/equatable.dart';
import 'package:upskill_consultancy/src/shared/helpers/wix_media_helper.dart';

/// Rich module / feature block for ITES Products and Services
class ServiceFeatureModule extends Equatable {
  final String icon;
  final String title;
  final String description;

  const ServiceFeatureModule({
    required this.icon,
    required this.title,
    required this.description,
  });

  factory ServiceFeatureModule.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return ServiceFeatureModule(
        icon: json['icon']?.toString() ?? '✨',
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
      );
    } else if (json is String) {
      // Parse string if in format "Icon - Title: Description"
      return ServiceFeatureModule(
        icon: '✨',
        title: json,
        description: '',
      );
    }
    return const ServiceFeatureModule(icon: '✨', title: '', description: '');
  }

  Map<String, dynamic> toJson() => {
        'icon': icon,
        'title': title,
        'description': description,
      };

  @override
  List<Object?> get props => [icon, title, description];
}

/// Wix API-compatible Service Model.
/// Parses raw Wix Bookings objects cleanly on the client side.
class ServiceModel extends Equatable {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String iconName;
  final String badge;
  final String? imageUrl;
  final String duration;
  final double price;
  final String currency;
  final String location;
  final String serviceType;
  final String onlineBookingStatus;
  final List<String> features;
  final List<ServiceFeatureModule> modules;
  final bool isAvailable;
  final String? previewUrl;

  const ServiceModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.iconName,
    required this.badge,
    this.imageUrl,
    this.duration = '1 hour',
    this.price = 0.0,
    this.currency = 'USD',
    this.location = 'Online / Video Call',
    this.serviceType = 'APPOINTMENT',
    this.onlineBookingStatus = 'available',
    this.features = const [],
    this.modules = const [],
    this.isAvailable = true,
    this.previewUrl,
  });

  String get formattedPrice => price > 0 ? '\$$currency ${price.toStringAsFixed(0)}' : 'Free Consultation';

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    final infoMap = json['info'] is Map<String, dynamic> ? json['info'] as Map<String, dynamic> : null;

    final title = (json['serviceName'] ?? json['name'] ?? json['title'] ?? infoMap?['name'] ?? 'Consultancy Service') as String;
    
    final tagLine = (json['tagLine'] ?? infoMap?['tagLine'] ?? json['subtitle'])?.toString();
    final description = (json['description'] ?? infoMap?['description'] ?? '')?.toString() ?? '';
    final subtitle = (tagLine != null && tagLine.trim().isNotEmpty)
        ? tagLine.trim()
        : description.trim();

    String category = (json['categoryName'] ?? json['category'])?.toString() ?? '';
    if (category.isEmpty || category == 'Consultancy') {
      final text = '$title $subtitle'.toLowerCase();
      if (text.contains('ai') || text.contains('intelligent') || text.contains('quantix')) {
        category = 'AI Solutions';
      } else if (text.contains('enterprise') || text.contains('public') || text.contains('scada')) {
        category = 'Enterprise IT';
      } else if (text.contains('staffing') || text.contains('recruiting')) {
        category = 'IT Staffing';
      } else if (text.contains('marketing') || text.contains('bpo')) {
        category = 'Digital Marketing & BPO';
      } else if (text.contains('training') || text.contains('academia')) {
        category = 'IT Training';
      } else {
        category = 'ITES Solution';
      }
    }

    final rawImageUrl = json['imageUrl']?.toString() ??
        json['imageURL']?.toString() ??
        json['image']?.toString();
    final formattedImage = (rawImageUrl != null && rawImageUrl.trim().isNotEmpty)
        ? (rawImageUrl.startsWith('wix:image://') ? WixMediaHelper.extractMediaUrl(rawImageUrl, category: category, title: title) : rawImageUrl.trim())
        : WixMediaHelper.extractMediaUrl(json, category: category, title: title);

    double price = 0;
    String currency = 'USD';
    if (json['priceAmount'] is num) {
      price = (json['priceAmount'] as num).toDouble();
    } else if (json['price'] is num) {
      price = (json['price'] as num).toDouble();
    } else if (json['price'] is Map) {
      price = (json['price']['value'] as num?)?.toDouble() ??
              (json['price']['amount'] as num?)?.toDouble() ??
              0;
      currency = json['price']['currency']?.toString() ?? 'USD';
    }

    final rawModules = json['modules'] as List<dynamic>?;
    final rawFeatures = json['features'] as List<dynamic>?;

    final List<ServiceFeatureModule> modulesList = [];
    if (rawModules != null && rawModules.isNotEmpty) {
      for (final m in rawModules) {
        modulesList.add(ServiceFeatureModule.fromJson(m));
      }
    } else if (rawFeatures != null && rawFeatures.isNotEmpty) {
      for (final f in rawFeatures) {
        modulesList.add(ServiceFeatureModule.fromJson(f));
      }
    }

    final List<String> featuresList = rawFeatures != null
        ? rawFeatures.map((e) => e is Map ? (e['title']?.toString() ?? '') : e.toString()).toList()
        : modulesList.map((m) => m.title).toList();

    return ServiceModel(
      id: json['serviceId']?.toString() ??
          json['_id']?.toString() ??
          json['id']?.toString() ??
          '',
      title: title.isNotEmpty ? title : 'Professional Consultancy',
      subtitle: subtitle,
      category: category,
      iconName: json['iconName'] as String? ?? 'briefcase',
      badge: json['badge'] as String? ?? 'Consultancy',
      imageUrl: formattedImage,
      duration: json['duration'] as String? ?? '1 hour',
      price: price,
      currency: currency,
      location: json['location'] as String? ?? 'Online / Video Call',
      serviceType: json['serviceType'] as String? ?? 'APPOINTMENT',
      onlineBookingStatus: json['onlineBookingStatus'] as String? ?? 'available',
      features: featuresList,
      modules: modulesList,
      isAvailable: json['onlineBookingStatus'] != 'unavailable' &&
          (json['isAvailable'] as bool? ?? true),
      previewUrl: json['previewUrl']?.toString() ?? json['url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'serviceId': id,
      'title': title,
      'name': title,
      'subtitle': subtitle,
      'description': subtitle,
      'category': category,
      'iconName': iconName,
      'badge': badge,
      'image': imageUrl,
      'duration': duration,
      'price': price,
      'currency': currency,
      'location': location,
      'serviceType': serviceType,
      'onlineBookingStatus': onlineBookingStatus,
      'features': features,
      'modules': modules.map((m) => m.toJson()).toList(),
      'isAvailable': isAvailable,
      'previewUrl': previewUrl,
    };
  }

  @override
  List<Object?> get props => [
        id,
        title,
        category,
        badge,
        price,
        imageUrl,
        isAvailable,
        previewUrl,
        modules,
      ];
}
