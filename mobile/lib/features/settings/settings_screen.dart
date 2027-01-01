import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_envelope.dart';
import '../../l10n/app_localizations.dart';
import 'preferences.dart';
import 'preferences_providers.dart';

/// Theme, language and calendar. Saved on the account, so they follow the user to the web
/// console and their other devices.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _saving = false;

  Future<void> _save(UiPreferences next) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = AppL10n.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(preferencesProvider.notifier).save(next);
    } on ApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l.preferencesSaveFailed(e.message))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final prefs = ref.watch(preferencesProvider) ?? const UiPreferences();
    final enabled = !_saving;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.settingsTitle),
        bottom: _saving
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(
            title: l.themeLabel,
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'light',
                  icon: const Icon(Icons.light_mode),
                  label: Text(l.themeLight),
                ),
                ButtonSegment(
                  value: 'dark',
                  icon: const Icon(Icons.dark_mode),
                  label: Text(l.themeDark),
                ),
              ],
              selected: {prefs.theme},
              onSelectionChanged: enabled
                  ? (s) => _save(prefs.copyWith(theme: s.first))
                  : null,
            ),
          ),
          _Section(
            title: l.languageLabel,
            child: SegmentedButton<String>(
              segments: const [
                // Each language is named in itself, so it is findable whatever is active.
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'ar', label: Text('العربية')),
              ],
              selected: {prefs.language},
              onSelectionChanged: enabled
                  ? (s) => _save(prefs.copyWith(language: s.first))
                  : null,
            ),
          ),
          _Section(
            title: l.calendarLabel,
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'Gregorian',
                  label: Text(l.calendarGregorian),
                ),
                ButtonSegment(value: 'Hijri', label: Text(l.calendarHijri)),
              ],
              selected: {prefs.calendar},
              onSelectionChanged: enabled
                  ? (s) => _save(prefs.copyWith(calendar: s.first))
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l.preferencesSyncedHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: child),
        ],
      ),
    );
  }
}
