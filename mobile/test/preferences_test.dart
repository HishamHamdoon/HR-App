import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/api/api_client.dart';
import 'package:hr_app/core/api/api_envelope.dart';
import 'package:hr_app/core/providers.dart';
import 'package:hr_app/features/auth/auth_providers.dart';
import 'package:hr_app/features/auth/auth_repository.dart';
import 'package:hr_app/features/settings/preferences.dart';
import 'package:hr_app/features/settings/preferences_providers.dart';
import 'package:hr_app/features/settings/settings_screen.dart';
import 'package:hr_app/l10n/app_localizations.dart';

import 'support/fakes.dart';

/// Records what was saved; optionally fails like the API would.
class _FakeAuthRepo extends AuthRepository {
  _FakeAuthRepo(super.api);

  final saved = <UiPreferences>[];
  bool fail = false;

  @override
  Future<UiPreferences> savePreferences(UiPreferences prefs) async {
    if (fail) throw const ApiException('Server said no.');
    saved.add(prefs);
    return prefs;
  }
}

void main() {
  group('UiPreferences', () {
    test('normalises like the API does', () {
      final p = UiPreferences.normalized(
        theme: 'DARK',
        calendar: 'hijri',
        language: 'AR',
      );
      expect(
        p,
        const UiPreferences(theme: 'dark', calendar: 'Hijri', language: 'ar'),
      );
      expect(p.themeMode, ThemeMode.dark);
      expect(p.locale, const Locale('ar'));
      expect(p.isHijri, isTrue);

      // Unknown values fall back to the defaults.
      expect(
        UiPreferences.normalized(theme: 'blue', calendar: null, language: 'fr'),
        const UiPreferences(),
      );
    });

    test('decodes the POST /api/Auth/preferences result', () {
      expect(
        UiPreferences.fromJson({
          'theme': 'dark',
          'calendar': 'Hijri',
          'language': 'ar',
        }),
        const UiPreferences(theme: 'dark', calendar: 'Hijri', language: 'ar'),
      );
    });

    test('serialises with the DTO field names', () {
      expect(const UiPreferences().toJson(), {
        'theme': 'light',
        'calendar': 'Gregorian',
        'language': 'en',
      });
    });
  });

  group('PreferencesController', () {
    late MemoryTokenStore store;
    late ProviderContainer container;
    late _FakeAuthRepo repo;

    setUp(() {
      store = MemoryTokenStore();
      container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWith(
            (ref) => repo = _FakeAuthRepo(ref.watch(apiClientProvider)),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    test('is null while signed out, then seeded from the token', () async {
      expect(container.read(preferencesProvider), isNull);
      await container
          .read(authControllerProvider)
          .onLoggedIn(fakeJwt(theme: 'dark', calendar: 'Hijri', lang: 'ar'));
      expect(
        container.read(preferencesProvider),
        const UiPreferences(theme: 'dark', calendar: 'Hijri', language: 'ar'),
      );
    });

    test('save applies the change and sends it to the server', () async {
      await container.read(authControllerProvider).onLoggedIn(fakeJwt());
      container.read(authRepositoryProvider); // build the fake

      await container
          .read(preferencesProvider.notifier)
          .save(const UiPreferences(theme: 'dark'));

      expect(repo.saved.single.theme, 'dark');
      expect(container.read(preferencesProvider)!.theme, 'dark');
    });

    test('a failed save restores the previous value and rethrows', () async {
      await container.read(authControllerProvider).onLoggedIn(fakeJwt());
      container.read(authRepositoryProvider); // build the fake
      repo.fail = true;

      await expectLater(
        container
            .read(preferencesProvider.notifier)
            .save(const UiPreferences(language: 'ar')),
        throwsA(isA<ApiException>()),
      );
      expect(container.read(preferencesProvider)!.language, 'en');
    });
  });

  testWidgets('settings screen saves a new theme', (tester) async {
    final store = MemoryTokenStore();
    late _FakeAuthRepo repo;
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWith(
          (ref) => repo = _FakeAuthRepo(ref.watch(apiClientProvider)),
        ),
        // Keep the test offline: the post-save session refresh is a no-op here.
        apiClientProvider.overrideWith(
          (ref) => _NoRefreshClient(
            tokenStore: ref.watch(tokenStoreProvider),
            auth: ref.watch(authControllerProvider),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authControllerProvider).onLoggedIn(fakeJwt());

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: [
            AppL10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppL10n.supportedLocales,
          home: SettingsScreen(),
        ),
      ),
    );

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(repo.saved.single, const UiPreferences(theme: 'dark'));
    expect(container.read(preferencesProvider)!.isDark, isTrue);
  });
}

class _NoRefreshClient extends ApiClient {
  _NoRefreshClient({required super.tokenStore, required super.auth});

  @override
  Future<bool> refreshSession() async => false;
}
