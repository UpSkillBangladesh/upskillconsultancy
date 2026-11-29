import 'dart:async';
import 'package:upskill_consultancy/src/imports/imports.dart';
import 'package:upskill_consultancy/src/features/auth/domain/entities/user.dart';
import 'package:upskill_consultancy/src/features/auth/domain/repositories/auth_repository.dart';

/// Session events
abstract class SessionEvent extends Equatable {
  const SessionEvent();
  @override
  List<Object?> get props => [];
}

class SessionCheckRequested extends SessionEvent {
  const SessionCheckRequested();
}

class SessionUserChanged extends SessionEvent {
  final AppUser? user;
  const SessionUserChanged(this.user);
  @override
  List<Object?> get props => [user];
}

class SessionSubscribeRequested extends SessionEvent {
  final String planId;
  final String planName;
  const SessionSubscribeRequested(
      {required this.planId, required this.planName});
  @override
  List<Object?> get props => [planId, planName];
}

class SessionEnrollCourseRequested extends SessionEvent {
  final String courseId;
  const SessionEnrollCourseRequested(this.courseId);
  @override
  List<Object?> get props => [courseId];
}

class SessionLogoutRequested extends SessionEvent {
  const SessionLogoutRequested();
}

class SessionDeleteAccountRequested extends SessionEvent {
  const SessionDeleteAccountRequested();
}

/// Session states
enum SessionStatus { unknown, authenticated, unauthenticated }

enum AccountDeletionStatus { idle, inProgress, failure }

class SessionState extends Equatable {
  final SessionStatus status;
  final AppUser? user;
  final AccountDeletionStatus accountDeletionStatus;
  final String? accountDeletionError;

  const SessionState({
    this.status = SessionStatus.unknown,
    this.user,
    this.accountDeletionStatus = AccountDeletionStatus.idle,
    this.accountDeletionError,
  });

  const SessionState.unknown() : this();
  const SessionState.authenticated(AppUser user)
      : this(status: SessionStatus.authenticated, user: user);
  const SessionState.unauthenticated()
      : this(status: SessionStatus.unauthenticated);

  SessionState copyWith({
    SessionStatus? status,
    AppUser? user,
    AccountDeletionStatus? accountDeletionStatus,
    String? accountDeletionError,
    bool clearAccountDeletionError = false,
  }) {
    return SessionState(
      status: status ?? this.status,
      user: user ?? this.user,
      accountDeletionStatus:
          accountDeletionStatus ?? this.accountDeletionStatus,
      accountDeletionError: clearAccountDeletionError
          ? null
          : accountDeletionError ?? this.accountDeletionError,
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        accountDeletionStatus,
        accountDeletionError,
      ];
}

class SessionBloc extends Bloc<SessionEvent, SessionState> {
  final AuthRepository _repository;
  StreamSubscription<AppUser?>? _authSub;

  SessionBloc({required AuthRepository repository})
      : _repository = repository,
        super(const SessionState.unknown()) {
    on<SessionCheckRequested>(_onCheckRequested);
    on<SessionUserChanged>(_onUserChanged);
    on<SessionLogoutRequested>(_onLogoutRequested);
    on<SessionDeleteAccountRequested>(_onDeleteAccountRequested);
    on<SessionSubscribeRequested>(_onSubscribeRequested);
    on<SessionEnrollCourseRequested>(_onEnrollCourseRequested);

    // Start checking
    add(const SessionCheckRequested());
  }

  Future<void> _onCheckRequested(
    SessionCheckRequested event,
    Emitter<SessionState> emit,
  ) async {
    final result = await _repository.checkAuthState();
    result.fold(
      (_) => emit(const SessionState.unauthenticated()),
      (user) {
        if (user != null) {
          emit(SessionState.authenticated(user));
        } else {
          emit(const SessionState.unauthenticated());
        }
      },
    );

    // Listen for future changes
    await _authSub?.cancel();
    _authSub = _repository.onAuthStateChanged.listen((user) {
      add(SessionUserChanged(user));
    });
  }

  void _onUserChanged(
    SessionUserChanged event,
    Emitter<SessionState> emit,
  ) {
    if (event.user != null) {
      emit(SessionState.authenticated(event.user!));
    } else {
      emit(const SessionState.unauthenticated());
    }
  }

  Future<void> _onSubscribeRequested(
    SessionSubscribeRequested event,
    Emitter<SessionState> emit,
  ) async {
    final res = await _repository.subscribePlan(
      planId: event.planId,
      planName: event.planName,
    );
    res.fold((_) {}, (user) => emit(SessionState.authenticated(user)));
  }

  Future<void> _onEnrollCourseRequested(
    SessionEnrollCourseRequested event,
    Emitter<SessionState> emit,
  ) async {
    final res = await _repository.enrollCourse(courseId: event.courseId);
    res.fold((_) {}, (user) => emit(SessionState.authenticated(user)));
  }

  Future<void> _onLogoutRequested(
    SessionLogoutRequested event,
    Emitter<SessionState> emit,
  ) async {
    await _repository.logout();
    emit(const SessionState.unauthenticated());
  }

  Future<void> _onDeleteAccountRequested(
    SessionDeleteAccountRequested event,
    Emitter<SessionState> emit,
  ) async {
    if (state.accountDeletionStatus == AccountDeletionStatus.inProgress) {
      return;
    }

    emit(state.copyWith(
      accountDeletionStatus: AccountDeletionStatus.inProgress,
      clearAccountDeletionError: true,
    ));
    final result = await _repository.deleteAccount();
    result.fold(
      (failure) => emit(state.copyWith(
        accountDeletionStatus: AccountDeletionStatus.failure,
        accountDeletionError: failure.message,
      )),
      (_) => emit(const SessionState.unauthenticated()),
    );
  }

  @override
  Future<void> close() {
    _authSub?.cancel();
    return super.close();
  }
}
