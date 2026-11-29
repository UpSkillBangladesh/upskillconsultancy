import '../../imports/imports.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/presentation/providers/session_bloc.dart';
import '../../features/auth/presentation/providers/auth_bloc.dart';

/// A wrapper to initialize Bloc providers globally with auth repository.
class StateWrapper extends StatefulWidget {
  final Widget child;

  const StateWrapper({
    super.key,
    required this.child,
  });

  @override
  State<StateWrapper> createState() => _StateWrapperState();
}

class _StateWrapperState extends State<StateWrapper> {
  late final AuthRepositoryImpl _authRepository;
  late final SessionBloc _sessionBloc;
  late final AuthBloc _authBloc;

  @override
  void initState() {
    super.initState();
    _authRepository = AuthRepositoryImpl();
    _sessionBloc = SessionBloc(repository: _authRepository);
    _authBloc = AuthBloc(repository: _authRepository);
  }

  @override
  void dispose() {
    _sessionBloc.close();
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SessionBloc>.value(
          value: _sessionBloc,
        ),
        BlocProvider<AuthBloc>.value(
          value: _authBloc,
        ),
      ],
      child: widget.child,
    );
  }
}

