import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:upskill_consultancy/src/config/app_config.dart';
import 'package:upskill_consultancy/src/features/auth/domain/entities/user.dart';
import 'package:upskill_consultancy/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:upskill_consultancy/src/services/storage_service.dart';
import 'package:upskill_consultancy/src/utils/utils.dart';

class AuthRepositoryImpl implements AuthRepository {
  static const String _userStorageKey = 'uc_auth_user_data';
  static const String _tokenStorageKey = 'uc_auth_token';

  final StreamController<AppUser?> _authStateController =
      StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;

  AuthRepositoryImpl() {
    _initFromStorage();
  }

  void _initFromStorage() {
    try {
      final raw = StorageService.instance.getString(_userStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _currentUser = AppUser.fromJson(data);
        _authStateController.add(_currentUser);
      } else {
        _currentUser = null;
        _authStateController.add(null);
      }
    } catch (e) {
      AppLogger.error('Error loading stored auth session: $e');
      _currentUser = null;
      _authStateController.add(null);
    }
  }

  @override
  Stream<AppUser?> get onAuthStateChanged => _authStateController.stream;

  @override
  FutureEither<AppUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await AppConfig.dio.post<dynamic>(
        '/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );

      final body = response.data;
      if (body is Map<String, dynamic> &&
          (body['success'] == true || response.statusCode == 200)) {
        final userData = (body['data'] is Map<String, dynamic>)
            ? body['data'] as Map<String, dynamic>
            : body;
        final user = AppUser.fromJson(userData);
        await _saveUserSession(user);
        return right(user);
      } else {
        final msg =
            body is Map ? body['message'] ?? 'Login failed' : 'Login failed';
        return left(ServerFailure(msg.toString()));
      }
    } on DioException catch (e) {
      AppLogger.error('Dio Login Error: ${e.response?.data ?? e.message}');
      final msg =
          (e.response?.data is Map && e.response?.data['message'] != null)
              ? e.response?.data['message'].toString()
              : 'Invalid email or password. Please try again.';
      return left(ServerFailure(msg ?? 'Login failed'));
    } catch (e) {
      AppLogger.error('Unexpected Login Error: $e');
      return left(
          const ServerFailure('An unexpected error occurred during login.'));
    }
  }

  @override
  FutureEither<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      final response = await AppConfig.dio.post<dynamic>(
        '/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          if (phone != null && phone.isNotEmpty) 'phone': phone.trim(),
        },
      );

      final body = response.data;
      if (body is Map<String, dynamic> &&
          (body['success'] == true || response.statusCode == 200)) {
        final userData = (body['data'] is Map<String, dynamic>)
            ? body['data'] as Map<String, dynamic>
            : body;
        final user = AppUser.fromJson(userData);
        await _saveUserSession(user);
        return right(user);
      } else {
        final msg = body is Map
            ? body['message'] ?? 'Registration failed'
            : 'Registration failed';
        return left(ServerFailure(msg.toString()));
      }
    } on DioException catch (e) {
      AppLogger.error('Dio Register Error: ${e.response?.data ?? e.message}');
      final msg =
          (e.response?.data is Map && e.response?.data['message'] != null)
              ? e.response?.data['message'].toString()
              : 'Registration failed. Email may already be in use.';
      return left(ServerFailure(msg ?? 'Registration failed'));
    } catch (e) {
      AppLogger.error('Unexpected Sign-up Error: $e');
      return left(const ServerFailure(
          'An unexpected error occurred during registration.'));
    }
  }

  @override
  FutureEither<AppUser> googleLogin({
    required String email,
    required String name,
    String? photoUrl,
    String? googleId,
  }) async {
    try {
      final response = await AppConfig.dio.post<dynamic>(
        '/googleLogin',
        data: {
          'email': email.trim(),
          'name': name.trim(),
          'photoUrl': photoUrl,
          'googleId': googleId,
        },
      );

      final body = response.data;
      if (body is Map<String, dynamic> &&
          (body['success'] == true || response.statusCode == 200)) {
        final userData = (body['data'] is Map<String, dynamic>)
            ? body['data'] as Map<String, dynamic>
            : body;
        final user = AppUser.fromJson(userData);
        await _saveUserSession(user);
        return right(user);
      } else {
        // Fallback local google user
        final fallbackUser = AppUser(
          id: googleId ?? 'g_${DateTime.now().millisecondsSinceEpoch}',
          email: email,
          name: name,
          photoUrl: photoUrl,
        );
        await _saveUserSession(fallbackUser);
        return right(fallbackUser);
      }
    } catch (e) {
      AppLogger.error('Google Sign-in API call: $e');
      // Graceful fallback for demo/offline
      final fallbackUser = AppUser(
        id: googleId ?? 'g_${DateTime.now().millisecondsSinceEpoch}',
        email: email,
        name: name,
        photoUrl: photoUrl,
      );
      await _saveUserSession(fallbackUser);
      return right(fallbackUser);
    }
  }

  @override
  FutureEither<AppUser> getProfile({
    String? id,
    String? email,
  }) async {
    try {
      final targetEmail = email ?? _currentUser?.email;
      final targetId = id ?? _currentUser?.id;

      final queryParams = <String, dynamic>{};
      if (targetEmail != null && targetEmail.isNotEmpty) {
        queryParams['email'] = targetEmail;
      }
      if (targetId != null && targetId.isNotEmpty) queryParams['id'] = targetId;

      final response = await AppConfig.dio.get<dynamic>(
        '/profile',
        queryParameters: queryParams,
      );

      final body = response.data;
      if (body is Map<String, dynamic> &&
          body['success'] == true &&
          body['data'] is Map<String, dynamic>) {
        var user = AppUser.fromJson(body['data'] as Map<String, dynamic>);

        // Check remote subscriptions from Wix
        try {
          final subQueryParams = <String, dynamic>{};
          if (user.id.isNotEmpty) subQueryParams['memberId'] = user.id;
          if (user.email.isNotEmpty) subQueryParams['email'] = user.email;

          final subRes = await AppConfig.dio.get<dynamic>(
            '/mySubscriptions',
            queryParameters: subQueryParams,
          );
          if (subRes.data is Map<String, dynamic> &&
              subRes.data['success'] == true) {
            final dynamic payload = subRes.data['data'];
            final List<dynamic> items =
                (payload is Map<String, dynamic> && payload['items'] is List)
                    ? payload['items'] as List<dynamic>
                    : (payload is List ? payload : []);
            final activeOrder = items.firstWhere(
              (o) =>
                  o is Map<String, dynamic> &&
                  (o['status'] == 'ACTIVE' || o['validUntilCanceled'] == true),
              orElse: () => null,
            );
            if (activeOrder != null) {
              user = user.copyWith(
                hasActiveSubscription: true,
                subscriptionPlan: activeOrder['planName']?.toString() ??
                    activeOrder['name']?.toString() ??
                    'Academic Pro',
              );
            } else {
              user = user.copyWith(
                hasActiveSubscription: false,
                subscriptionPlan: null,
              );
            }
          }
        } catch (_) {}

        await _saveUserSession(user);
        return right(user);
      } else if (_currentUser != null) {
        return right(_currentUser!);
      } else {
        return left(const ServerFailure('Profile not found'));
      }
    } catch (e) {
      AppLogger.error('Get Profile Error: $e');
      if (_currentUser != null) {
        return right(_currentUser!);
      }
      return left(const ServerFailure('Could not retrieve profile'));
    }
  }

  @override
  FutureEither<AppUser> updateProfile({
    required String id,
    String? name,
    String? firstName,
    String? lastName,
    String? phone,
    String? photoUrl,
  }) async {
    try {
      final response = await AppConfig.dio.post<dynamic>(
        '/updateProfile',
        data: {
          'id': id,
          'email': _currentUser?.email,
          if (name != null) 'name': name,
          if (firstName != null) 'firstName': firstName,
          if (lastName != null) 'lastName': lastName,
          if (phone != null) 'phone': phone,
          if (photoUrl != null) 'photoUrl': photoUrl,
        },
      );

      final body = response.data;
      if (body is Map<String, dynamic> &&
          (body['success'] == true || response.statusCode == 200)) {
        final userData = (body['data'] is Map<String, dynamic>)
            ? body['data'] as Map<String, dynamic>
            : body;
        final updated = AppUser.fromJson(userData);
        await _saveUserSession(updated);
        return right(updated);
      } else {
        // Fallback local update
        final updated = (_currentUser ?? AppUser(id: id, email: '')).copyWith(
          name: name,
          firstName: firstName,
          lastName: lastName,
          phone: phone,
          photoUrl: photoUrl,
        );
        await _saveUserSession(updated);
        return right(updated);
      }
    } catch (e) {
      AppLogger.error('Update Profile Error: $e');
      final updated = (_currentUser ?? AppUser(id: id, email: '')).copyWith(
        name: name,
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        photoUrl: photoUrl,
      );
      await _saveUserSession(updated);
      return right(updated);
    }
  }

  @override
  FutureEither<AppUser> subscribePlan({
    required String planId,
    required String planName,
  }) async {
    try {
      final user = _currentUser;
      if (user == null || user.id.isEmpty) {
        return left(const ServerFailure('User not logged in'));
      }

      final response = await AppConfig.dio.post<dynamic>(
        '/subscribePlan',
        data: {
          'planId': planId,
          'planName': planName,
          'memberId': user.id,
          'email': user.email,
        },
      );

      final body = response.data;
      if (body is Map<String, dynamic> &&
          (body['success'] == true || response.statusCode == 200)) {
        final updated = user.copyWith(
          hasActiveSubscription: true,
          subscriptionPlan: planName,
        );
        await _saveUserSession(updated);
        return right(updated);
      } else {
        final msg = body is Map
            ? body['message'] ?? 'Failed to subscribe plan on server'
            : 'Subscription failed';
        return left(ServerFailure(msg.toString()));
      }
    } catch (e) {
      AppLogger.error('Subscribe Plan Error: $e');
      return left(ServerFailure('Failed to activate subscription: $e'));
    }
  }

  @override
  FutureEither<AppUser> enrollCourse({
    required String courseId,
  }) async {
    try {
      final currentList =
          List<String>.from(_currentUser?.enrolledCourseIds ?? []);
      if (!currentList.contains(courseId)) {
        currentList.add(courseId);
      }
      final updated =
          (_currentUser ?? const AppUser(id: 'temp_id', email: '')).copyWith(
        enrolledCourseIds: currentList,
      );
      await _saveUserSession(updated);
      return right(updated);
    } catch (e) {
      AppLogger.error('Enroll Course Error: $e');
      return left(const ServerFailure('Failed to enroll in course'));
    }
  }

  @override
  FutureEither<void> forgotPassword({
    required String email,
  }) async {
    return right(null);
  }

  @override
  FutureEither<AppUser?> checkAuthState() async {
    final raw = StorageService.instance.getString(_userStorageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _currentUser = AppUser.fromJson(data);
        return right(_currentUser);
      } catch (e) {
        return right(null);
      }
    }
    return right(null);
  }

  @override
  FutureEither<void> logout() async {
    try {
      await StorageService.instance.remove(_userStorageKey);
      await StorageService.instance.remove(_tokenStorageKey);
      await GoogleSignIn().signOut().catchError((_) => null);
    } catch (_) {}
    _currentUser = null;
    _authStateController.add(null);
    return right(null);
  }

  @override
  FutureEither<void> deleteAccount() async {
    final user = _currentUser;
    if (user == null || user.id.isEmpty) {
      return left(
          const ServerFailure('You must be signed in to delete your account.'));
    }

    try {
      final response = await AppConfig.dio.delete<dynamic>(
        '/deleteAccount',
        data: {
          'memberId': user.id,
          'email': user.email,
        },
      );
      final body = response.data;
      if (response.statusCode != 200 ||
          body is! Map<String, dynamic> ||
          body['success'] != true) {
        final message =
            body is Map<String, dynamic> ? body['message']?.toString() : null;
        return left(ServerFailure(message ?? 'Account deletion failed.'));
      }

      await StorageService.instance.remove(_userStorageKey);
      await StorageService.instance.remove(_tokenStorageKey);
      try {
        await GoogleSignIn().disconnect();
      } catch (error) {
        AppLogger.warning(
            'Google disconnect after account deletion failed: $error');
      }
      _currentUser = null;
      _authStateController.add(null);
      return right(null);
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map<String, dynamic>
          ? data['message']?.toString() ?? data['error']?.toString()
          : null;
      AppLogger.error('Delete Account Error: $error');
      return left(ServerFailure(
        message ?? 'Could not delete your account. Please try again.',
      ));
    } catch (error) {
      AppLogger.error('Delete Account Error: $error');
      return left(const ServerFailure(
        'Could not delete your account. Please try again.',
      ));
    }
  }

  Future<void> _saveUserSession(AppUser user) async {
    _currentUser = user;
    try {
      final jsonStr = jsonEncode(user.toJson());
      await StorageService.instance.setString(_userStorageKey, jsonStr);
      if (user.token != null && user.token!.isNotEmpty) {
        await StorageService.instance.setString(_tokenStorageKey, user.token!);
      }
    } catch (e) {
      AppLogger.error('Failed to persist user session: $e');
    }
    _authStateController.add(_currentUser);
  }
}
