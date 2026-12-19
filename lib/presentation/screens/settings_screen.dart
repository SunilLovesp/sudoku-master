import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/leaderboard_repository.dart';
import '../providers/settings_provider.dart';
import '../providers/stats_provider.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const languageNames = {'en': 'English', 'es': 'Español', 'fr': 'Français', 'de': 'Deutsch'};

  Future<void> _pickLanguage(BuildContext context, SettingsProvider provider) async {
    final current = provider.settings.languageCode;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.tr('language')),
        children: [
          for (final code in AppSettings.supportedLanguages)
            ListTile(
              title: Text(languageNames[code] ?? code),
              trailing: code == current ? Icon(Icons.check_rounded, color: Theme.of(ctx).colorScheme.primary) : null,
              onTap: () => Navigator.of(ctx).pop(code),
            ),
        ],
      ),
    );
    if (picked != null) provider.update((s) => s.copyWith(languageCode: picked));
  }

  Future<void> _resetStats(BuildContext context) async {
    final stats = context.read<StatsProvider>();
    final leaderboard = context.read<LeaderboardRepository>();
    final ok = await showConfirmDialog(
      context,
      title: context.tr('reset_stats_title'),
      message: context.tr('reset_stats_message'),
      confirmLabel: context.tr('reset'),
      destructive: true,
    );
    if (!ok) return;
    await stats.resetAll();
    await leaderboard.clear();
    if (context.mounted) showAppSnackBar(context, context.tr('stats_reset_done'), icon: Icons.check_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SettingsProvider>();
    final s = provider.settings;
    void set(AppSettings Function(AppSettings) f) => provider.update(f);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            MaxWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Section(
                    title: context.tr('appearance'),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(context.tr('theme'), style: Theme.of(context).textTheme.bodyLarge),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: SegmentedButton<AppThemeMode>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: AppThemeMode.system,
                              icon: const Icon(Icons.brightness_auto_rounded),
                              label: Text(context.tr('theme_system')),
                            ),
                            ButtonSegment(
                              value: AppThemeMode.light,
                              icon: const Icon(Icons.light_mode_rounded),
                              label: Text(context.tr('theme_light')),
                            ),
                            ButtonSegment(
                              value: AppThemeMode.dark,
                              icon: const Icon(Icons.dark_mode_rounded),
                              label: Text(context.tr('theme_dark')),
                            ),
                          ],
                          selected: {s.themeMode},
                          onSelectionChanged: (v) => set((x) => x.copyWith(themeMode: v.first)),
                        ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.language_rounded),
                        title: Text(context.tr('language')),
                        subtitle: Text(languageNames[s.languageCode] ?? s.languageCode),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _pickLanguage(context, provider),
                      ),
                    ],
                  ),
                  _Section(
                    title: context.tr('gameplay'),
                    children: [
                      _Toggle(
                        icon: Icons.error_outline_rounded,
                        title: context.tr('highlight_mistakes'),
                        subtitle: context.tr('highlight_mistakes_desc'),
                        value: s.highlightMistakes,
                        onChanged: (v) => set((x) => x.copyWith(highlightMistakes: v)),
                      ),
                      _Toggle(
                        icon: Icons.filter_9_plus_rounded,
                        title: context.tr('highlight_same'),
                        subtitle: context.tr('highlight_same_desc'),
                        value: s.highlightSameNumbers,
                        onChanged: (v) => set((x) => x.copyWith(highlightSameNumbers: v)),
                      ),
                      _Toggle(
                        icon: Icons.auto_fix_high_rounded,
                        title: context.tr('auto_remove_notes'),
                        subtitle: context.tr('auto_remove_notes_desc'),
                        value: s.autoRemoveNotes,
                        onChanged: (v) => set((x) => x.copyWith(autoRemoveNotes: v)),
                      ),
                      _Toggle(
                        icon: Icons.timer_outlined,
                        title: context.tr('show_timer'),
                        subtitle: context.tr('show_timer_desc'),
                        value: s.showTimer,
                        onChanged: (v) => set((x) => x.copyWith(showTimer: v)),
                      ),
                    ],
                  ),
                  _Section(
                    title: context.tr('sound_haptics'),
                    children: [
                      _Toggle(
                        icon: Icons.volume_up_rounded,
                        title: context.tr('sound'),
                        value: s.soundEnabled,
                        onChanged: (v) => set((x) => x.copyWith(soundEnabled: v)),
                      ),
                      _Toggle(
                        icon: Icons.vibration_rounded,
                        title: context.tr('vibration'),
                        value: s.vibrationEnabled,
                        onChanged: (v) => set((x) => x.copyWith(vibrationEnabled: v)),
                      ),
                    ],
                  ),
                  _Section(
                    title: context.tr('data'),
                    children: [
                      ListTile(
                        leading: Icon(Icons.delete_outline_rounded, color: Theme.of(context).colorScheme.error),
                        title: Text(context.tr('reset_stats')),
                        subtitle: Text(context.tr('reset_stats_desc')),
                        onTap: () => _resetStats(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      '${context.tr('app_name')} • ${context.tr('version')} 1.0.0',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              title.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.icon, required this.title, required this.value, required this.onChanged, this.subtitle});

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      onChanged: onChanged,
    );
  }
}
