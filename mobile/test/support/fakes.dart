import 'dart:convert';

import 'package:hr_app/core/auth/token_store.dart';

/// In-memory [TokenStore], so tests don't need the secure-storage platform channel.
class MemoryTokenStore extends TokenStore {
  MemoryTokenStore() : super();

  String? access;
  String? refresh;

  @override
  Future<void> saveAccessToken(String token) async => access = token;

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<void> saveRefreshToken(String token) async => refresh = token;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

/// An unsigned JWT carrying Emp.Api's claim names. The app never verifies signatures, so
/// this is enough for anything that reads claims.
String fakeJwt({
  String email = 'emp@test.com',
  int employeeId = 9,
  String theme = 'light',
  String calendar = 'Gregorian',
  String lang = 'en',
  bool isManager = false,
}) {
  String part(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp =
      DateTime.now().add(const Duration(hours: 8)).millisecondsSinceEpoch ~/
      1000;
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'email': email, 'name': email, 'EmployeeId': '$employeeId', 'IsManager': isManager ? 'true' : 'false', 'MustChangePassword': 'false', 'PreferredTheme': theme, 'Calendar': calendar, 'Lang': lang, 'role': 'Employee', 'exp': exp})}.sig';
}
