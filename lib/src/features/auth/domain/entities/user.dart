import 'package:equatable/equatable.dart';

class AppUser extends Equatable {
  final String id;
  final String email;
  final String? name;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? photoUrl;
  final String? token;
  final bool hasActiveSubscription;
  final String? subscriptionPlan;
  final List<String> enrolledCourseIds;

  const AppUser({
    required this.id,
    required this.email,
    this.name,
    this.firstName,
    this.lastName,
    this.phone,
    this.photoUrl,
    this.token,
    this.hasActiveSubscription = false,
    this.subscriptionPlan,
    this.enrolledCourseIds = const [],
  });

  factory AppUser.empty() => const AppUser(id: '', email: '');

  bool get isEmpty => id.isEmpty;
  bool get isNotEmpty => id.isNotEmpty;

  bool isEnrolledIn(String courseId) {
    return enrolledCourseIds.contains(courseId);
  }

  String get displayName {
    if (name != null &&
        name!.trim().isNotEmpty &&
        name!.trim().toLowerCase() != 'member') {
      return name!.trim();
    }
    final full = '${firstName ?? ''} ${lastName ?? ''}'.trim();
    if (full.isNotEmpty && full.toLowerCase() != 'member') return full;
    if (email.contains('@')) {
      final handle = email.split('@').first;
      final parts = handle
          .split(RegExp(r'[._\-]'))
          .where((p) => p.isNotEmpty)
          .map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase())
          .join(' ');
      if (parts.isNotEmpty) return parts;
      return handle;
    }
    return 'Student';
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final rawEnrolled = json['enrolledCourseIds'];
    List<String> enrolled = [];
    if (rawEnrolled is List) {
      enrolled = rawEnrolled.map((e) => e.toString()).toList();
    }

    final plan = json['subscriptionPlan']?.toString() ?? json['planName']?.toString();
    final isSubscribed = (json['hasActiveSubscription'] == true || json['isSubscribed'] == true) &&
        (plan != null && plan.isNotEmpty && plan != 'Free Member' && plan != 'Registered Student');

    return AppUser(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      email: json['email']?.toString() ?? json['loginEmail']?.toString() ?? '',
      name: json['name']?.toString() ?? json['nickname']?.toString(),
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
      phone: json['phone']?.toString() ?? json['mainPhone']?.toString(),
      photoUrl: json['photoUrl']?.toString() ?? json['profilePhoto']?.toString() ?? json['picture']?.toString(),
      token: json['token']?.toString() ?? json['sessionToken']?.toString(),
      hasActiveSubscription: isSubscribed,
      subscriptionPlan: isSubscribed ? plan : null,
      enrolledCourseIds: enrolled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'photoUrl': photoUrl,
      'token': token,
      'hasActiveSubscription': hasActiveSubscription,
      'subscriptionPlan': subscriptionPlan,
      'enrolledCourseIds': enrolledCourseIds,
    };
  }

  AppUser copyWith({
    String? id,
    String? email,
    String? name,
    String? firstName,
    String? lastName,
    String? phone,
    String? photoUrl,
    String? token,
    bool? hasActiveSubscription,
    String? subscriptionPlan,
    List<String>? enrolledCourseIds,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      token: token ?? this.token,
      hasActiveSubscription: hasActiveSubscription ?? this.hasActiveSubscription,
      subscriptionPlan: subscriptionPlan ?? this.subscriptionPlan,
      enrolledCourseIds: enrolledCourseIds ?? this.enrolledCourseIds,
    );
  }

  @override
  List<Object?> get props => [
        id,
        email,
        name,
        firstName,
        lastName,
        phone,
        photoUrl,
        token,
        hasActiveSubscription,
        subscriptionPlan,
        enrolledCourseIds,
      ];
}


