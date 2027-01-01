import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_envelope.dart';
import '../../core/dates.dart';
import '../../core/files/share_file.dart';
import '../../l10n/app_localizations.dart';
import 'leave_calc.dart';
import 'leave_models.dart';
import 'leave_providers.dart';
import 'leave_screen.dart' show LeaveStatusChip;

/// One leave request in full (`GET /api/Leaves/{id}`), with its attachment. Opened from
/// the employee's history and from a manager's team list (the approver may read it too).
class LeaveDetailsScreen extends ConsumerWidget {
  const LeaveDetailsScreen({super.key, required this.leaveId});

  final int leaveId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final leave = ref.watch(leaveDetailsProvider(leaveId));

    return Scaffold(
      appBar: AppBar(title: Text(l.leaveDetailsTitle)),
      body: leave.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  e is ApiException ? e.message : '$e',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () =>
                      ref.invalidate(leaveDetailsProvider(leaveId)),
                  child: Text(l.retry),
                ),
              ],
            ),
          ),
        ),
        data: (leave) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(leaveDetailsProvider(leaveId)),
          child: _Details(leave: leave),
        ),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.leave});

  final LeaveRequest leave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final dates = AppDates.of(context, ref);
    final theme = Theme.of(context);
    final start = leave.startDate;
    final end = leave.endDate ?? leave.startDate;
    final days = (start != null && end != null)
        ? effectiveDays(start, end, leave.isHalfDay)
        : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(leave.leaveName, style: theme.textTheme.titleLarge),
            ),
            LeaveStatusChip(status: leave.status),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                if (leave.employeeName.isNotEmpty)
                  _Row(label: l.employeeLabel, value: leave.employeeName),
                _Row(label: l.datesLabel, value: dates.range(start, end)),
                if (days != null)
                  _Row(
                    label: l.durationLabel,
                    value: leave.isHalfDay ? l.halfDay : l.daysCount(_n(days)),
                  ),
                if (leave.createdAt != null)
                  _Row(
                    label: l.requestedOn,
                    value: dates.date(leave.createdAt!),
                  ),
                _Row(
                  label: l.approverLabel,
                  value: leave.managerName.isEmpty ? '—' : leave.managerName,
                ),
                if (leave.note.isNotEmpty)
                  _Row(label: l.note, value: leave.note),
              ],
            ),
          ),
        ),
        if (leave.status != 'PENDING') ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  if (leave.decidedAt != null)
                    _Row(
                      label: l.decidedOn,
                      value: dates.date(leave.decidedAt!),
                    ),
                  _Row(
                    label: l.decisionNoteLabel,
                    value: leave.decisionNote.isEmpty
                        ? '—'
                        : leave.decisionNote,
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (leave.hasAttachment)
          _AttachmentButton(leave: leave)
        else
          Text(l.noAttachment, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Fetches the attachment through the authorized endpoint. Images open in a preview;
/// anything else (PDF, Word) goes to the share sheet, or downloads in a browser.
class _AttachmentButton extends ConsumerStatefulWidget {
  const _AttachmentButton({required this.leave});

  final LeaveRequest leave;

  @override
  ConsumerState<_AttachmentButton> createState() => _AttachmentButtonState();
}

class _AttachmentButtonState extends ConsumerState<_AttachmentButton> {
  bool _busy = false;

  Future<void> _open() async {
    final l = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = widget.leave.attachmentFileName;
    setState(() => _busy = true);
    try {
      final file = await ref
          .read(leaveRepositoryProvider)
          .getAttachment(widget.leave.id);
      if (!mounted) return;
      if (file.isImage) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => _ImagePreview(file: file, name: name),
        );
      } else {
        await _shareOrReport(messenger, l, file, name);
      }
    } on ApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (e.statusCode) {
            403 => l.attachmentForbidden,
            404 => l.attachmentMissing,
            _ => e.message,
          }),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return FilledButton.tonalIcon(
      onPressed: _busy ? null : _open,
      icon: _busy
          ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.attachment),
      label: Text(l.viewAttachment),
    );
  }
}

/// Shares [file]; if the platform can neither share nor download it, says so instead of
/// failing silently.
Future<void> _shareOrReport(
  ScaffoldMessengerState messenger,
  AppL10n l,
  DownloadedFile file,
  String name,
) async {
  try {
    await shareFile(file.bytes, name: name, mimeType: file.contentType);
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l.shareFailed)));
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.file, required this.name});

  final DownloadedFile file;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: InteractiveViewer(
              child: Image.memory(
                file.bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l.attachmentMissing),
                ),
              ),
            ),
          ),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _shareOrReport(
                  ScaffoldMessenger.of(context),
                  l,
                  file,
                  name,
                ),
                icon: const Icon(Icons.share),
                label: Text(l.share),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.close),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

String _n(double v) => v == v.roundToDouble() ? v.toInt().toString() : '$v';
