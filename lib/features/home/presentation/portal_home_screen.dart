import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/portal_card.dart';
import '../../../core/widgets/portal_skeleton.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../application/smart_insights.dart';
import '../application/dashboard_summary.dart';

class PortalHomeScreen extends ConsumerWidget {
  const PortalHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider).value;
    if (user == null) return const SizedBox.shrink();

    final summary = ref.watch(dashboardSummaryProvider);
    return summary.when(
      data: (data) => _dashboard(context, ref, user, data),
      loading: _loadingDashboard,
      error: (error, stackTrace) => ErrorState(
        message: 'Could not load dashboard data: $error',
        onRetry: () => ref.invalidate(dashboardSummaryProvider),
      ),
    );
  }

  Widget _dashboard(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
    DashboardSummary summary,
  ) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: RefreshIndicator(
          onRefresh: () => _refresh(context, ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(
                'Good day, ${user.displayName}',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${user.role.label} · Today at a glance',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PortalCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(
                        _roleIcon(user.role),
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _welcomeTitle(user.role),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Your personalized school workspace is ready.',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(
                title: 'At a glance',
                subtitle: 'A quick view of your school activity',
              ),
              const SizedBox(height: AppSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 680
                      ? 3
                      : constraints.maxWidth > 440
                      ? 2
                      : 1;
                  return GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisSpacing: AppSpacing.md,
                    childAspectRatio: columns == 1
                        ? 2.1
                        : columns == 3
                        ? 1.12
                        : 1.0,
                    children: [
                      StatTile(
                        label: _primaryMetricLabel(user.role),
                        value: summary.primaryValue,
                        icon: Icons.auto_graph_rounded,
                        caption: summary.primaryCaption,
                      ),
                      StatTile(
                        label: 'Attendance',
                        value: summary.attendanceValue,
                        icon: Icons.event_available_rounded,
                        caption: summary.attendanceCaption,
                        accent: theme.colorScheme.secondary,
                      ),
                      StatTile(
                        label: 'Updates',
                        value: summary.updatesValue,
                        icon: Icons.notifications_none_rounded,
                        caption: summary.updatesCaption,
                      ),
                    ],
                  );
                },
              ),
              if (summary.insights.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _insightsSection(context, summary.insights),
              ],
              if (summary.attendanceProgress != null) ...[
                const SizedBox(height: AppSpacing.lg),
                PortalCard(
                  child: Row(
                    children: [
                      ProgressRing(
                        progress: summary.attendanceProgress!,
                        label: 'Attendance',
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Showing up matters',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Your attendance rate is based on recorded present, late, and absent days.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _insightsSection(BuildContext context, List<SmartInsight> insights) {
    final theme = Theme.of(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Smart insights',
          subtitle: 'Helpful patterns from your school records',
        ),
        const SizedBox(height: AppSpacing.xs),
        for (var index = 0; index < insights.length; index++)
          _insightCard(context, insights[index], index, reducedMotion, theme),
      ],
    );
  }

  Widget _insightCard(
    BuildContext context,
    SmartInsight insight,
    int index,
    bool reducedMotion,
    ThemeData theme,
  ) {
    final color = switch (insight.kind) {
      InsightKind.positive => theme.colorScheme.primary,
      InsightKind.attention => theme.colorScheme.error,
      InsightKind.neutral => theme.colorScheme.secondary,
    };
    final card = Card(
      key: ValueKey(insight.title),
      child: ListTile(
        leading: Icon(
          switch (insight.kind) {
            InsightKind.positive => Icons.trending_up_rounded,
            InsightKind.attention => Icons.lightbulb_outline_rounded,
            InsightKind.neutral => Icons.auto_graph_rounded,
          },
          color: color,
          semanticLabel: insight.kind.name,
        ),
        title: Text(insight.title),
        subtitle: Text(insight.message),
      ),
    );
    if (reducedMotion) return card;
    return card
        .animate(delay: Duration(milliseconds: index * 70))
        .fadeIn(duration: const Duration(milliseconds: 260))
        .slideY(
          begin: .08,
          end: 0,
          duration: const Duration(milliseconds: 260),
        );
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    await HapticFeedback.mediumImpact();
    try {
      ref.invalidate(dashboardSummaryProvider);
      await ref.read(dashboardSummaryProvider.future);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh dashboard: $error')),
      );
    }
  }

  Widget _loadingDashboard() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1000),
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const PortalSkeleton(width: 260, height: 34),
          const SizedBox(height: AppSpacing.sm),
          const PortalSkeleton(width: 190),
          const SizedBox(height: AppSpacing.xl),
          const PortalSkeleton(height: 110, borderRadius: AppRadius.lg),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 680
                  ? 3
                  : constraints.maxWidth > 440
                  ? 2
                  : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.md,
                childAspectRatio: columns == 1 ? 2.1 : 1.0,
                children: List.generate(
                  3,
                  (_) => const PortalSkeleton(
                    height: 160,
                    borderRadius: AppRadius.lg,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );

  IconData _roleIcon(UserRole role) => switch (role) {
    UserRole.admin => Icons.admin_panel_settings_rounded,
    UserRole.teacher => Icons.cast_for_education_rounded,
    UserRole.student => Icons.school_rounded,
    UserRole.parent => Icons.family_restroom_rounded,
  };

  String _welcomeTitle(UserRole role) => switch (role) {
    UserRole.admin => 'School overview',
    UserRole.teacher => 'Your teaching day',
    UserRole.student => 'Keep up your momentum',
    UserRole.parent => 'Your child’s progress',
  };

  String _primaryMetricLabel(UserRole role) => switch (role) {
    UserRole.admin => 'Students',
    UserRole.teacher => 'Classes',
    UserRole.student => 'Average',
    UserRole.parent => 'Child average',
  };
}
