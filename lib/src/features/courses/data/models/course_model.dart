import 'package:equatable/equatable.dart';
import 'package:upskill_consultancy/src/shared/helpers/wix_media_helper.dart';

/// Wix API-compatible Course Model.
/// Parses raw Wix JSON (from OnlinePrograms or Bookings) cleanly on the client side.
class CourseModel extends Equatable {
  final String id;
  final String title;
  final String category;
  final String description;
  final String? instructor;
  final double? rating;
  final int? reviewsCount;
  final String? duration;
  final String? level;
  final double price;
  final double? originalPrice;
  final bool isFeatured;
  final bool isTopCourse;
  final int modulesCount;
  final String? thumbnailUrl;
  final List<String> tags;
  final List<String> modules;

  const CourseModel({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    this.instructor,
    this.rating,
    this.reviewsCount,
    this.duration,
    this.level,
    required this.price,
    this.originalPrice,
    this.isFeatured = false,
    this.isTopCourse = false,
    this.modulesCount = 0,
    this.thumbnailUrl,
    this.tags = const [],
    this.modules = const [],
  });

  double get fullTuitionPrice => price > 0 ? price : 3000.0;
  double get threeMonthInstallment => (fullTuitionPrice / 3).roundToDouble();
  double get sixMonthInstallment => (fullTuitionPrice / 6).roundToDouble();

  String get formattedPrice => '\$${fullTuitionPrice.toStringAsFixed(0)}';
  String get formatted3MonthPrice => '\$${threeMonthInstallment.toStringAsFixed(0)}/mo';
  String get formatted6MonthPrice => '\$${sixMonthInstallment.toStringAsFixed(0)}/mo';

  String? get formattedOriginalPrice =>
      originalPrice != null ? '\$${originalPrice!.toStringAsFixed(0)}' : null;

  String get displayDuration => (duration != null && duration!.trim().isNotEmpty) ? duration!.trim() : 'Self-Paced';
  String get displayLevel => (level != null && level!.trim().isNotEmpty) ? level!.trim() : 'All Levels';
  String get displayInstructor => (instructor != null && instructor!.trim().isNotEmpty) ? instructor!.trim() : 'UpSkill Faculty';
  double get displayRating => rating ?? 0.0;
  int get displayReviewsCount => reviewsCount ?? 0;
  String get ratingText => (rating != null && rating! > 0) ? rating!.toStringAsFixed(1) : '0.0';

  /// Primary Wix Paid Plan that covers this course
  String get requiredPlanName {
    final t = title.toLowerCase();
    // Fast-track & Class Recordings -> Crash Course ($1,000/mo)
    if (t.contains('class recording') ||
        t.contains('crash') ||
        t.contains('computer setup') ||
        t.contains('git & github')) {
      return 'Crash Course';
    }
    // Flagship Master Bootcamps & End-to-End Projects -> Academic Unlimited ($3,000)
    if (t.contains('master') ||
        t.contains('full stack') ||
        t.contains('selenium cucumber') ||
        t.contains('security lab')) {
      return 'Academic Unlimited';
    }
    // Live Regular Degrees & Diplomas -> Academic Pro ($500/mo)
    return 'Academic Pro';
  }

  /// Price display string for the required plan
  String get requiredPlanPrice {
    switch (requiredPlanName) {
      case 'Crash Course':
        return r'$1,000 / mo';
      case 'Academic Unlimited':
        return r'$3,000';
      case 'Academic Pro':
      default:
        return r'$500 / mo';
    }
  }

  /// Plan duration / installment description
  String get requiredPlanPeriod {
    switch (requiredPlanName) {
      case 'Crash Course':
        return r'Pay over 3 months • $1,000 / month';
      case 'Academic Unlimited':
        return 'Paid in full • Lifetime All-Access';
      case 'Academic Pro':
      default:
        return r'Pay over 6 months • $500 / month';
    }
  }

