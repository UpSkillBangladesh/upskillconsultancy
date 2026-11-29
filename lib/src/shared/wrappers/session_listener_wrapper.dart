import 'package:upskill_consultancy/src/imports/core_imports.dart';
import 'package:upskill_consultancy/src/imports/packages_imports.dart';
import 'package:upskill_consultancy/src/features/auth/presentation/providers/session_bloc.dart';

class SessionListenerWrapper extends StatefulWidget {
  final Widget child;
  const SessionListenerWrapper({super.key, required this.child});

  @override
  State<SessionListenerWrapper> createState() => _SessionListenerWrapperState();
}

class _SessionListenerWrapperState extends State<SessionListenerWrapper> {
  @override
  void initState() {
    super.initState();
    // Guarantee splash screen is removed once the Flutter UI tree is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Also remove splash immediately if state is already known
    final status = context.select((SessionBloc bloc) => bloc.state.status);
    if (status != SessionStatus.unknown) {
      FlutterNativeSplash.remove();
    }

    return BlocListener<SessionBloc, SessionState>(
      listenWhen: (prev, next) => prev.status != next.status,
      listener: (context, state) {
        FlutterNativeSplash.remove();
      },
      child: widget.child,
    );
  }
}

