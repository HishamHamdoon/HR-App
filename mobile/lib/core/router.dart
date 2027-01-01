import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth/auth_controller.dart';
import 'providers.dart';
import '../features/auth/change_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/home/home_screen.dart';
import '../features/leave/leave_screen.dart';
import '../features/manager/my_team_screen.dart';
import '../features/manager/team_leaves_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/leave/leave_details_screen.dart';
import '../features/payslip/payslip_details_screen.dart';
import '../features/payslip/payslip_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/splash/splash_screen.dart';

/// Route table plus the redirect that enforces session state.
///
/// The redirect mirrors the server's own gating: an unauthenticated user goes to login,
/// and a user whose token carries `MustChangePassword=true` is pinned to the change-
/// password screen (the API's LicenseEnforcementMiddleware does the same on the web).
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: auth,
    redirect: (context, state) => _redirect(auth, state),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: Routes.changePassword,
        builder: (_, _) => const ChangePasswordScreen(),
      ),
      GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
      GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen()),
      GoRoute(path: Routes.leave, builder: (_, _) => const LeaveScreen()),
      GoRoute(
        path: Routes.teamLeaves,
        builder: (_, _) => const TeamLeavesScreen(),
      ),
      GoRoute(path: Routes.myTeam, builder: (_, _) => const MyTeamScreen()),
      GoRoute(
        path: Routes.notifications,
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(path: Routes.payslip, builder: (_, _) => const PayslipScreen()),
      GoRoute(
        path: '${Routes.payslip}/:id',
        builder: (_, state) => PayslipDetailsScreen(
          payslipId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/leaves/:id',
        builder: (_, state) => LeaveDetailsScreen(
          leaveId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
    ],
  );
});

String? _redirect(AuthController auth, GoRouterState state) {
  final loc = state.matchedLocation;

  return routeRedirect(auth, loc, state.uri);
}

/// The redirect rule, separated from GoRouterState so it can be unit-tested.
///
/// A cold start at a deep link (a browser reload on `/payslip/2`, say) passes through the
/// splash and possibly login; the original location rides along as `?from=` so the user
/// ends up where they were going instead of on home. A sign-out during use does NOT carry
/// it: the next person to sign in on the device starts from home.
@visibleForTesting
String? routeRedirect(AuthController auth, String loc, Uri uri) {
  final from = _safeTarget(uri.queryParameters['from']);
  String withFrom(String path, String? target) => target == null
      ? path
      : Uri(path: path, queryParameters: {'from': target}).toString();

  // Hold on the splash until storage has been read, so we don't flash login.
  if (!auth.isBootstrapped) {
    return loc == Routes.splash
        ? null
        : withFrom(Routes.splash, _safeTarget(uri.toString()));
  }

  final loggedIn = auth.isLoggedIn;
  if (!loggedIn) {
    if (loc == Routes.login) return null;
    return withFrom(Routes.login, loc == Routes.splash ? from : null);
  }

  if (auth.mustChangePassword) {
    return loc == Routes.changePassword ? null : Routes.changePassword;
  }

  // Logged in and healthy: keep off the pre-auth screens. change-password is NOT bounced
  // here — a healthy user may open it voluntarily; the forced case is handled above.
  if (loc == Routes.login || loc == Routes.splash) {
    return from ?? Routes.home;
  }
  return null;
}

/// Only an in-app path (no scheme/host, no protocol-relative `//`), and never a
/// pre-auth screen, is a valid place to resume.
String? _safeTarget(String? target) {
  if (target == null || !target.startsWith('/') || target.startsWith('//')) {
    return null;
  }
  final path = Uri.tryParse(target)?.path;
  if (path == null || path == Routes.splash || path == Routes.login) {
    return null;
  }
  return target;
}

class Routes {
  const Routes._();
  static const splash = '/';
  static const login = '/login';
  static const changePassword = '/change-password';
  static const home = '/home';
  static const profile = '/profile';
  static const leave = '/leave';
  static const teamLeaves = '/team-leaves';
  static const myTeam = '/my-team';
  static const notifications = '/notifications';
  static const payslip = '/payslip';
  static const settings = '/settings';
  static String payslipDetails(int id) => '$payslip/$id';
  static String leaveDetails(int id) => '/leaves/$id';
}
