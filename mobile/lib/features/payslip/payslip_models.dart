import 'dart:convert';
import 'dart:typed_data';

// Payslip domain models, decoded from Emp.Api's A4 self-service endpoints.

/// The caller's current salary (`GET /api/Salary/mine` → SalaryDto). `netSalary` is
/// computed server-side (basic + allowances − deductions).
class SalaryInfo {
  const SalaryInfo({
    required this.id,
    required this.basicSalary,
    required this.allowances,
    required this.deductions,
    required this.netSalary,
    required this.effectiveDate,
  });

  final int id;
  final double basicSalary;
  final double allowances;
  final double deductions;
  final double netSalary;
  final DateTime? effectiveDate;

  factory SalaryInfo.fromJson(Map<String, dynamic> j) => SalaryInfo(
    id: (j['id'] as num?)?.toInt() ?? 0,
    basicSalary: _num(j['basicSalary']),
    allowances: _num(j['allowances']),
    deductions: _num(j['deductions']),
    netSalary: _num(j['netSalary']),
    effectiveDate: _date(j['effectiveDate']),
  );
}

/// One generated payroll record (`GET /api/Payrolls/mine` → PayrollDto).
class Payslip {
  const Payslip({
    required this.id,
    required this.grossSalary,
    required this.deductions,
    required this.netSalary,
    required this.salaryMonth,
    required this.isPaid,
    required this.generatedAt,
    this.employeeName = '',
  });

  final int id;
  final String employeeName;
  final double grossSalary;
  final double deductions;
  final double netSalary;
  final DateTime? salaryMonth;
  final bool isPaid;
  final DateTime? generatedAt;

  factory Payslip.fromJson(Map<String, dynamic> j) => Payslip(
    id: (j['id'] as num?)?.toInt() ?? 0,
    grossSalary: _num(j['grossSalary']),
    deductions: _num(j['deductions']),
    netSalary: _num(j['netSalary']),
    salaryMonth: _date(j['salaryMonth']),
    isPaid: j['isPaid'] == true,
    generatedAt: _date(j['generatedAt']),
    employeeName: '${j['employeeName'] ?? ''}',
  );

  /// Whether [salary]'s basic/allowances breakdown still explains this payslip. A payslip
  /// only stores totals; if the salary changed since it was generated, showing today's
  /// breakdown would be wrong. Same rule as the web console's payslip page.
  bool breakdownMatches(SalaryInfo? salary) =>
      salary != null &&
      _cents(salary.basicSalary + salary.allowances) == _cents(grossSalary) &&
      _cents(salary.deductions) == _cents(deductions);

  static int _cents(double v) => (v * 100).round();
}

double _num(Object? v) => (v as num?)?.toDouble() ?? 0;

DateTime? _date(Object? v) =>
    (v is String && v.isNotEmpty) ? DateTime.tryParse(v) : null;

/// Company branding shown on payslips (`GET /api/Settings` → CompanySettingsDto). Any
/// signed-in user may read it; only the fields a payslip needs are kept.
class CompanyInfo {
  const CompanyInfo({
    required this.companyName,
    required this.address,
    required this.phone,
    required this.email,
    required this.logo,
  });

  final String companyName;
  final String address;
  final String phone;
  final String email;

  /// Decoded logo image, or null when none is set or it doesn't decode. The server stores
  /// raw base64 (the web console renders it as `data:image/png;base64,…`).
  final Uint8List? logo;

  factory CompanyInfo.fromJson(Map<String, dynamic> j) => CompanyInfo(
    companyName: '${j['companyName'] ?? ''}',
    address: '${j['address'] ?? ''}',
    phone: '${j['phone'] ?? ''}',
    email: '${j['email'] ?? ''}',
    logo: _decodeLogo(j['logoBase64']),
  );

  static Uint8List? _decodeLogo(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    var data = raw.trim();
    // Tolerate a full data URI as well as bare base64.
    final comma = data.indexOf(',');
    if (data.startsWith('data:') && comma >= 0) {
      data = data.substring(comma + 1);
    }
    try {
      return base64Decode(base64.normalize(data.replaceAll(RegExp(r'\s'), '')));
    } on FormatException {
      return null;
    }
  }
}
