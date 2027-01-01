import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/api/api_client.dart';
import 'package:hr_app/core/auth/jwt.dart';
import 'package:hr_app/core/providers.dart';
import 'package:hr_app/features/payslip/payslip_models.dart';
import 'package:hr_app/features/payslip/payslip_providers.dart';
import 'package:hr_app/features/payslip/payslip_repository.dart';

import 'support/fakes.dart';

/// Answers with the signed-in user's own figures, read from the stored token, and counts
/// calls — standing in for the API's token-scoped `/api/Salary/mine`.
class _PerUserRepo extends PayslipRepository {
  _PerUserRepo(this.store, ApiClient api) : super(api);

  final MemoryTokenStore store;
  int calls = 0;

  @override
  Future<SalaryInfo?> getMySalary() async {
    calls++;
    final id = JwtClaims.tryParse(store.access)?.employeeId ?? 0;
    return SalaryInfo.fromJson({'id': id, 'netSalary': id * 1000});
  }
}

void main() {
  late MemoryTokenStore store;
  late ProviderContainer container;
  late _PerUserRepo repo;

  setUp(() {
    store = MemoryTokenStore();
    container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        payslipRepositoryProvider.overrideWith((ref) {
          return repo = _PerUserRepo(store, ref.watch(apiClientProvider));
        }),
      ],
    );
    addTearDown(container.dispose);
  });

  test(
    'signing in as someone else never shows the previous user\'s data',
    () async {
      final auth = container.read(authControllerProvider);
      // Keep the provider alive between reads, as an open screen would.
      container.listen(mySalaryProvider, (_, _) {});

      await auth.onLoggedIn(fakeJwt(email: 'a@test.com', employeeId: 9));
      expect((await container.read(mySalaryProvider.future))!.netSalary, 9000);

      await auth.logout();
      await auth.onLoggedIn(fakeJwt(email: 'b@test.com', employeeId: 8));
      expect((await container.read(mySalaryProvider.future))!.netSalary, 8000);
    },
  );

  test('a silent token refresh for the same user does not refetch', () async {
    final auth = container.read(authControllerProvider);
    container.listen(mySalaryProvider, (_, _) {});

    await auth.onLoggedIn(fakeJwt(email: 'a@test.com', employeeId: 9));
    await container.read(mySalaryProvider.future);
    final before = repo.calls;

    // A refreshed token for the same user (different exp/prefs) keeps the cache.
    await auth.onTokenRefreshed(
      fakeJwt(email: 'a@test.com', employeeId: 9, theme: 'dark'),
    );
    await container.read(mySalaryProvider.future);
    expect(repo.calls, before);
  });

  test('sessionUserProvider follows sign-in and sign-out', () async {
    final auth = container.read(authControllerProvider);
    expect(container.read(sessionUserProvider), isNull);

    await auth.onLoggedIn(fakeJwt(email: 'a@test.com', employeeId: 9));
    expect(
      container.read(sessionUserProvider),
      const SessionUser('a@test.com', 9),
    );

    await auth.logout();
    expect(container.read(sessionUserProvider), isNull);
  });
}
