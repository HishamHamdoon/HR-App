import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/files/share_file.dart';
import '../../l10n/app_localizations.dart';
import 'payslip_models.dart';
import 'payslip_providers.dart';

/// One month's payslip, laid out like the web console's My Payslips page: company header,
/// month and paid state, then gross → deductions → net. The basic/allowances breakdown is
/// shown only while the current salary still adds up to this payslip's totals.
///
/// Reads from the already-loaded history (`GET /api/Payrolls/mine`) — the API has no
/// per-payslip endpoint for employees — so the route survives a browser reload too.
class PayslipDetailsScreen extends ConsumerWidget {
  const PayslipDetailsScreen({super.key, required this.payslipId});

  final int payslipId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final payrolls = ref.watch(myPayrollsProvider);
    final payslip = payrolls.value?.where((p) => p.id == payslipId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.payslipDetailsTitle),
        actions: [
          if (payslip != null)
            IconButton(
              tooltip: l.share,
              icon: const Icon(Icons.share),
              onPressed: () => _share(context, ref, payslip),
            ),
        ],
      ),
      body: payrolls.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$e', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => ref.invalidate(myPayrollsProvider),
                child: Text(l.retry),
              ),
            ],
          ),
        ),
        data: (_) => payslip == null
            ? Center(child: Text(l.payslipNotFound))
            : _PayslipBody(payslip: payslip),
      ),
    );
  }

  Future<void> _share(BuildContext context, WidgetRef ref, Payslip p) async {
    final l = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final locale = Localizations.localeOf(context).toString();
    final company = ref.read(companyInfoProvider).value;
    final text = payslipSummary(
      l: l,
      locale: locale,
      payslip: p,
      companyName: company?.companyName,
    );
    final outcome = await shareText(
      text,
      subject: '${l.payslipDetailsTitle} — ${_month(p, locale)}',
    );
    if (outcome == ShareOutcome.copied) {
      messenger.showSnackBar(SnackBar(content: Text(l.payslipCopied)));
    }
  }
}

/// Plain-text payslip for the share sheet (email, messaging). Kept public for tests.
String payslipSummary({
  required AppL10n l,
  required String locale,
  required Payslip payslip,
  String? companyName,
}) {
  final money = NumberFormat.decimalPattern(locale);
  final lines = [
    if (companyName != null && companyName.isNotEmpty) companyName,
    '${l.payslipDetailsTitle} — ${_month(payslip, locale)}',
    if (payslip.employeeName.isNotEmpty) payslip.employeeName,
    '',
    '${l.grossSalary}: ${money.format(payslip.grossSalary)}',
    '${l.deductions}: - ${money.format(payslip.deductions)}',
    '${l.netSalary}: ${money.format(payslip.netSalary)}',
    payslip.isPaid ? l.paid : l.unpaid,
  ];
  return lines.join('\n');
}

/// Payroll months are always Gregorian (as on the web console), whatever the calendar
/// preference.
String _month(Payslip p, String locale) => p.salaryMonth == null
    ? ''
    : DateFormat.yMMMM(locale).format(p.salaryMonth!);

class _PayslipBody extends ConsumerWidget {
  const _PayslipBody({required this.payslip});

  final Payslip payslip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final locale = Localizations.localeOf(context).toString();
    final money = NumberFormat.decimalPattern(locale);
    final theme = Theme.of(context);
    final salary = ref.watch(mySalaryProvider).value;
    final showBreakdown = payslip.breakdownMatches(salary);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(child: CompanyHeader()),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          l.payslipDetailsTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          _month(payslip, locale),
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 6),
                        PaidChip(isPaid: payslip.isPaid),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: _Labeled(
                        label: l.employeeLabel,
                        value: payslip.employeeName,
                      ),
                    ),
                    if (payslip.generatedAt != null)
                      _Labeled(
                        label: l.generatedOn,
                        value: DateFormat.yMMMd(
                          locale,
                        ).format(payslip.generatedAt!),
                        end: true,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (showBreakdown) ...[
                  _Line(l.basicSalary, money.format(salary!.basicSalary)),
                  _Line(l.allowances, money.format(salary.allowances)),
                ],
                _Line(
                  l.grossSalary,
                  money.format(payslip.grossSalary),
                  bold: true,
                ),
                _Line(
                  l.deductions,
                  '- ${money.format(payslip.deductions)}',
                  color: theme.colorScheme.error,
                ),
                const Divider(height: 24),
                _Line(
                  l.netSalary,
                  money.format(payslip.netSalary),
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Logo, name, address and phone from `GET /api/Settings`. Renders nothing while loading
/// or if the settings can't be read — branding must never block a payslip.
class CompanyHeader extends ConsumerWidget {
  const CompanyHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final company = ref.watch(companyInfoProvider).value;
    if (company == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (company.logo != null) ...[
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 48, maxWidth: 180),
            child: Image.memory(
              company.logo!,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (company.companyName.isNotEmpty)
          Text(company.companyName, style: theme.textTheme.titleMedium),
        if (company.address.isNotEmpty) Text(company.address, style: muted),
        if (company.phone.isNotEmpty) Text(company.phone, style: muted),
      ],
    );
  }
}

class PaidChip extends StatelessWidget {
  const PaidChip({super.key, required this.isPaid});

  final bool isPaid;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final color = isPaid ? Colors.green : Colors.orange;
    return Chip(
      label: Text(
        isPaid ? l.paid : l.unpaid,
        style: const TextStyle(fontSize: 12),
      ),
      backgroundColor: color.withValues(alpha: 0.15),
      side: BorderSide(color: color),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.value, this.end = false});

  final String label;
  final String value;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(value, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(
    this.label,
    this.value, {
    this.bold = false,
    this.color,
    this.style,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? color;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    var s = style ?? Theme.of(context).textTheme.bodyLarge;
    if (bold) s = s?.copyWith(fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: s),
          Text(value, style: color == null ? s : s?.copyWith(color: color)),
        ],
      ),
    );
  }
}
