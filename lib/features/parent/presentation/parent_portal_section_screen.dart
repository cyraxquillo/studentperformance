import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/grade_chip.dart';
import '../../../core/widgets/portal_card.dart';
import '../../../core/widgets/portal_skeleton.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/status_chip.dart';
import '../../school/domain/grade_calculator.dart';
import '../../school/domain/school_models.dart';
import '../application/parent_providers.dart';
import '../application/parent_report_export.dart';

class ParentPortalSectionScreen extends ConsumerStatefulWidget {
  const ParentPortalSectionScreen({required this.section, super.key});

  final String section;

  @override
  ConsumerState<ParentPortalSectionScreen> createState() =>
      _ParentPortalSectionScreenState();
}

class _ParentPortalSectionScreenState
    extends ConsumerState<ParentPortalSectionScreen> {
  String? _selectedChildId;
  bool _sharing = false;

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(parentProgressProvider);
    return overview.when(
      data: (data) {
        if (data.children.isEmpty) {
          return const EmptyState(
            icon: Icons.family_restroom_outlined,
            title: 'No children linked',
            message: 'Ask your school administrator to link a student to your parent account.',
          );
        }
        final childId =
            data.children.any((child) => child.id == _selectedChildId)
            ? _selectedChildId!
            : data.children.first.id;
        final child = data.child(childId);
        if (child == null) {
          return const ErrorState(
            message: 'The selected child could not be loaded.',
          );
        }
        return _buildSection(context, data, child);
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: PortalSkeleton(height: 220, borderRadius: AppRadius.lg),
        ),
      ),
      error: (error, stackTrace) => ErrorState(
        message: 'Could not load child records: $error',
        onRetry: () => ref.invalidate(parentProgressProvider),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    ParentProgress overview,
    ParentChildProgress child,
  ) {
    final title = switch (widget.section) {
      'attendance' => 'Attendance',
      'announcements' => 'Announcements and remarks',
      _ => 'Child progress',
    };
    final contents = switch (widget.section) {
      'attendance' => _attendanceContents(context, child),
      'announcements' => _updatesContents(context, child),
      _ => _childrenContents(context, child),
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: ListView(
            key: ValueKey(widget.section),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              SectionHeader(
                title: title,
                subtitle:
                    'Following ${child.child.displayName}’s school progress',
              ),
              const SizedBox(height: AppSpacing.md),
              _childSwitcher(overview, child),
              const SizedBox(height: AppSpacing.md),
              ...contents,
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refresh(BuildContext context) async {
    await HapticFeedback.mediumImpact();
    try {
      ref.invalidate(parentProgressProvider);
      await ref.read(parentProgressProvider.future);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh child records: $error')),
      );
    }
  }

  Widget _childSwitcher(
    ParentProgress overview,
    ParentChildProgress selectedChild,
  ) => PortalCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    child: DropdownButtonFormField<String>(
      key: ValueKey(selectedChild.child.id),
      initialValue: selectedChild.child.id,
      decoration: const InputDecoration(
        labelText: 'Child',
        border: InputBorder.none,
        prefixIcon: Icon(Icons.family_restroom_outlined),
      ),
      items: overview.children
          .map(
            (child) => DropdownMenuItem(
              value: child.id,
              child: Text(child.displayName),
            ),
          )
          .toList(growable: false),
      onChanged: (value) {
        if (value != null) setState(() => _selectedChildId = value);
      },
    ),
  );

  List<Widget> _childrenContents(
    BuildContext context,
    ParentChildProgress child,
  ) => [
    _summaryTiles(context, child),
    const SizedBox(height: AppSpacing.lg),
    _alertsSection(context, child),
    const SizedBox(height: AppSpacing.lg),
    _gradesSection(context, child),
    const SizedBox(height: AppSpacing.lg),
    _remarksSection(context, child),
    const SizedBox(height: AppSpacing.lg),
    _announcementsSection(context, child),
  ];

  Widget _summaryTiles(BuildContext context, ParentChildProgress child) {
    final latestTerm = child.terms.isEmpty ? null : child.terms.last;
    final average = latestTerm == null
        ? null
        : child.averageForTerm(latestTerm.id);
    final attendanceRate = child.attendanceRate;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 500 ? 2 : 1;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: columns == 1 ? 2.2 : 1.65,
          children: [
            StatTile(
              label: latestTerm == null
                  ? 'Current average'
                  : '${latestTerm.name} average',
              value: average == null ? '—' : '${average.toStringAsFixed(1)}%',
              icon: Icons.grade_outlined,
              caption: average == null
                  ? 'No grades recorded yet'
                  : 'GPA ${_gpaLabel(average)} / 4.0',
            ),
            StatTile(
              label: 'Attendance',
              value: attendanceRate == null
                  ? '—'
                  : '${(attendanceRate * 100).round()}%',
              icon: Icons.event_available_outlined,
              accent: Theme.of(context).colorScheme.secondary,
              caption: attendanceRate == null
                  ? 'No attendance records yet'
                  : '${child.attendance.length} recorded days',
            ),
          ],
        );
      },
    );
  }

  Widget _alertsSection(BuildContext context, ParentChildProgress child) {
    final alerts = child.alerts;
    return PortalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Alerts',
            subtitle: 'Items that may need your attention',
          ),
          if (alerts.isEmpty)
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.check_circle_outline_rounded),
              title: Text('No current alerts'),
              subtitle: Text('No low grades or absences are recorded.'),
            )
          else
            ...alerts.map(
              (alert) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  alert.isUrgent
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline_rounded,
                  color: alert.isUrgent
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.primary,
                ),
                title: Text(alert.title),
                subtitle: Text(alert.message),
              ),
            ),
        ],
      ),
    );
  }

  Widget _gradesSection(BuildContext context, ParentChildProgress child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Grades by term',
          subtitle: 'Weighted averages and assessment results',
        ),
        const SizedBox(height: AppSpacing.xs),
        if (child.terms.isEmpty)
          const EmptyState(
            icon: Icons.grade_outlined,
            title: 'No academic terms configured',
            message: 'Grades will appear after your school adds a term.',
          )
        else
          ...child.terms.map((term) {
            final termAverage = child.averageForTerm(term.id);
            final termGrades =
                child.grades
                    .where((grade) => grade.termId == term.id)
                    .toList(growable: false)
                  ..sort(
                    (first, second) =>
                        second.recordedAt.compareTo(first.recordedAt),
                  );
            final subjects = child.subjects
                .where(
                  (subject) =>
                      termGrades.any((grade) => grade.subjectId == subject.id),
                )
                .toList(growable: false);
            return Card(
              child: ExpansionTile(
                initiallyExpanded: term.id == child.terms.last.id,
                title: Text(term.name),
                subtitle: Text(
                  termAverage == null
                      ? 'No grades recorded'
                      : 'Average ${termAverage.toStringAsFixed(1)}% · GPA ${_gpaLabel(termAverage)}',
                ),
                trailing: termAverage == null
                    ? null
                    : GradeChip(
                        score: termAverage,
                        label: '${termAverage.toStringAsFixed(1)}%',
                      ),
                children: [
                  if (termGrades.isEmpty)
                    const ListTile(
                      title: Text('No assessments recorded for this term.'),
                    )
                  else
                    ...subjects.map((subject) {
                      final subjectAverage = child.averageForSubject(
                        term.id,
                        subject.id,
                      );
                      final subjectGrades = termGrades
                          .where((grade) => grade.subjectId == subject.id)
                          .toList(growable: false);
                      return ExpansionTile(
                        title: Text(subject.name),
                        subtitle: Text('${subjectGrades.length} assessments'),
                        trailing: subjectAverage == null
                            ? null
                            : GradeChip(score: subjectAverage),
                        children: subjectGrades
                            .map(
                              (grade) => ListTile(
                                dense: true,
                                title: Text(grade.assessmentType),
                                subtitle: Text(
                                  DateFormat('MMM d, yyyy')
                                      .format(grade.recordedAt),
                                ),
                                trailing: Text(
                                  '${grade.score.toStringAsFixed(1)} / ${grade.maxScore.toStringAsFixed(1)}',
                                ),
                              ),
                            )
                            .toList(growable: false),
                      );
                    }),
                ],
              ),
            );
          }),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _sharing ? null : () => _shareReport(context, child),
            icon: _sharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              _sharing
                  ? 'Preparing report…'
                  : 'Share / print report card (PDF)',
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _attendanceContents(
    BuildContext context,
    ParentChildProgress child,
  ) {
    final eligibleRecords = child.attendance
        .where((record) => record.status != AttendanceStatus.excused)
        .length;
    final attendedRecords = child.attendance
        .where(
          (record) =>
              record.status == AttendanceStatus.present ||
              record.status == AttendanceStatus.late,
        )
        .length;
    final percentage = child.attendanceRate;
    return [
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
                        : '${(percentage * 100).toStringAsFixed(1)}% attendance',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    percentage == null
                        ? 'Attendance will be summarized here when records are available.'
                        : '$attendedRecords of $eligibleRecords eligible days attended',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      const SectionHeader(title: 'Attendance history'),
      const SizedBox(height: AppSpacing.xs),
      if (child.recentAttendance.isEmpty)
        const EmptyState(
          icon: Icons.event_busy_outlined,
          title: 'No attendance records yet',
          message: 'Daily attendance records will appear here.',
        )
      else
        ...child.recentAttendance.map(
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
    ];
  }

  List<Widget> _updatesContents(
    BuildContext context,
    ParentChildProgress child,
  ) => [
    _alertsSection(context, child),
    const SizedBox(height: AppSpacing.lg),
    _announcementsSection(context, child),
    const SizedBox(height: AppSpacing.lg),
    _remarksSection(context, child),
  ];

  Widget _announcementsSection(
    BuildContext context,
    ParentChildProgress child,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SectionHeader(title: 'Announcements'),
      const SizedBox(height: AppSpacing.xs),
      if (child.recentAnnouncements.isEmpty)
        const EmptyState(
          icon: Icons.campaign_outlined,
          title: 'No announcements yet',
          message: 'School and class updates will appear here.',
        )
      else
        ...child.recentAnnouncements.map(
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
    ],
  );

  Widget _remarksSection(
    BuildContext context,
    ParentChildProgress child,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SectionHeader(title: 'Teacher remarks'),
      const SizedBox(height: AppSpacing.xs),
      if (child.recentRemarks.isEmpty)
        const EmptyState(
          icon: Icons.chat_bubble_outline,
          title: 'No teacher remarks yet',
          message: 'Teacher feedback will appear here.',
        )
      else
        ...child.recentRemarks.map(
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
    ],
  );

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

  String _gpaLabel(double average) =>
      GradeCalculator.gpaForPercentage(average).toStringAsFixed(1);

  Future<void> _shareReport(
    BuildContext context,
    ParentChildProgress child,
  ) async {
    setState(() => _sharing = true);
    try {
      final bytes = await ParentReportExport.toPdf(
        child: child.child,
        terms: child.terms,
        subjects: child.subjects,
        grades: child.grades,
        attendance: child.attendance,
        remarks: child.remarks,
      );
      final safeName = child.child.displayName
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      final fileName =
          '${safeName.isEmpty ? 'student' : safeName}-report-card.pdf';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(bytes, mimeType: 'application/pdf', name: fileName),
          ],
          subject: '${child.child.displayName} - report card',
          fileNameOverrides: [fileName],
        ),
      );
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share report card: $error')),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }
}
