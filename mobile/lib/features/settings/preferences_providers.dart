import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../auth/auth_providers.dart';
import 'preferences.dart';

/// The signed-in user's UI preferences, or null when nobody is signed in (the app then
/// follows the device's theme and language).
///
/// Seeded from the access token's claims. [PreferencesController.save] applies a change
/// at once, persists it server-side, then refreshes the session so the stored token
/// carries the new values too — otherwise the next cold start would read the old claims.
final preferencesProvider =
    NotifierProvider<PreferencesController, UiPreferences?>(
      PreferencesController.new,
    );

class PreferencesController extends Notifier<UiPreferences?> {
  @override
  UiPreferences? build() {
    return ref.watch(
      authClaimsProvider.select(
        (c) => c == null
            ? null
            : UiPreferences.normalized(
                theme: c.theme,
                calendar: c.calendar,
                language: c.language,
              ),
      ),
    );
  }

  /// Applies [next] optimistically and saves it. On failure the previous value is
  /// restored and the [ApiException] rethrown for the caller to show.
  Future<void> save(UiPreferences next) async {
    final previous = state;
    if (previous == null || next == previous) return;
    state = next;
    try {
      state = await ref.read(authRepositoryProvider).savePreferences(next);
    } catch (_) {
      state = previous;
      rethrow;
    }
    // Best-effort: a failed refresh leaves the saved value applied for this run; the next
    // sign-in picks it up from the server anyway.
    // Without a refresh token, refreshSession would sign the user out — not worth it
    // for a preference change.
    if (await ref.read(authControllerProvider).hasRefreshToken()) {
      await ref.read(apiClientProvider).refreshSession();
    }
  }
}
