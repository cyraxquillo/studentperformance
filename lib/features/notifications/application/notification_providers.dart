import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../school/domain/school_models.dart';

final userNotificationsProvider = FutureProvider<List<AppNotification>>((
  ref,
) async {
  final user = ref.watch(authUserProvider).value;
  if (user == null) {
    throw StateError('Sign in before loading notifications.');
  }
  final notifications = await ref
      .watch(schoolRepositoryProvider)
      .getNotifications(userId: user.id);
  return notifications.toList()
    ..sort((first, second) => second.createdAt.compareTo(first.createdAt));
});
