import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_tokens.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../notifications/application/notification_providers.dart';
import '../application/dashboard_summary.dart';

class PortalNavigationShell extends ConsumerStatefulWidget {
  const PortalNavigationShell({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<PortalNavigationShell> createState() =>
      _PortalNavigationShellState();
}

class _PortalNavigationShellState extends ConsumerState<PortalNavigationShell> {
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _registeredSubscription;

  @override
  void initState() {
    super.initState();
    if (!AppConfig.useFirebase) return;
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      _handleForegroundMessage,
      onError: (Object error, StackTrace stackTrace) =>
          _showNotificationError('Could not receive push updates: $error'),
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _openNotifications,
      onError: (Object error, StackTrace stackTrace) =>
          _showNotificationError('Could not open notification: $error'),
    );
    _registeredSubscription = FirebaseMessaging.instance.onRegistered.listen(
      _saveRegisteredToken,
      onError: (Object error, StackTrace stackTrace) =>
          _showNotificationError('Could not update push registration: $error'),
    );
    unawaited(_openInitialMessage());
  }

  @override
  void dispose() {
    unawaited(_foregroundSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());
    unawaited(_registeredSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authUserProvider);
    final user = auth.value;
    if (user == null) {
      return Scaffold(
        body: Center(
          child: auth.hasError
              ? const Text('Unable to verify your school account.')
              : const CircularProgressIndicator(),
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 720;
    final extendedRail = width >= 1100;
    final destinations = _destinations(user.role, includeReports: useRail);
    final notificationState = ref.watch(userNotificationsProvider);
    final unreadCount =
        notificationState.value?.where((item) => !item.isRead).length ?? 0;
    final selectedIndex = _selectedDestination(
      GoRouterState.of(context).uri.path,
      user,
      destinations,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _pageTitle(GoRouterState.of(context).uri.path, destinations),
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.go('${user.role.routePath}/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.go('${user.role.routePath}/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
          Semantics(
            label:
                'Notifications${unreadCount == 0 ? '' : ', $unreadCount unread'}',
            button: true,
            child: IconButton(
              tooltip: 'Notifications',
              onPressed: () =>
                  context.go('${user.role.routePath}/notifications'),
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                label: Text('$unreadCount'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => _signOut(context, ref),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            if (useRail)
              NavigationRail(
                selectedIndex: selectedIndex,
                extended: extendedRail,
                labelType: extendedRail
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.selected,
                onDestinationSelected: (index) =>
                    _openDestination(context, user, destinations[index]),
                destinations: destinations
                    .map(
                      (destination) => NavigationRailDestination(
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.selectedIcon),
                        label: Text(destination.label),
                      ),
                    )
                    .toList(),
              ),
            Expanded(child: widget.child),
          ],
        ),
      ),
      bottomNavigationBar: useRail
          ? null
          : NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) =>
                  _openDestination(context, user, destinations[index]),
              destinations: destinations
                  .map(
                    (destination) => NavigationDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(destination.selectedIcon),
                      label: destination.label,
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Future<void> _openInitialMessage() async {
    try {
      final message = await FirebaseMessaging.instance.getInitialMessage();
      if (message != null && mounted) _openNotifications(message);
    } on Exception catch (error) {
      _showNotificationError('Could not load the opening notification: $error');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final settings = ref.read(appSettingsProvider).value;
    final category = message.data['category'];
    if (settings == null ||
        !settings.notificationsEnabled ||
        !settings.notificationCategories.any((item) => item.name == category)) {
      return;
    }
    ref.invalidate(userNotificationsProvider);
    ref.invalidate(dashboardSummaryProvider);
    final title = message.notification?.title ?? 'School update';
    final body = message.notification?.body ?? message.data['body'] ?? '';
    unawaited(HapticFeedback.selectionClick());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(body.isEmpty ? title : '$title: $body'),
        action: SnackBarAction(
          label: 'View',
          onPressed: () => _openNotifications(message),
        ),
      ),
    );
  }

  void _openNotifications(RemoteMessage message) {
    if (!mounted) return;
    final user = ref.read(authUserProvider).value;
    if (user == null) return;
    ref.invalidate(userNotificationsProvider);
    ref.invalidate(dashboardSummaryProvider);
    context.go('${user.role.routePath}/notifications');
  }

  Future<void> _saveRegisteredToken(String token) async {
    final user = ref.read(authUserProvider).value;
    final settings = ref.read(appSettingsProvider).value;
    if (user == null || settings == null || !settings.notificationsEnabled) {
      return;
    }
    try {
      await ref
          .read(schoolRepositoryProvider)
          .savePushToken(
            userId: user.id,
            token: token,
            categories: settings.notificationCategories
                .map((category) => category.name)
                .toList(growable: false),
          );
    } on Exception catch (error) {
      _showNotificationError(
        'Could not save this device for push alerts: $error',
      );
    }
  }

  void _showNotificationError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) context.go('/login');
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not sign out: $error')));
    }
  }

  void _openDestination(
    BuildContext context,
    AppUser user,
    _PortalDestination destination,
  ) {
    unawaited(HapticFeedback.selectionClick());
    final path = destination.section == null
        ? user.role.routePath
        : '${user.role.routePath}/section/${destination.section}';
    context.go(path);
  }

  int _selectedDestination(
    String path,
    AppUser user,
    List<_PortalDestination> destinations,
  ) {
    final index = destinations.indexWhere(
      (destination) =>
          destination.section != null &&
          (path == '${user.role.routePath}/section/${destination.section}' ||
              (user.role == UserRole.teacher &&
                  destination.section == 'classes' &&
                  path.startsWith('${user.role.routePath}/section/classes/'))),
    );
    if (index >= 0) return index;
    if (user.role == UserRole.admin &&
        path == '${user.role.routePath}/section/reports') {
      final insightsIndex = destinations.indexWhere(
        (destination) => destination.section == 'insights',
      );
      if (insightsIndex >= 0) return insightsIndex;
    }
    return 0;
  }

  String _pageTitle(String path, List<_PortalDestination> destinations) {
    if (path.endsWith('/profile')) return 'Profile';
    if (path.endsWith('/settings')) return 'Settings';
    if (path.endsWith('/notifications')) return 'Notifications';
    if (path.endsWith('/onboarding')) return 'Getting started';
    if (path.endsWith('/section/reports')) return 'Reports';
    if (path.contains('/section/classes/')) return 'Class workspace';
    final destination = destinations.where(
      (item) =>
          item.section != null && path.endsWith('/section/${item.section}'),
    );
    return destination.isEmpty
        ? 'Student Performance Portal'
        : destination.first.label;
  }

  List<_PortalDestination> _destinations(
    UserRole role, {
    required bool includeReports,
  }) => switch (role) {
    UserRole.admin => [
      _PortalDestination(
        'Overview',
        Icons.dashboard_outlined,
        Icons.dashboard_rounded,
      ),
      _PortalDestination(
        'People',
        Icons.people_outline_rounded,
        Icons.people_rounded,
        'people',
      ),
      _PortalDestination(
        'Classes',
        Icons.class_outlined,
        Icons.class_rounded,
        'classes',
      ),
      _PortalDestination(
        'Insights',
        Icons.insights_outlined,
        Icons.insights_rounded,
        'insights',
      ),
      _PortalDestination(
        'Announcements',
        Icons.campaign_outlined,
        Icons.campaign_rounded,
        'announcements',
      ),
      if (includeReports)
        _PortalDestination(
          'Reports',
          Icons.assessment_outlined,
          Icons.assessment_rounded,
          'reports',
        ),
    ],
    UserRole.teacher => const [
      _PortalDestination(
        'Overview',
        Icons.dashboard_outlined,
        Icons.dashboard_rounded,
      ),
      _PortalDestination(
        'Classes',
        Icons.class_outlined,
        Icons.class_rounded,
        'classes',
      ),
      _PortalDestination(
        'Grades',
        Icons.grade_outlined,
        Icons.grade_rounded,
        'grades',
      ),
      _PortalDestination(
        'Attendance',
        Icons.event_available_outlined,
        Icons.event_available_rounded,
        'attendance',
      ),
    ],
    UserRole.student => const [
      _PortalDestination(
        'Overview',
        Icons.dashboard_outlined,
        Icons.dashboard_rounded,
      ),
      _PortalDestination(
        'Grades',
        Icons.grade_outlined,
        Icons.grade_rounded,
        'grades',
      ),
      _PortalDestination(
        'Attendance',
        Icons.event_available_outlined,
        Icons.event_available_rounded,
        'attendance',
      ),
      _PortalDestination(
        'Schedule',
        Icons.calendar_month_outlined,
        Icons.calendar_month_rounded,
        'schedule',
      ),
      _PortalDestination(
        'Updates',
        Icons.notifications_none_rounded,
        Icons.notifications_rounded,
        'announcements',
      ),
    ],
    UserRole.parent => const [
      _PortalDestination(
        'Overview',
        Icons.dashboard_outlined,
        Icons.dashboard_rounded,
      ),
      _PortalDestination(
        'Children',
        Icons.family_restroom_outlined,
        Icons.family_restroom_rounded,
        'children',
      ),
      _PortalDestination(
        'Attendance',
        Icons.event_available_outlined,
        Icons.event_available_rounded,
        'attendance',
      ),
      _PortalDestination(
        'Updates',
        Icons.notifications_none_rounded,
        Icons.notifications_rounded,
        'announcements',
      ),
    ],
  };
}

class _PortalDestination {
  const _PortalDestination(
    this.label,
    this.icon,
    this.selectedIcon, [
    this.section,
  ]);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String? section;
}
