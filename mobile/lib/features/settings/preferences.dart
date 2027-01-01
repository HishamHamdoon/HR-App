import 'package:flutter/material.dart';

/// The user's UI preferences as Emp.Api stores them on the account (`ApplicationUser`):
/// theme `light` | `dark`, calendar `Gregorian` | `Hijri`, language `en` | `ar`.
///
/// They travel in the access token (`PreferredTheme`, `Calendar`, `Lang` claims) and are
/// saved with `POST /api/Auth/preferences`, so a change made here also applies on the web
/// console and on the user's other devices.
class UiPreferences {
  const UiPreferences({
    this.theme = 'light',
    this.calendar = 'Gregorian',
    this.language = 'en',
  });

  final String theme;
  final String calendar;
  final String language;

  bool get isDark => theme == 'dark';
  bool get isHijri => calendar == 'Hijri';
  ThemeMode get themeMode => isDark ? ThemeMode.dark : ThemeMode.light;
  Locale get locale => Locale(language);

  /// Normalises whatever the server or a token carries into the canonical values, with
  /// the same fallbacks the API applies (`AuthService.UpdatePreferencesAsync`).
  factory UiPreferences.normalized({
    String? theme,
    String? calendar,
    String? language,
  }) => UiPreferences(
    theme: (theme ?? '').toLowerCase() == 'dark' ? 'dark' : 'light',
    calendar: (calendar ?? '').toLowerCase() == 'hijri' ? 'Hijri' : 'Gregorian',
    language: (language ?? '').toLowerCase() == 'ar' ? 'ar' : 'en',
  );

  /// The `result` of `POST /api/Auth/preferences`: `{theme, calendar, language}`.
  factory UiPreferences.fromJson(Map<String, dynamic> j) =>
      UiPreferences.normalized(
        theme: j['theme'] as String?,
        calendar: j['calendar'] as String?,
        language: j['language'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'theme': theme,
    'calendar': calendar,
    'language': language,
  };

  UiPreferences copyWith({String? theme, String? calendar, String? language}) =>
      UiPreferences(
        theme: theme ?? this.theme,
        calendar: calendar ?? this.calendar,
        language: language ?? this.language,
      );

  @override
  bool operator ==(Object other) =>
      other is UiPreferences &&
      other.theme == theme &&
      other.calendar == calendar &&
      other.language == language;

  @override
  int get hashCode => Object.hash(theme, calendar, language);
}
