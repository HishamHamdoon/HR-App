import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';

import '../features/settings/preferences_providers.dart';

/// Formats calendar dates (leave days, birth/hire dates) in the user's preferred calendar.
///
/// Hijri uses Umm al-Qura, like the web console's `HijriDateHelper`. Payroll months are
/// NOT formatted here: they are Gregorian months by definition and the web console shows
/// them in Gregorian whatever the preference (`PayslipFormat`).
class AppDates {
  const AppDates({required this.locale, required this.hijri});

  /// The formatter for the current locale and the signed-in user's calendar preference.
  factory AppDates.of(BuildContext context, WidgetRef ref) => AppDates(
    locale: Localizations.localeOf(context).toString(),
    hijri: ref.watch(preferencesProvider)?.isHijri ?? false,
  );

  final String locale;
  final bool hijri;

  static const _hijriMonthsAr = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static const _hijriMonthsEn = [
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    'Shaban',
    'Ramadan',
    'Shawwal',
    'Dhu al-Qadah',
    'Dhu al-Hijjah',
  ];

  /// Medium date, e.g. "Feb 1, 2027" or, in Hijri, "3 Shaban 1448 AH".
  String date(DateTime d) =>
      hijri ? _hijri(d) : DateFormat.yMMMd(locale).format(d);

  /// Long date, e.g. "February 1, 2027" (Hijri has a single long form).
  String longDate(DateTime d) =>
      hijri ? _hijri(d) : DateFormat.yMMMMd(locale).format(d);

  /// "start – end", or a single date when they fall on the same day.
  String range(DateTime? start, DateTime? end) {
    if (start == null) return '';
    if (end == null || _sameDay(start, end)) return date(start);
    return '${date(start)} – ${date(end)}';
  }

  String _hijri(DateTime d) {
    // Umm al-Qura only covers 1356–1500 AH (1937–2077); fall back to Gregorian outside it.
    // Out of range, the package leaves its `late` fields unset, so reading them throws.
    final int y, m, day;
    try {
      final h = HijriCalendar.fromDate(DateTime(d.year, d.month, d.day));
      (y, m, day) = (h.hYear, h.hMonth, h.hDay);
    } catch (_) {
      return DateFormat.yMMMd(locale).format(d);
    }
    if (m < 1 || m > 12) return DateFormat.yMMMd(locale).format(d);
    final ar = locale.startsWith('ar');
    final month = (ar ? _hijriMonthsAr : _hijriMonthsEn)[m - 1];
    return ar ? '$day $month $y هـ' : '$day $month $y AH';
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
