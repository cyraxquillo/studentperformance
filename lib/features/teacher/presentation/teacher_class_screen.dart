import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../application/teacher_providers.dart';
import 'teacher_announcements_tab.dart';
import 'teacher_attendance_tab.dart';
import 'teacher_grades_tab.dart';
import 'teacher_performance_tab.dart';
import 'teacher_remarks_tab.dart';

class TeacherClassScreen extends ConsumerWidget {
  const TeacherClassScreen({required this.classId, super.key});

  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(teacherClassDetailsProvider(classId));
    return details.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => ErrorState(
        message: 'Could not open this class: $error',
        onRetry: () => ref.invalidate(teacherClassDetailsProvider(classId)),
      ),
      data: (data) => DefaultTabController(
        length: 5,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${data.schoolClass.name} — ${data.schoolClass.section}',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${data.schoolClass.academicYear} · ${data.students.length} students · ${data.assignedSubjects.length} assigned subjects',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const TabBar(
                  isScrollable: true,
                  tabs: [
                    Tab(text: 'Grades'),
                    Tab(text: 'Attendance'),
                    Tab(text: 'Remarks'),
                    Tab(text: 'Performance'),
                    Tab(text: 'Announcements'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      TeacherGradesTab(details: data),
                      TeacherAttendanceTab(details: data),
                      TeacherRemarksTab(details: data),
                      TeacherPerformanceTab(details: data),
                      TeacherAnnouncementsTab(details: data),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TeacherEmptyList extends StatelessWidget {
  const TeacherEmptyList({
    required this.title,
    required this.message,
    super.key,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: Icons.school_outlined, title: title, message: message);
}