  /// Resolves the specific IT/Engineering track for this course
  String get trackName {
    final text = '$title $category $description ${tags.join(' ')}'.toLowerCase();
    if (text.contains('qa') ||
        text.contains('test') ||
        text.contains('selenium') ||
        text.contains('cypress') ||
        text.contains('automation') ||
        text.contains('manual testing')) {
      return 'Software QA & Automation';
    }
    if (text.contains('cyber') ||
        text.contains('security') ||
        text.contains('soc') ||
        text.contains('hacker') ||
        text.contains('grc') ||
        text.contains('infosec')) {
      return 'Cyber Security & GRC';
    }
    if (text.contains('ai') ||
        text.contains('artificial') ||
        text.contains('machine learning') ||
        text.contains('deep learning') ||
        text.contains('prompt') ||
        text.contains('nlp') ||
        text.contains('chatgpt') ||
        text.contains('data') ||
        text.contains('analytic') ||
        text.contains('power bi') ||
        text.contains('sql')) {
      return 'AI & Data Engineering';
    }
    if (text.contains('java') ||
        text.contains('spring') ||
        text.contains('devops') ||
        text.contains('docker') ||
        text.contains('kubernetes') ||
        text.contains('aws') ||
        text.contains('cloud') ||
        text.contains('full stack') ||
        text.contains('backend')) {
      return 'Java Full Stack & DevOps';
    }
    if (text.contains('flutter') ||
        text.contains('mobile') ||
        text.contains('android') ||
        text.contains('ios') ||
        text.contains('react') ||
        text.contains('ui') ||
        text.contains('ux') ||
        text.contains('figma')) {
      return 'Mobile & Frontend UI/UX';
    }
    if (text.contains('market') ||
        text.contains('seo') ||
        text.contains('social media') ||
        text.contains('freelanc') ||
        text.contains('upwork') ||
        text.contains('fiverr') ||
        text.contains('career') ||
        text.contains('english')) {
      return 'Digital Marketing & Career';
    }
    return (category.isNotEmpty && category != 'Training Course' && category != 'General')
        ? category
        : 'Professional IT Track';
  }

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    final infoMap = json['info'] is Map<String, dynamic> ? json['info'] as Map<String, dynamic> : null;

    final rawDesc = (json['description'] ?? infoMap?['description'] ?? json['tagLine'] ?? infoMap?['tagLine'] ?? '') as String;
    final rawTitle = (json['serviceName'] ?? json['name'] ?? json['title'] ?? infoMap?['name'] ?? json['programName'] ?? '') as String;
    final resolvedTitle = rawTitle.trim().isNotEmpty ? rawTitle.trim() : WixMediaHelper.resolveTitle(rawTitle, rawDesc);

    final rawCategory = (json['categoryName'] ?? json['category'] ?? json['type'] ?? 'Training Course') as String;
    final category = (rawCategory == 'General' || rawCategory == 'Training' || rawCategory.isEmpty)
        ? 'Training Course'
        : rawCategory;

    // Deep find animated GIF or cover image
    final formattedImageUrl = WixMediaHelper.extractMediaUrl(
      json,
      category: category,
      title: resolvedTitle,
    );

    // Duration dynamically from API
    String? duration;
    if (json['duration'] != null && json['duration'].toString().trim().isNotEmpty) {
      duration = json['duration'].toString().trim();
    } else {
      final rawTagLine = (json['tagLine'] ?? infoMap?['tagLine'] ?? '') as String;
      if (rawTagLine.toLowerCase().contains('week') ||
          rawTagLine.toLowerCase().contains('month') ||
          rawTagLine.toLowerCase().contains('hour') ||
          rawTagLine.toLowerCase().contains('day')) {
        duration = rawTagLine.trim();
      }
    }

    double price = 0;
    if (json['price'] is num) {
      price = (json['price'] as num).toDouble();
    } else if (json['price'] is Map) {
      price = (json['price']['value'] as num?)?.toDouble() ??
              (json['price']['amount'] as num?)?.toDouble() ??
              0;
    }

    final rawRating = (json['rating'] as num?)?.toDouble();
    final rawReviews = (json['reviewsCount'] as num?)?.toInt() ?? (json['reviews'] as num?)?.toInt();

