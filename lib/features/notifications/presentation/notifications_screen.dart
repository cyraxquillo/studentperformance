import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../notifications/application/notification_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(userNotificationsProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: notifications.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => ErrorState(
            message: 'Could not load notifications: $error',
            onRetry: () => ref.invalidate(userNotificationsProvider),
          ),
          data: (items) => RefreshIndicator(
            onRefresh: () => _refresh(context, ref),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                SectionHeader(
                  title: 'Notifications',
                  subtitle:
                      '${items.where((item) => !item.isRead).length} unread updates',
                ),
                const SizedBox(height: AppSpacing.md),
                if (items.isEmpty)
                  const SizedBox(
                    height: 320,
                    child: EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'You’re all caught up',
                      message: 'Grade, attendance, and school announcement updates will appear here.',
                    ),
                  )
                else
                  ...items.map(
                    (notification) => Card(
                      child: Semantics(
                        button: !notification.isRead,
                        label:
                            '${notification.isRead ? 'Read' : 'Unread'} notification: ${notification.title}. ${notification.body}',
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: notification.isRead
                                ? Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest
                                : Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                            child: Icon(
                              _iconFor(notification.type),
                              color: notification.isRead
                                  ? Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant
                                  : Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          title: Text(notification.title),
                          subtitle: Text(
                            '${notification.body}\n${DateFormat('MMM d, yyyy · h:mm a').format(notification.createdAt)}',
                          ),
                          isThreeLine: true,
                          trailing: notification.isRead
                              ? const Icon(Icons.done_all_rounded)
                              : Icon(
                                  Icons.circle,
                                  size: 12,
                                  color: Theme.of(context).colorScheme.primary,
                                  semanticLabel: 'Unread',
                                ),
                          onTap: notification.isRead
                              ? null
                              : () => _markRead(context, ref, notification.id),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String type) => switch (type) {
    'grade' || 'grades' => Icons.grade_outlined,
    'attendance' => Icons.event_available_outlined,
    'announcement' || 'announcements' => Icons.campaign_outlined,
    _ => Icons.notifications_outlined,
  };

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    await HapticFeedback.mediumImpact();
    try {
      ref.invalidate(userNotificationsProvider);
      await ref.read(userNotificationsProvider.future);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh notifications: $error')),
      );
    }
  }

  Future<void> _markRead(
    BuildContext context,
    WidgetRef ref,
    String notificationId,
  ) async {
    final user = ref.read(authUserProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to update notifications.')),
      );
      return;
    }
    await HapticFeedback.selectionClick();
    try {
      await ref
          .read(schoolRepositoryProvider)
          .markNotificationRead(
            userId: user.id,
            notificationId: notificationId,
          );
      ref.invalidate(userNotificationsProvider);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update notification: $error')),
      );
    }
  }
}
