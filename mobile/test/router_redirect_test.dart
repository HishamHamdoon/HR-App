import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/auth/auth_controller.dart';
import 'package:hr_app/core/router.dart';

import 'support/fakes.dart';

String? _go(AuthController auth, String location) {
  final uri = Uri.parse(location);
  return routeRedirect(auth, uri.path, uri);
}

void main() {
  late AuthController auth;

  setUp(() => auth = AuthController(MemoryTokenStore()));

  test('a cold start at a deep link resumes there once signed in', () async {
    // Not bootstrapped yet: hold on the splash, remembering the target.
    expect(_go(auth, '/payslip/2'), '/?from=%2Fpayslip%2F2');

    await auth.onLoggedIn(fakeJwt());
    auth.markBootstrapped();
    expect(_go(auth, '/?from=%2Fpayslip%2F2'), '/payslip/2');
  });

  test('a signed-out cold start carries the target through login', () async {
    auth.markBootstrapped();
    expect(_go(auth, '/?from=%2Fleaves%2F17'), '/login?from=%2Fleaves%2F17');
    expect(_go(auth, '/login?from=%2Fleaves%2F17'), isNull);

    await auth.onLoggedIn(fakeJwt());
    expect(_go(auth, '/login?from=%2Fleaves%2F17'), '/leaves/17');
  });

  test(
    'signing out during use does not hand the next user a deep link',
    () async {
      await auth.onLoggedIn(fakeJwt());
      auth.markBootstrapped();
      await auth.logout();
      expect(_go(auth, '/payslip/2'), '/login');

      await auth.onLoggedIn(fakeJwt(email: 'b@test.com'));
      expect(_go(auth, '/login'), '/home');
    },
  );

  test('ignores targets that are not in-app paths', () async {
    await auth.onLoggedIn(fakeJwt());
    auth.markBootstrapped();
    expect(_go(auth, '/?from=https%3A%2F%2Fevil.example'), '/home');
    expect(_go(auth, '/?from=%2F%2Fevil.example'), '/home');
    expect(_go(auth, '/?from=%2Flogin'), '/home');
    expect(_go(auth, '/'), '/home');
  });
}
