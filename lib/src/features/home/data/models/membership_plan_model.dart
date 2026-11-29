import 'package:equatable/equatable.dart';

/// Wix PaidPlans API-compatible Membership Plan Model.
/// Reflects the exact fields returned by Wix PaidPlans endpoint:
/// - name, price, tagline, currency, slug, benefits
class MembershipPlanModel extends Equatable {
  final String id;
  final String name;
  final String price; // e.g. "3000", "1000", "500"
  final String currency; // e.g. "USD"
  final String tagline; // e.g. "Paid in full", "Pay over 3 months", "Pay over 6 months"
  final String slug;
  final List<String> features;
  final bool isPopular;
  final String? badge;

  const MembershipPlanModel({
    required this.id,
    required this.name,
    required this.price,
    this.currency = 'USD',
    required this.tagline,
    this.slug = '',
    this.features = const [],
    this.isPopular = false,
    this.badge,
  });

  /// Factory to parse raw Wix PaidPlans items from `/_functions/plans` (exact backend response)
  factory MembershipPlanModel.fromJson(Map<String, dynamic> json) {
    final rawId = (json['_id'] ?? json['id'] ?? '').toString();
    final rawName = (json['name'] ?? '').toString();
    final rawPrice = (json['price'] ?? '').toString().replaceAll(RegExp(r'[^0-9.]'), '');
    final rawCurrency = (json['currency'] ?? 'USD').toString();
    final rawTagline = (json['tagline'] ?? '').toString();
    final rawSlug = (json['slug'] ?? '').toString();

    // Parse benefits only if present in exact backend response
    List<String> parsedFeatures = [];
    if (json['benefits'] is List) {
      parsedFeatures = (json['benefits'] as List)
          .map((b) => b is Map ? (b['name'] ?? b['title'] ?? '').toString() : b.toString())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    final isPop = rawName.toLowerCase().contains('unlimited') || json['primary'] == true;

    return MembershipPlanModel(
      id: rawId,
      name: rawName.isEmpty ? 'Academic Plan' : rawName,
      price: rawPrice.isEmpty ? '500' : rawPrice,
      currency: rawCurrency,
      tagline: rawTagline.isEmpty ? 'Full training access' : rawTagline,
      slug: rawSlug,
      features: parsedFeatures,
      isPopular: isPop,
      badge: (json['ribbon'] != null && json['ribbon'].toString().isNotEmpty)
          ? json['ribbon'].toString()
          : null,
    );
  }

  /// Period derived from tagline (e.g. " / 3 mo", " / 6 mo", " (one-time)")
  String get period {
    if (tagline.toLowerCase().contains('6 months')) return ' / 6 mo';
    if (tagline.toLowerCase().contains('3 months')) return ' / 3 mo';
    if (tagline.toLowerCase().contains('full')) return ' (one-time)';
    return '';
  }

  /// Formatted Price string with thousand commas (e.g. "$ 3,000")
  String get formattedPrice {
    final numVal = double.tryParse(price) ?? 0;
    if (numVal >= 1000) {
      final formatted = numVal.toStringAsFixed(0).replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          );
      return '\$ $formatted';
    }
    return '\$ $price';
  }

  /// Exact Live default plans matching Wix PaidPlans backend (exact fields)
  static const List<MembershipPlanModel> defaultPlans = [
    MembershipPlanModel(
      id: '99dbdf27-2086-4574-9f05-9e66a5831b1b',
      name: 'Academic Unlimited',
      price: '3000',
      currency: 'USD',
      tagline: 'Paid in full',
      slug: 'academic-unlimited',
      features: [],
      isPopular: true,
    ),
    MembershipPlanModel(
      id: '3e8161f6-1f03-4380-b8f1-cb8394542496',
      name: 'Crash Course',
      price: '1000',
      currency: 'USD',
      tagline: 'Pay over 3 months',
      slug: 'crash-course',
      features: [],
      isPopular: false,
    ),
    MembershipPlanModel(
      id: '504d743b-aec0-4c62-98dd-55b152288371',
      name: 'Academic Pro',
      price: '500',
      currency: 'USD',
      tagline: 'Pay over 6 months',
      slug: 'academic-pro-1',
      features: [],
      isPopular: false,
    ),
  ];

  @override
  List<Object?> get props => [
        id,
        name,
        price,
        currency,
        tagline,
        slug,
        features,
        isPopular,
        badge,
      ];
}
