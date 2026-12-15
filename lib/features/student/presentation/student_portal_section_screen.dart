import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/grade_chip.dart';
import '../../../core/widgets/portal_card.dart';
import '../../../core/widgets/portal_skeleton.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/application/auth_controller.dart';
import '../../school/domain/grade_calculator.dart';
import '../../school/domain/school_models.dart';
import '../application/student_providers.dart';

class StudentPortalSectionScreen extends ConsumerStatefulWidget {
  const StudentPortalSectionScreen({required this.section, super.key});

  final String section;

  @override
  ConsumerState<StudentPortalSectionScreen> createState() =>
      _StudentPortalSectionScreenState();
}

class _StudentPortalSectionScreenState
    extends ConsumerState<StudentPortalSectionScreen> {
  String? _selectedTermId;
  bool _showSubjectTrends = false;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(studentProgressProvider);
    return progress.when(
      data: (data) => _buildSection(context, data),
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: PortalSkeleton(height: 220, borderRadius: AppRadius.lg),
        ),
      ),
      error: (error, stackTrace) => ErrorState(
        message: 'Could not load student records: $error',
        onRetry: () => ref.invalidate(studentProgressProvider),
      ),
    );
  }

  Widget _buildSection(BuildContext context, StudentProgress progress) {
    return switch (widget.section) {
      'grades' => _gradesSection(context, progress),
      'attendance' => _attendanceSection(context, progress),
      'schedule' => _scheduleSection(context, progress),
      'announcements' => _updatesSection(context, progress),
      _ => const EmptyState(
        title: 'Section not found',
        message: 'Choose one of the student sections in the navigation.',
      ),
    };
  }

  Widget _gradesSection(BuildContext context, StudentProgress progress) {
    final terms = progress.terms;
    if (terms.isEmpty) {
      return const EmptyState(
        icon: Icons.grade_outlined,
        title: 'No academic terms configured',
        message: 'Your grades will appear after your school adds a term.',
      );
    }
    final termId = terms.any((term) => term.id == _selectedTermId)
        ? _selectedTermId!
        : terms.last.id;
    final term = terms.firstWhere((item) => item.id == termId);
    final termAverage = progress.averageForTerm(termId);
    final subjectsWithGrades = progress.subjects
        .where(
          (subject) => progress.grades.any(
            (grade) => grade.subjectId == subject.id && grade.termId == termId,
          ),
        )
        .toList(growable: false);

    return _contentList(context, [
      SectionHeader(
        title: 'My grades',
        subtitle: 'Results by subject and academic term',
      ),
      const SizedBox(height: AppSpacing.md),
      SizedBox(
        width: 260,
        child: DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: termId,
          decoration: const InputDecoration(labelText: 'Academic term'),
          items: terms
              .map(
                (item) =>
                    DropdownMenuItem(value: item.id, child: Text(item.name)),
              )
              .toList(),
          onChanged: (value) => setState(() => _selectedTermId = value),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      PortalCard(
        child: Row(
          children: [
            ProgressRing(
              progress: (termAverage ?? 0) / 100,
              label: termAverage == null ? 'No grades' : 'Term average',
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${term.name} average',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    termAverage == null
                        ? 'No assessments have been recorded for this term.'
                        : 'Weighted average across recorded assessments',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (termAverage != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    StatusChip(
                      label:
                          'GPA ${GradeCalculator.gpaForPercentage(termAverage).toStringAsFixed(1)} / 4.0',
                      status: termAverage >= 70
                          ? PortalStatus.passing
                          : PortalStatus.attention,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      SectionHeader(
        title: 'Subject results',
        subtitle: '${subjectsWithGrades.length} subjects with recorded grades',
      ),
      const SizedBox(height: AppSpacing.xs),
      if (subjectsWithGrades.isEmpty)
        const EmptyState(
          icon: Icons.assignment_outlined,
          title: 'No grades for this term yet',
          message: 'Your teacher’s assessments will appear here when posted.',
        )
      else
        ...subjectsWithGrades.map((subject) {
          final subjectGrades =
              progress.grades
                  .where(
                    (grade) =>
                        grade.subjectId == subject.id && grade.termId == termId,
                  )
                  .toList(growable: false)
                ..sort(
                  (first, second) =>
                      second.recordedAt.compareTo(first.recordedAt),
                );
          final average = progress.averageForSubject(termId, subject.id);
          return Card(
            child: ExpansionTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(subject.name),
              subtitle: Text('${subjectGrades.length} assessments'),
              trailing: average == null ? null : GradeChip(score: average),
              children: subjectGrades
                  .map(
                    (grade) => ListTile(
                      dense: true,
                      title: Text(grade.assessmentType),
                      subtitle: Text(
                        DateFormat('MMM d, yyyy').format(grade.recordedAt),
                      ),
                      trailing: Text(
                        '${grade.score.toStringAsFixed(1)} / ${grade.maxScore.toStringAsFixed(1)}',
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          );
        }),
      const SizedBox(height: AppSpacing.lg),
      _trendChart(context, progress),
      const SizedBox(height: AppSpacing.lg),
      _goalTracker(context, progress),
      const SizedBox(height: AppSpacing.lg),
      _achievements(context, progress),
    ]);
  }

  Widget _trendChart(BuildContext context, StudentProgress progress) {
    final terms = progress.terms;
    final subjects = progress.subjects
        .where(
          (subject) =>
              progress.grades.any((grade) => grade.subjectId == subject.id),
        )
        .toList(growable: false);
    final colors = [
      Theme.of(context).colorScheme.primary,
      Theme.of(context).colorScheme.secondary,
      Theme.of(context).colorScheme.tertiary,
      Theme.of(context).colorScheme.error,
    ];
    final lines = <LineChartBarData>[];
    if (_showSubjectTrends) {
      for (
        var subjectIndex = 0;
        subjectIndex < subjects.length;
        subjectIndex++
      ) {
        final subject = subjects[subjectIndex];
        final spots = <FlSpot>[
          for (var termIndex = 0; termIndex < terms.length; termIndex++)
            if (progress.averageForSubject(terms[termIndex].id, subject.id)
                case final average?)
              FlSpot(termIndex.toDouble(), average),
        ];
        if (spots.isNotEmpty) {
          lines.add(_trendLine(spots, colors[subjectIndex % colors.length]));
        }
      }
    } else {
      final spots = <FlSpot>[
        for (var index = 0; index < terms.length; index++)
          if (progress.averageForTerm(terms[index].id) case final average?)
            FlSpot(index.toDouble(), average),
      ];
      if (spots.isNotEmpty) {
        lines.add(_trendLine(spots, Theme.of(context).colorScheme.primary));
      }
    }

    return PortalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Performance trends',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('Term average'),
                selected: !_showSubjectTrends,
                onSelected: (_) => setState(() => _showSubjectTrends = false),
              ),
              ChoiceChip(
                label: const Text('By subject'),
                selected: _showSubjectTrends,
                onSelected: (_) => setState(() => _showSubjectTrends = true),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (lines.isEmpty)
            const EmptyState(
              icon: Icons.show_chart_rounded,
              title: 'No trend data yet',
              message: 'A trend appears after grades are recorded.',
            )
          else
            Semantics(
              label: _showSubjectTrends
                  ? 'Performance trend chart by subject, grades across academic terms'
                  : 'Performance trend chart, term average across academic terms',
              child: SizedBox(
                height: 230,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (context, opacity, child) =>
                      Opacity(opacity: opacity, child: child),
                  child: LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: 100,
                      minX: 0,
                      maxX: math.max(terms.length - 1, 1).toDouble(),
                      gridData: const FlGridData(show: true),
                      borderData: FlBorderData(show: false),
                      lineBarsData: lines,
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 36,
                            interval: 25,
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 38,
                            interval: 1,
                            getTitlesWidget: (value, meta) {
                              final index = value.round();
                              if (index < 0 || index >= terms.length) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  terms[index].name,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (_showSubjectTrends && lines.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (var index = 0; index < subjects.length; index++)
                  _legendItem(
                    context,
                    subjects[index].name,
                    colors[index % colors.length],
                  ),
              ],
            ),
          ],
          if (terms.length < 2)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'More term records will build a longer trend.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  LineChartBarData _trendLine(List<FlSpot> spots, Color color) =>
      LineChartBarData(
        spots: spots,
        isCurved: true,
        color: color,
        barWidth: 3,
        dotData: const FlDotData(show: true),
      );

  Widget _legendItem(BuildContext context, String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 10, color: color),
      const SizedBox(width: AppSpacing.xxs),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );

  Widget _goalTracker(BuildContext context, StudentProgress progress) {
    return PortalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'My goals',
            subtitle: 'Track your average and attendance targets',
            action: IconButton(
              tooltip: 'Add goal',
              onPressed: () => _addGoal(context, progress),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ),
          if (progress.goals.isEmpty)
            const EmptyState(
              icon: Icons.flag_outlined,
              title: 'Set your first goal',
              message: 'Choose a target for your grades or attendance.',
            )
          else
            ...progress.goals.map((goal) {
              final current = progress.currentValueFor(goal.metric);
              final complete = current != null && current >= goal.target;
              final fraction = current == null
                  ? 0.0
                  : (current / goal.target).clamp(0.0, 1.0).toDouble();
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  complete ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                  color: complete
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                title: Text(goal.title),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.xs),
                    LinearProgressIndicator(value: fraction),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      current == null
                          ? 'Waiting for records · target ${goal.target.toStringAsFixed(0)}%'
                          : '${current.toStringAsFixed(1)}% of ${goal.target.toStringAsFixed(0)}% target',
                    ),
                  ],
                ),
                trailing: IconButton(
                  tooltip: 'Remove goal',
                  onPressed: () => _removeGoal(context, goal),
                  icon: const Icon(Icons.delete_outline),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _achievements(BuildContext context, StudentProgress progress) {
    final average = progress.terms.isEmpty
        ? null
        : progress.averageForTerm(progress.terms.last.id);
    final attendanceRate = progress.attendanceRate;
    final achievements = [
      (
        title: 'Strong scholar',
        detail: 'Earn a term average of 90% or higher',
        earned: average != null && average >= 90,
        icon: Icons.workspace_premium_outlined,
      ),
      (
        title: 'Attendance champion',
        detail: 'Maintain at least 95% attendance',
        earned: attendanceRate != null && attendanceRate >= .95,
        icon: Icons.event_available_outlined,
      ),
      (
        title: 'Positive progress',
        detail: 'Receive a teacher remark',
        earned: progress.remarks.isNotEmpty,
        icon: Icons.thumb_up_alt_outlined,
      ),
    ];
    return PortalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Achievements', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          ...achievements.map(
            (achievement) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: achievement.earned
                    ? Theme.of(context).colorScheme.primaryContainer
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Icon(
                  achievement.icon,
                  color: achievement.earned
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              title: Text(achievement.title),
              subtitle: Text(achievement.detail),
              trailing: Icon(
                achievement.earned
                    ? Icons.check_circle_rounded
                    : Icons.lock_outline_rounded,
                color: achievement.earned
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _attendanceSection(BuildContext context, StudentProgress progress) {
    final eligibleRecords = progress.attendance
        .where((record) => record.status != AttendanceStatus.excused)
        .length;
    final attendedRecords = progress.attendance
        .where(
          (record) =>
              record.status == AttendanceStatus.present ||
              record.status == AttendanceStatus.late,
        )
        .length;
    final percentage = progress.attendanceRate;

    return _contentList(context, [
      const SectionHeader(
        title: 'My attendance',
        subtitle: 'Your recorded attendance history',
      ),
      const SizedBox(height: AppSpacing.md),
      PortalCard(
        child: Row(
          children: [
            ProgressRing(
              progress: percentage ?? 0,
              label: percentage == null ? 'No records' : 'Attendance',
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    percentage == null
                        ? 'No attendance recorded'
                        : 'Attendance rate',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    percentage == null
                        ? 'Your attendance percentage will appear when records are added.'
                        : '$attendedRecords of $eligibleRecords eligible records attended',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      const SectionHeader(title: 'Attendance record'),
      const SizedBox(height: AppSpacing.xs),
      if (progress.recentAttendance.isEmpty)
        const EmptyState(
          icon: Icons.event_busy_outlined,
          title: 'No attendance records yet',
          message: 'Your daily attendance will appear here.',
        )
      else
        ...progress.recentAttendance.map(
          (record) => Card(
            child: ListTile(
              leading: Icon(_attendanceIcon(record.status)),
              title: Text(DateFormat('EEEE, MMM d, yyyy').format(record.date)),
              trailing: StatusChip(
                label: _attendanceLabel(record.status),
                status: switch (record.status) {
                  AttendanceStatus.present ||
                  AttendanceStatus.late => PortalStatus.passing,
                  AttendanceStatus.absent => PortalStatus.atRisk,
                  AttendanceStatus.excused => PortalStatus.neutral,
                },
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _scheduleSection(BuildContext context, StudentProgress progress) {
    final events = progress.upcomingEvents;
    final classes = events
        .where((event) => event.type == StudentEventType.classSession)
        .toList(growable: false);
    final assessments = events
        .where((event) => event.type != StudentEventType.classSession)
        .toList(growable: false);

    return _contentList(context, [
      const SectionHeader(
        title: 'Class schedule',
        subtitle: 'Upcoming lessons, exams, and deadlines',
      ),
      const SizedBox(height: AppSpacing.lg),
      const SectionHeader(title: 'Upcoming lessons'),
      const SizedBox(height: AppSpacing.xs),
      if (classes.isEmpty)
        const EmptyState(
          icon: Icons.calendar_month_outlined,
          title: 'No lessons scheduled',
          message: 'Your class timetable will appear here.',
        )
      else
        ...classes.map((event) => _eventTile(context, progress, event)),
      const SizedBox(height: AppSpacing.lg),
      const SectionHeader(title: 'Exams and deadlines'),
      const SizedBox(height: AppSpacing.xs),
      if (assessments.isEmpty)
        const EmptyState(
          icon: Icons.assignment_outlined,
          title: 'No upcoming assessments',
          message: 'New exams and due dates will be shown here.',
        )
      else
        ...assessments.map((event) => _eventTile(context, progress, event)),
    ]);
  }

  Widget _eventTile(
    BuildContext context,
    StudentProgress progress,
    StudentEvent event,
  ) {
    final subject = progress.subjects
        .where((item) => item.id == event.subjectId)
        .firstOrNull;
    final label = switch (event.type) {
      StudentEventType.classSession => 'Class',
      StudentEventType.exam => 'Exam',
      StudentEventType.deadline => 'Deadline',
    };
    final icon = switch (event.type) {
      StudentEventType.classSession => Icons.menu_book_outlined,
      StudentEventType.exam => Icons.fact_check_outlined,
      StudentEventType.deadline => Icons.assignment_late_outlined,
    };
    final date = DateFormat('EEE, MMM d · h:mm a').format(event.startsAt);
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(event.title),
        subtitle: Text(
          [
            if (subject != null) subject.name,
            date,
            if (event.location.isNotEmpty) event.location,
          ].join(' · '),
        ),
        trailing: StatusChip(
          label: label,
          status: event.type == StudentEventType.deadline
              ? PortalStatus.attention
              : PortalStatus.neutral,
        ),
      ),
    );
  }

  Widget _updatesSection(BuildContext context, StudentProgress progress) {
    return _contentList(context, [
      const SectionHeader(
        title: 'Announcements and remarks',
        subtitle: 'Updates and feedback from your school',
      ),
      const SizedBox(height: AppSpacing.lg),
      const SectionHeader(title: 'Announcements'),
      const SizedBox(height: AppSpacing.xs),
      if (progress.recentAnnouncements.isEmpty)
        const EmptyState(
          icon: Icons.campaign_outlined,
          title: 'No announcements yet',
          message: 'School and class updates will appear here.',
        )
      else
        ...progress.recentAnnouncements.map(
          (announcement) => Card(
            child: ListTile(
              leading: const Icon(Icons.campaign_outlined),
              title: Text(announcement.title),
              subtitle: Text(announcement.body),
              isThreeLine: true,
              trailing: Text(
                DateFormat('MMM d').format(announcement.createdAt),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ),
        ),
      const SizedBox(height: AppSpacing.lg),
      const SectionHeader(title: 'Teacher remarks'),
      const SizedBox(height: AppSpacing.xs),
      if (progress.recentRemarks.isEmpty)
        const EmptyState(
          icon: Icons.chat_bubble_outline,
          title: 'No teacher remarks yet',
          message: 'Feedback from your teachers will appear here.',
        )
      else
        ...progress.recentRemarks.map(
          (remark) => Card(
            child: ListTile(
              leading: Icon(
                remark.type == 'behavior'
                    ? Icons.emoji_people_outlined
                    : Icons.school_outlined,
              ),
              title: Text(remark.content),
              subtitle: Text(
                '${remark.type == 'behavior' ? 'Behavior' : 'Academic'} · ${DateFormat('MMM d, yyyy').format(remark.createdAt)}',
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _contentList(BuildContext context, List<Widget> children) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1000),
      child: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: children,
        ),
      ),
    ),
  );

  Future<void> _refresh(BuildContext context) async {
    await HapticFeedback.mediumImpact();
    try {
      ref.invalidate(studentProgressProvider);
      await ref.read(studentProgressProvider.future);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh student records: $error')),
      );
    }
  }

  IconData _attendanceIcon(AttendanceStatus status) => switch (status) {
    AttendanceStatus.present => Icons.check_circle_outline_rounded,
    AttendanceStatus.absent => Icons.cancel_outlined,
    AttendanceStatus.late => Icons.schedule_rounded,
    AttendanceStatus.excused => Icons.event_busy_outlined,
  };

  String _attendanceLabel(AttendanceStatus status) => switch (status) {
    AttendanceStatus.present => 'Present',
    AttendanceStatus.absent => 'Absent',
    AttendanceStatus.late => 'Late',
    AttendanceStatus.excused => 'Excused',
  };

  Future<void> _addGoal(BuildContext context, StudentProgress progress) async {
    final draft = await showDialog<_GoalDraft>(
      context: context,
      builder: (context) => const _GoalDialog(),
    );
    if (draft == null) return;

    final goal = StudentGoal(
      id: 'goal-${progress.studentId}-${DateTime.now().microsecondsSinceEpoch}',
      studentId: progress.studentId,
      title: draft.title,
      metric: draft.metric,
      target: draft.target,
      createdAt: DateTime.now(),
    );
    try {
      await ref.read(schoolRepositoryProvider).saveStudentGoal(goal);
      ref.invalidate(studentProgressProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Goal added.')));
      }
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save goal: $error')));
    }
  }

  Future<void> _removeGoal(BuildContext context, StudentGoal goal) async {
    try {
      await ref.read(schoolRepositoryProvider).deleteStudentGoal(goal.id);
      ref.invalidate(studentProgressProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Goal removed.')));
      }
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not remove goal: $error')));
    }
  }
}

class _GoalDraft {
  const _GoalDraft({
    required this.title,
    required this.metric,
    required this.target,
  });

  final String title;
  final StudentGoalMetric metric;
  final double target;
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog();

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController(text: '90');
  StudentGoalMetric _metric = StudentGoalMetric.termAverage;

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add a goal'),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _titleController,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Goal'),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a goal title.'
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<StudentGoalMetric>(
            initialValue: _metric,
            decoration: const InputDecoration(labelText: 'Track'),
            items: const [
              DropdownMenuItem(
                value: StudentGoalMetric.termAverage,
                child: Text('Term average'),
              ),
              DropdownMenuItem(
                value: StudentGoalMetric.attendance,
                child: Text('Attendance'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _metric = value);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _targetController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Target percentage',
              suffixText: '%',
            ),
            validator: (value) {
              final target = double.tryParse(value ?? '');
              if (target == null ||
                  !target.isFinite ||
                  target <= 0 ||
                  target > 100) {
                return 'Enter a target greater than 0 and up to 100.';
              }
              return null;
            },
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Add goal')),
    ],
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _GoalDraft(
        title: _titleController.text.trim(),
        metric: _metric,
        target: double.parse(_targetController.text),
      ),
    );
  }
}
