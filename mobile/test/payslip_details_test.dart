import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/payslip/payslip_details_screen.dart';
import 'package:hr_app/features/payslip/payslip_models.dart';
import 'package:hr_app/features/payslip/payslip_providers.dart';
import 'package:hr_app/l10n/app_localizations.dart';
import 'package:hr_app/l10n/app_localizations_en.dart';

// A 1x1 transparent PNG.
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

/// Shape of `GET /api/Payrolls/mine` items on the running API.
Payslip _payslip({bool isPaid = false}) => Payslip.fromJson({
  'id': 2,
  'employeeId': 9,
  'employeeName': 'IT department Employee 1',
  'grossSalary': 11500.00,
  'deductions': 500.00,
  'netSalary': 11000.00,
  'salaryMonth': '2027-01-01T00:00:00',
  'isPaid': isPaid,
  'generatedAt': '2027-01-01T07:17:39.995666',
});

SalaryInfo _salary({double basic = 10000}) => SalaryInfo.fromJson({
  'id': 1,
  'basicSalary': basic,
  'allowances': 1500,
  'deductions': 500,
  'netSalary': basic + 1000,
  'effectiveDate': '2027-01-01T00:00:00',
});

CompanyInfo _company() => CompanyInfo.fromJson({
  'companyName': 'Quick Fix co,ltd.',
  'address': 'Riyadh Saudi Arabia',
  'phone': '00966508945350',
  'email': 'quick.fix@quick.com.sa',
  'logoBase64': _png,
});

Widget _app({required SalaryInfo? salary, CompanyInfo? company}) =>
    ProviderScope(
      overrides: [
        myPayrollsProvider.overrideWith((ref) async => [_payslip()]),
        mySalaryProvider.overrideWith((ref) async => salary),
        companyInfoProvider.overrideWith((ref) async => company ?? _company()),
      ],
      child: const MaterialApp(
        localizationsDelegates: [
          AppL10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppL10n.supportedLocales,
        home: PayslipDetailsScreen(payslipId: 2),
      ),
    );

void main() {
  group('CompanyInfo', () {
    test('decodes settings and a bare base64 logo', () {
      final c = _company();
      expect(c.companyName, 'Quick Fix co,ltd.');
      expect(c.address, 'Riyadh Saudi Arabia');
      expect(c.logo, base64Decode(_png));
    });

    test('accepts a data URI and ignores a broken or missing logo', () {
      expect(
        CompanyInfo.fromJson({
          'logoBase64': 'data:image/png;base64,$_png',
        }).logo,
        base64Decode(_png),
      );
      expect(
        CompanyInfo.fromJson({'logoBase64': '%%%not base64'}).logo,
        isNull,
      );
      expect(CompanyInfo.fromJson({'logoBase64': null}).logo, isNull);
      expect(CompanyInfo.fromJson({}).companyName, '');
    });
  });

  group('Payslip.breakdownMatches', () {
    test('true only while the current salary explains the payslip', () {
      expect(_payslip().breakdownMatches(_salary()), isTrue);
      expect(_payslip().breakdownMatches(_salary(basic: 12000)), isFalse);
      expect(_payslip().breakdownMatches(null), isFalse);
    });
  });

  testWidgets('details show branding, totals and the breakdown', (
    tester,
  ) async {
    await tester.pumpWidget(_app(salary: _salary()));
    await tester.pumpAndSettle();

    expect(find.text('Quick Fix co,ltd.'), findsOneWidget);
    expect(find.text('Riyadh Saudi Arabia'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget); // the logo
    expect(find.text('January 2027'), findsOneWidget);
    expect(find.text('Unpaid'), findsOneWidget);
    expect(find.text('IT department Employee 1'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('10,000'), findsOneWidget);
    expect(find.text('11,500'), findsOneWidget); // gross
    expect(find.text('- 500'), findsOneWidget);
    expect(find.text('11,000'), findsOneWidget); // net
    expect(find.byIcon(Icons.share), findsOneWidget);
  });

  testWidgets('hides the breakdown once the salary has changed', (
    tester,
  ) async {
    await tester.pumpWidget(_app(salary: _salary(basic: 12000)));
    await tester.pumpAndSettle();

    expect(find.text('Basic'), findsNothing);
    expect(find.text('11,000'), findsOneWidget);
  });

  testWidgets('unknown id shows a not-found message', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myPayrollsProvider.overrideWith((ref) async => [_payslip()]),
          mySalaryProvider.overrideWith((ref) async => null),
          companyInfoProvider.overrideWith((ref) async => _company()),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppL10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppL10n.supportedLocales,
          home: PayslipDetailsScreen(payslipId: 999),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('This payslip could not be found.'), findsOneWidget);
  });

  testWidgets('share falls back to the clipboard when sharing is unavailable', (
    tester,
  ) async {
    // Make the share call fail, as it does in a browser without the Web Share API (or
    // with no mail client for share_plus's mailto fallback). Capture the clipboard.
    const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      shareChannel,
      (call) async => throw PlatformException(code: 'unavailable'),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        shareChannel,
        null,
      ),
    );
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(_app(salary: _salary()));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.share));
    await tester.pumpAndSettle();

    expect(copied, contains('Net: 11,000'));
    expect(
      find.text(
        "Sharing isn't available here, so the payslip was copied to the clipboard.",
      ),
      findsOneWidget,
    );
  });

  test('share text summarises the payslip', () {
    final text = payslipSummary(
      l: AppL10nEn(),
      locale: 'en',
      payslip: _payslip(isPaid: true),
      companyName: 'Quick Fix co,ltd.',
    );
    expect(
      text,
      'Quick Fix co,ltd.\n'
      'Payslip — January 2027\n'
      'IT department Employee 1\n'
      '\n'
      'Gross: 11,500\n'
      'Deductions: - 500\n'
      'Net: 11,000\n'
      'Paid',
    );
  });
}
