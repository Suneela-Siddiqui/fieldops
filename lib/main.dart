import 'package:flutter/material.dart';
import 'app/app_state.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/console/console_shell.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(FieldOpsApp(state: AppState()));
}

/// One codebase for web, Android and iOS. Every screen picks its layout
/// from the available width (see `Breakpoints`), not from the platform.
class FieldOpsApp extends StatelessWidget {
  final AppState state;

  const FieldOpsApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'FieldOps',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _Home(),
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    return AppScope.of(context).signedIn ? const ConsoleShell() : const AuthScreen();
  }
}
