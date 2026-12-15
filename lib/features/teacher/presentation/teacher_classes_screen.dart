import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../school/domain/school_models.dart';
import '../application/teacher_providers.dart';

class TeacherClassesScreen extends ConsumerWidget {
  const TeacherClassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classes = ref.watch(teacherClassesProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: classes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorState(
            message: 'Could not load your classes: $error',
            onRetry: () => ref.invalidate(teacherClassesProvider),
          ),
          data: (items) => items.isEmpty
              ? const EmptyState(
                  icon: Icons.class_outlined,
                  title: 'No classes assigned',
                  message: 'Ask your school administrator to assign a class and subject.',
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SectionHeader(
                      title: 'My classes',
                      subtitle: 'Open a class to manage grades and attendance',
                    ),
                    const SizedBox(height: 16),
                    ...items.map(
                      (schoolClass) => _TeacherClassCard(
                        schoolClass: schoolClass,
                        onTap: () => context.go(
                          '/dashboard/teacher/section/classes/${schoolClass.id}',
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _TeacherClassCard extends StatelessWidget {
  const _TeacherClassCard({required this.schoolClass, required this.onTap});

  final SchoolClass schoolClass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      minVerticalPadding: 14,
      leading: const CircleAvatar(
        child: Icon(Icons.cast_for_education_rounded),
      ),
      title: Text('${schoolClass.name} — ${schoolClass.section}'),
      subtitle: Text(
        '${schoolClass.academicYear} · ${schoolClass.studentIds.length} students · ${schoolClass.subjectIds.length} subjects',
      ),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
      onTap: onTap,
    ),
  );
}
