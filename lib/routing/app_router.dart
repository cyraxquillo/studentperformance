import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/home/presentation/portal_navigation_shell.dart';
import '../features/home/presentation/portal_home_screen.dart';
import '../features/home/presentation/portal_section_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/teacher/presentation/teacher_class_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authUserProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final path = state.uri.path;
      if (auth.isLoading) return null;

      final user = auth.value;
      if (user == null) {
        return path == '/login' ? null : '/login';
      }
      if (path == '/login' || path == '/') {
        return user.role.routePath;
      }
      if (path.startsWith('/dashboard')) {
        final rolePath = user.role.routePath;
        if (path != rolePath && !path.startsWith('$rolePath/')) {
          return rolePath;
        }
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (context, state) => '/login'),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => PortalNavigationShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard/:role',
            name: 'dashboard',
            builder: (context, state) => const PortalHomeScreen(),
          ),
          GoRoute(
            path: '/dashboard/:role/notifications',
            builder: (context, state) => const NotificationsScreen(),
          ),
          GoRoute(
            path: '/dashboard/:role/onboarding',
            builder: (context, state) => const OnboardingScreen(),
          ),
          GoRoute(
            path: '/dashboard/:role/section/classes/:classId',
            builder: (context, state) => TeacherClassScreen(
              classId: state.pathParameters['classId'] ?? '',
            ),
          ),
          GoRoute(
            path: '/dashboard/:role/section/:section',
            builder: (context, state) => PortalSectionScreen(
              section: state.pathParameters['section'] ?? '',
            ),
          ),
          GoRoute(
            path: '/dashboard/:role/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/dashboard/:role/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
});
