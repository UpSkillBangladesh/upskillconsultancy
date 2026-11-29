import 'package:upskill_consultancy/src/utils/utils.dart';
import 'package:upskill_consultancy/src/features/auth/domain/entities/user.dart';

abstract class AuthRepository {
  /// Stream of auth state changes. Emits AppUser when authenticated, null when not.
  Stream<AppUser?> get onAuthStateChanged;

  /// Sign in with email and password
  FutureEither<AppUser> login({
    required String email,
    required String password,
  });

  /// Sign up with email, password, and optional name & phone
  FutureEither<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  });

  /// Google Social Login
  FutureEither<AppUser> googleLogin({
    required String email,
    required String name,
    String? photoUrl,
    String? googleId,
  });

  /// Get current or specific member profile
  FutureEither<AppUser> getProfile({
    String? id,
    String? email,
  });

  /// Update member profile
  FutureEither<AppUser> updateProfile({
    required String id,
    String? name,
    String? firstName,
    String? lastName,
    String? phone,
    String? photoUrl,
  });

  /// Subscribe member to a membership plan
  FutureEither<AppUser> subscribePlan({
    required String planId,
    required String planName,
  });

  /// Enroll member directly into a training course
  FutureEither<AppUser> enrollCourse({
    required String courseId,
  });

  /// Send a password reset email
  FutureEither<void> forgotPassword({
    required String email,
  });

  /// Sign out the current user
  FutureEither<void> logout();

  /// Permanently delete the authenticated member account.
  FutureEither<void> deleteAccount();

  /// Check if the user is currently authenticated
  FutureEither<AppUser?> checkAuthState();
}
