import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/portal_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsState = ref.watch(appSettingsProvider);
    if (settingsState.hasError) {
      return ErrorState(
        message: 'Could not load preferences: ${settingsState.error}',
        onRetry: () => ref.invalidate(appSettingsProvider),
      );
    }
    final settings = settingsState.value ?? const AppSettings();
    final controller = ref.read(appSettingsProvider.notifier);
    final user = ref.watch(authUserProvider).value;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            SectionHeader(
              title: 'Settings',
              subtitle: 'Personalize your portal experience',
            ),
            if (settingsState.isLoading) ...[
              const SizedBox(height: AppSpacing.sm),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: AppSpacing.lg),
            PortalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.settings_suggest_outlined),
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: settingsState.isLoading
                        ? null
                        : (selection) => _update(
                            context,
                            () => controller.setThemeMode(selection.single),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PortalCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Notifications'),
                    subtitle: const Text('Enable push alerts on this device'),
                    value: settings.notificationsEnabled,
                    onChanged: settingsState.isLoading
                        ? null
                        : (enabled) => _toggleNotifications(
                            context,
                            controller,
                            enabled,
                          ),
                  ),
                  const Divider(height: 1),
                  _categorySwitch(
                    title: 'Grade updates',
                    category: NotificationCategory.grades,
                    settings: settings,
                    controller: controller,
                    context: context,
                  ),
                  _categorySwitch(
                    title: 'Attendance alerts',
                    category: NotificationCategory.attendance,
                    settings: settings,
                    controller: controller,
                    context: context,
                  ),
                  _categorySwitch(
                    title: 'Announcements',
                    category: NotificationCategory.announcements,
                    settings: settings,
                    controller: controller,
                    context: context,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Preferences are saved on this device. Push delivery requires a connected Firebase project.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: user == null
                  ? null
                  : () => context.go('${user.role.routePath}/onboarding'),
              icon: const Icon(Icons.lightbulb_outline_rounded),
              label: const Text('View the getting started guide'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categorySwitch({
    required String title,
    required NotificationCategory category,
    required AppSettings settings,
    required AppSettingsController controller,
    required BuildContext context,
  }) => SwitchListTile(
    title: Text(title),
    value: settings.notificationCategories.contains(category),
    onChanged: settings.notificationsEnabled
        ? (enabled) => _update(
            context,
            () => controller.setNotificationCategory(category, enabled),
          )
        : null,
  );

  Future<void> _toggleNotifications(
    BuildContext context,
    AppSettingsController controller,
    bool enabled,
  ) async {
    try {
      final saved = await controller.setNotificationsEnabled(enabled);
      if (!saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Notification permission was denied. Enable it in system settings to continue.',
            ),
          ),
        );
      }
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update notifications: $error')),
      );
    }
  }

  Future<void> _update(
    BuildContext context,
    Future<void> Function() update,
  ) async {
    try {
      await update();
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save setting: $error')));
    }
  }
}
