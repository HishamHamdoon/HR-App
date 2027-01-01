import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_client.dart';
import 'auth/auth_controller.dart';
import 'auth/jwt.dart';
import 'auth/token_store.dart';

/// Wiring for the core singletons. Feature providers layer on top of these.

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());

/// AuthController is a ChangeNotifier (go_router listens to it directly). Riverpod 3
/// dropped ChangeNotifierProvider from the core API, so expose the instance through a
/// plain Provider and dispose it with the container.
final authControllerProvider = Provider<AuthController>((ref) {
  final controller = AuthController(ref.watch(tokenStoreProvider));
  ref.onDispose(controller.dispose);
  return controller;
});

/// The current session's claims, re-read whenever [AuthController] notifies.
///
/// [authControllerProvider] always returns the same instance, so watching it never
/// rebuilds anything: data providers that "depended" on it kept the previous user's
/// results after sign-out, and the next user to sign in on the device saw them.
/// Watch this (or [sessionUserProvider]) instead.
final authClaimsProvider = Provider<JwtClaims?>((ref) {
  final auth = ref.watch(authControllerProvider);
  void onChange() => ref.invalidateSelf();
  auth.addListener(onChange);
  ref.onDispose(() => auth.removeListener(onChange));
  return auth.claims;
});

/// Who is signed in (`sub`-equivalent identity), or null when signed out. Per-user data
/// providers watch this so they reset on sign-out / user switch, but NOT on a silent token
/// refresh, which replaces the claims object without changing the user.
final sessionUserProvider = Provider<SessionUser?>((ref) {
  return ref.watch(
    authClaimsProvider.select(
      (c) => c == null ? null : SessionUser(c.email, c.employeeId),
    ),
  );
});

/// Identity of the signed-in user; equality by value so `select` only fires on a change.
class SessionUser {
  const SessionUser(this.email, this.employeeId);

  final String email;
  final int? employeeId;

  @override
  bool operator ==(Object other) =>
      other is SessionUser &&
      other.email == email &&
      other.employeeId == employeeId;

  @override
  int get hashCode => Object.hash(email, employeeId);
}

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    tokenStore: ref.watch(tokenStoreProvider),
    auth: ref.watch(authControllerProvider),
  ),
);
