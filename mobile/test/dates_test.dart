import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/dates.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  test('Gregorian by default', () {
    const d = AppDates(locale: 'en', hijri: false);
    expect(d.date(DateTime(2027, 2, 1)), 'Feb 1, 2027');
    expect(d.longDate(DateTime(2027, 2, 1)), 'February 1, 2027');
  });

  test('Hijri uses Umm al-Qura, named in the active language', () {
    // 23 March 2023 was 1 Ramadan 1444 in Saudi Arabia (Umm al-Qura).
    final day = DateTime(2023, 3, 23);
    expect(
      const AppDates(locale: 'en', hijri: true).date(day),
      '1 Ramadan 1444 AH',
    );
    expect(
      const AppDates(locale: 'ar', hijri: true).date(day),
      '1 رمضان 1444 هـ',
    );
  });

  test('range collapses a single day and joins two', () {
    const d = AppDates(locale: 'en', hijri: false);
    expect(d.range(null, null), '');
    expect(
      d.range(DateTime(2027, 2, 1), DateTime(2027, 2, 1, 15)),
      'Feb 1, 2027',
    );
    expect(
      d.range(DateTime(2027, 2, 1), DateTime(2027, 2, 3)),
      'Feb 1, 2027 – Feb 3, 2027',
    );
  });

  test('Hijri falls back to Gregorian outside the Umm al-Qura table', () {
    const d = AppDates(locale: 'en', hijri: true);
    expect(d.date(DateTime(1900, 1, 1)), 'Jan 1, 1900');
  });
}