    // Deep inspect instructor / staff name from all possible Wix fields
    String? rawInstructor = json['instructor']?.toString() ??
        json['instructorName']?.toString() ??
        json['staffName']?.toString() ??
        json['staffMemberName']?.toString() ??
        json['author']?.toString() ??
        json['trainer']?.toString() ??
        json['mentor']?.toString() ??
        infoMap?['instructor']?.toString() ??
        infoMap?['staffName']?.toString();

    if (rawInstructor == null && json['staff'] is Map) {
      rawInstructor = json['staff']['name']?.toString();
    } else if (rawInstructor == null && json['staff'] is String && json['staff'].toString().trim().isNotEmpty) {
      rawInstructor = json['staff'].toString();
    }

    if (rawInstructor == null || rawInstructor.trim().isEmpty) {
      rawInstructor = 'UpSkill Faculty';
    }

    final rawLevel = json['level']?.toString() ?? json['difficulty']?.toString();

    // Parse dynamic modules / curriculum from API if present
    final rawModules = json['modules'] ?? json['steps'] ?? json['sections'] ?? json['curriculum'];
    final List<String> modulesList = [];
    if (rawModules is List) {
      for (final m in rawModules) {
        if (m is Map) {
          final mTitle = m['title']?.toString() ?? m['name']?.toString() ?? '';
          if (mTitle.isNotEmpty) modulesList.add(mTitle);
        } else if (m != null && m.toString().trim().isNotEmpty) {
          modulesList.add(m.toString().trim());
        }
      }
    }

    // Parse tags / skills from API
    final rawTags = json['tags'] ?? json['skills'] ?? json['keywords'];
    final List<String> tagsList = [];
    if (rawTags is List) {
      for (final t in rawTags) {
        if (t != null && t.toString().trim().isNotEmpty) {
          tagsList.add(t.toString().trim());
        }
      }
    }

    return CourseModel(
      id: json['programId']?.toString() ??
          json['_id']?.toString() ??
          json['id']?.toString() ??
          '',
      title: resolvedTitle.isNotEmpty ? resolvedTitle : 'Professional Training Course',
      category: category,
      description: rawDesc,
      instructor: rawInstructor,
      rating: rawRating,
      reviewsCount: rawReviews,
      duration: duration,
      level: rawLevel,
      price: price,
      originalPrice: (json['originalPrice'] as num?)?.toDouble(),
      isFeatured: json['featured'] == true || json['isFeatured'] == true,
      isTopCourse: json['isTopCourse'] as bool? ?? false,
      modulesCount: (json['modulesCount'] as num?)?.toInt() ?? modulesList.length,
      thumbnailUrl: formattedImageUrl,
      tags: tagsList,
      modules: modulesList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'title': title,
      'category': category,
      'description': description,
      'instructor': instructor,
      'rating': rating,
      'reviewsCount': reviewsCount,
      'duration': duration,
      'level': level,
      'price': price,
      'originalPrice': originalPrice,
      'isFeatured': isFeatured,
      'isTopCourse': isTopCourse,
      'modulesCount': modulesCount,
      'thumbnailUrl': thumbnailUrl,
      'tags': tags,
      'modules': modules,
    };
  }

  CourseModel copyWith({
    String? id,
    String? title,
    String? category,
    String? description,
    String? instructor,
    double? rating,
    int? reviewsCount,
    String? duration,
    String? level,
    double? price,
    double? originalPrice,
    bool? isFeatured,
    bool? isTopCourse,
    int? modulesCount,
    String? thumbnailUrl,
    List<String>? tags,
    List<String>? modules,
  }) {
    return CourseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      instructor: instructor ?? this.instructor,
      rating: rating ?? this.rating,
      reviewsCount: reviewsCount ?? this.reviewsCount,
      duration: duration ?? this.duration,
      level: level ?? this.level,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      isFeatured: isFeatured ?? this.isFeatured,
      isTopCourse: isTopCourse ?? this.isTopCourse,
      modulesCount: modulesCount ?? this.modulesCount,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      tags: tags ?? this.tags,
      modules: modules ?? this.modules,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        category,
        price,
        rating,
        isFeatured,
        isTopCourse,
      ];
}
