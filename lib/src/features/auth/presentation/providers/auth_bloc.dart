import 'package:upskill_consultancy/src/imports/core_imports.dart';
import 'package:upskill_consultancy/src/imports/packages_imports.dart';

import 'package:upskill_consultancy/src/features/auth/domain/repositories/auth_repository.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;

  AuthBloc({required AuthRepository repository}) : _repository = repository, super(const AuthState.initial()) {
    on<LoginRequested>(_onLoginRequested);
    on<SignUpRequested>(_onSignUpRequested);
    on<GoogleLoginRequested>(_onGoogleLoginRequested);
    on<UpdateProfileRequested>(_onUpdateProfileRequested);
    on<ForgotPasswordRequested>(_onForgotPasswordRequested);
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    
    final result = await _repository.login(email: event.email, password: event.password);
    
    result.fold(
      (failure) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: failure.message, status: 'error');
        }
      },
      (user) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: 'Welcome back, ${user.displayName}!', status: 'success');
          event.context.go(AppRoutes.dashboard);
        }
      },
    );
  }

  Future<void> _onSignUpRequested(
    SignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    
    final result = await _repository.signUp(
      name: event.name,
      email: event.email,
      password: event.password,
      phone: event.phone,
    );
    
    result.fold(
      (failure) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: failure.message, status: 'error');
        }
      },
      (user) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: 'Account created! Welcome, ${user.displayName}!', status: 'success');
          event.context.go(AppRoutes.dashboard);
        }
      },
    );
  }

  Future<void> _onGoogleLoginRequested(
    GoogleLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));

    final result = await _repository.googleLogin(
      email: event.email,
      name: event.name,
      photoUrl: event.photoUrl,
      googleId: event.googleId,
    );

    result.fold(
      (failure) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: failure.message, status: 'error');
        }
      },
      (user) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: 'Signed in with Google as ${user.displayName}', status: 'success');
          event.context.go(AppRoutes.dashboard);
        }
      },
    );
  }

  Future<void> _onUpdateProfileRequested(
    UpdateProfileRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));

    final result = await _repository.updateProfile(
      id: event.id,
      name: event.name,
      firstName: event.firstName,
      lastName: event.lastName,
      phone: event.phone,
      photoUrl: event.photoUrl,
    );

    result.fold(
      (failure) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: failure.message, status: 'error');
        }
      },
      (user) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: 'Profile updated successfully!', status: 'success');
        }
      },
    );
  }

  Future<void> _onForgotPasswordRequested(
    ForgotPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    
    final result = await _repository.forgotPassword(email: event.email);
    
    result.fold(
      (failure) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: failure.message, status: 'error');
        }
      },
      (success) {
        emit(state.copyWith(isLoading: false));
        if (event.context.mounted) {
          showToast(event.context, message: 'Password reset link sent successfully', status: 'success');
        }
        if (event.context.mounted) {
          event.context.go(AppRoutes.login);
        }
      },
    );
  }
}

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object> get props => [];
}

class LoginRequested extends AuthEvent {
  final BuildContext context;
  final String email;
  final String password;
  const LoginRequested({required this.context, required this.email, required this.password});
}

class SignUpRequested extends AuthEvent {
  final BuildContext context;
  final String name;
  final String email;
  final String password;
  final String? phone;
  const SignUpRequested({
    required this.context,
    required this.name,
    required this.email,
    required this.password,
    this.phone,
  });
}

class GoogleLoginRequested extends AuthEvent {
  final BuildContext context;
  final String email;
  final String name;
  final String? photoUrl;
  final String? googleId;
  const GoogleLoginRequested({
    required this.context,
    required this.email,
    required this.name,
    this.photoUrl,
    this.googleId,
  });
}

class UpdateProfileRequested extends AuthEvent {
  final BuildContext context;
  final String id;
  final String? name;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? photoUrl;
  const UpdateProfileRequested({
    required this.context,
    required this.id,
    this.name,
    this.firstName,
    this.lastName,
    this.phone,
    this.photoUrl,
  });
}

class ForgotPasswordRequested extends AuthEvent {
  final BuildContext context;
  final String email;
  const ForgotPasswordRequested({required this.context, required this.email});
}

class AuthState extends Equatable {
  final bool isLoading;
  const AuthState({required this.isLoading});
  const AuthState.initial() : isLoading = false;
  AuthState copyWith({bool? isLoading}) {
    return AuthState(isLoading: isLoading ?? this.isLoading);
  }
  @override
  List<Object?> get props => [isLoading];
}


