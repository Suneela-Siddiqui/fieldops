import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/user_role.dart';
import '../screens/auth/auth_screen.dart';
import '../screens/auth/new_password_screen.dart';
import '../screens/console/console_shell.dart';
import '../screens/loading_gate.dart';
import '../screens/mobile/mobile_auth_screen.dart';
import '../screens/mobile/mobile_shell.dart';
import 'app_state.dart';

/// URLs for every page (PRACFIELD-30), so the web app supports bookmarks,
/// shared links and the browser's back and forward buttons. The same routes
/// drive navigation on Android and iOS.
///
///   /sign-in, /register, /reset-password
///   /requests                 the role's request list
///   /requests/SR-4821         one request (stacked on the list, so Back returns to it)
///   /schedule, /technicians…  the other sidebar sections
class AppRoutes {
  AppRoutes._();

  static const signIn = '/sign-in';
  static const register = '/register';
  static const resetPassword = '/reset-password';
  static const engineerRegister = '$register?engineer=1';

  /// Technicians sign in with their engineer ID in the phone app.
  static const engineerSignIn = '/engineer-sign-in';

  /// Where a password reset link leads.
  static const newPassword = '/new-password';
  static const requests = '/requests';

  static String request(String id) => '$requests/$id';
  static String section(Section s) => s == Section.queue ? requests : '/${s.name}';

  static const _authPaths = {signIn, register, resetPassword, engineerSignIn};
}

/// With [mobile] (the Android and iOS app), customers and technicians get
/// the phone app ([MobileShell]); otherwise everyone gets the console.
GoRouter buildRouter(AppState state, {bool mobile = false}) {
  // Web swaps pages instantly like a website; phones keep the platform slide.
  Page<void> page(GoRouterState s, Widget child) =>
      kIsWeb ? NoTransitionPage(key: s.pageKey, child: child) : MaterialPage(key: s.pageKey, child: child);

  Widget auth(AuthMode mode) => mobile ? MobileAuthScreen(mode: mode) : AuthScreen(mode: mode);

  Widget shell(Section section, [String? requestId]) => LoadingGate(
        child: mobile
            ? MobileShell(section: section, requestId: requestId)
            : ConsoleShell(section: section, requestId: requestId),
      );

  return GoRouter(
    initialLocation: AppRoutes.requests,
    refreshListenable: state,
    redirect: (context, s) {
      final path = s.uri.path;
      final onAuthPage = AppRoutes._authPaths.contains(path);
      if (state.signedIn && state.recoveringPassword) {
        return path == AppRoutes.newPassword ? null : AppRoutes.newPassword;
      }
      if (state.signedIn && path == AppRoutes.newPassword) return AppRoutes.requests;
      if (!state.signedIn) {
        if (onAuthPage) return null;
        // Remember where the user was going and send them there after sign in.
        return Uri(path: AppRoutes.signIn, queryParameters: {'from': s.uri.toString()}).toString();
      }
      if (onAuthPage) return s.uri.queryParameters['from'] ?? AppRoutes.requests;
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, __) => AppRoutes.requests),
      GoRoute(
        path: AppRoutes.signIn,
        pageBuilder: (_, s) => page(s, auth(AuthMode.login)),
      ),
      GoRoute(
        path: AppRoutes.engineerSignIn,
        // The console's sign in already has a role picker.
        redirect: (_, __) => mobile ? null : AppRoutes.signIn,
        pageBuilder: (_, s) => page(s, const EngineerSignInScreen()),
      ),
      GoRoute(
        path: AppRoutes.register,
        pageBuilder: (_, s) => page(s, auth(AuthMode.register)),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        pageBuilder: (_, s) => page(s, auth(AuthMode.reset)),
      ),
      GoRoute(
        path: AppRoutes.newPassword,
        pageBuilder: (_, s) => page(s, const NewPasswordScreen()),
      ),
      GoRoute(
        path: AppRoutes.requests,
        pageBuilder: (_, s) => page(s, shell(Section.queue)),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (_, s) => page(s, shell(Section.queue, s.pathParameters['id'])),
          ),
        ],
      ),
      GoRoute(
        path: '/:section',
        redirect: (_, s) {
          final name = s.pathParameters['section'];
          final known = Section.values.any((x) => x.name == name && x != Section.queue);
          return known ? null : AppRoutes.requests;
        },
        pageBuilder: (_, s) => page(s, shell(Section.values.byName(s.pathParameters['section']!))),
      ),
    ],
  );
}
