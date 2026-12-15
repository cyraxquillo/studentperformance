import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/grade_chip.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../application/admin_providers.dart';

class AdminInsightsPanel extends ConsumerWidget {
  const AdminInsightsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(adminOverviewProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: overview.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorState(
            message: 'Could not load school insights: $error',
            onRetry: () => ref.invalidate(adminOverviewProvider),
          ),
          data: (data) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SectionHeader(
                title: 'School insights',
                subtitle: 'A school-wide view of grades and attendance',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.go('/dashboard/admin/section/announcements'),
                    icon: const Icon(Icons.campaign_outlined),
                    label: const Text('Announcements'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.go('/dashboard/admin/section/reports'),
                    icon: const Icon(Icons.assessment_outlined),
                    label: const Text('Reports'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = math.min(320.0, constraints.maxWidth);
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: tileWidth,
                        height: 150,
                        child: StatTile(
                          label: 'Active students',
                          value: '${data.studentCount}',
                          icon: Icons.school_outlined,
                          caption: 'Across ${data.classes.length} classes',
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        height: 150,
                        child: StatTile(
                          label: 'Average grade',
                          value: data.averageGrade == null
                              ? '—'
                              : '${data.averageGrade!.toStringAsFixed(1)}%',
                          icon: Icons.insights_outlined,
                          caption: 'Based on recorded assessments',
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        height: 150,
                        child: StatTile(
                          label: 'Attendance rate',
                          value: data.attendanceRate == null
                              ? '—'
                              : '${(data.attendanceRate! * 100).toStringAsFixed(1)}%',
                          icon: Icons.event_available_outlined,
                          caption: 'Excused absences excluded',
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              _PerformanceList(
                title: 'Top performers',
                students: data.topPerformers,
                emptyMessage: 'Grade records will appear here once entered.',
              ),
              const SizedBox(height: 16),
              _PerformanceList(
                title: 'Students needing support',
                students: data.atRiskStudents,
                emptyMessage: 'No students currently meet the at-risk thresholds (below 70% average or 80% attendance).',
                showAttendance: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerformanceList extends StatelessWidget {
  const _PerformanceList({
    required this.title,
    required this.students,
    required this.emptyMessage,
    this.showAttendance = false,
  });

  final String title;
  final List<StudentPerformance> students;
  final String emptyMessage;
  final bool showAttendance;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (students.isEmpty)
            EmptyState(
              icon: showAttendance
                  ? Icons.volunteer_activism_outlined
                  : Icons.emoji_events_outlined,
              title: showAttendance ? 'No students flagged' : 'No grades yet',
              message: emptyMessage,
            )
          else
            ...students.map(
              (student) => _StudentPerformanceTile(
                student: student,
                showAttendance: showAttendance,
              ),
            ),
        ],
      ),
    ),
  );
}

class _StudentPerformanceTile extends StatelessWidget {
  const _StudentPerformanceTile({
    required this.student,
    required this.showAttendance,
  });

  final StudentPerformance student;
  final bool showAttendance;

  @override
  Widget build(BuildContext context) {
    final grade = student.averageGrade;
    final attendanceRate = student.attendanceRate;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        child: Text(
          student.user.displayName.isEmpty
              ? '?'
              : student.user.displayName[0].toUpperCase(),
        ),
      ),
      title: Text(student.user.displayName),
      subtitle: Text(student.user.email),
      trailing: Wrap(
        spacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (grade != null)
            GradeChip(score: grade, label: '${grade.toStringAsFixed(0)}%'),
          if (showAttendance && attendanceRate != null)
            ProgressRing(
              progress: attendanceRate,
              label: 'Att.',
              size: 56,
              strokeWidth: 5,
            ),
        ],
      ),
    );
  }
}
