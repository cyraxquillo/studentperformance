import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../admin/presentation/admin_console_screen.dart';
import '../../parent/presentation/parent_portal_section_screen.dart';
import '../../student/presentation/student_portal_section_screen.dart';
import '../../teacher/presentation/teacher_classes_screen.dart';

class PortalSectionScreen extends ConsumerWidget {
  const PortalSectionScreen({required this.section, super.key});

  final String section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider).value;
    if (user == null) return const SizedBox.shrink();
    if (user.role == UserRole.admin) {
      return AdminConsoleScreen(section: section);
    }
    if (user.role == UserRole.parent) {
      return ParentPortalSectionScreen(section: section);
    }
    if (user.role == UserRole.student) {
      return StudentPortalSectionScreen(
        key: ValueKey(section),
        section: section,
      );
    }
    if (user.role == UserRole.teacher && section == 'classes') {
      return const TeacherClassesScreen();
    }
    final content = _content(user.role, section);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: content.title,
                subtitle: '${user.role.label} workspace',
              ),
              const Expanded(
                child: EmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: 'This section is ready for your school data',
                  message: 'The navigation is in place. Role-specific tools and records will be added in the next feature phases.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _SectionContent _content(UserRole role, String section) {
    final title = switch ((role, section)) {
      (UserRole.admin, 'people') => 'People',
      (UserRole.admin, 'classes') => 'Classes',
      (UserRole.admin, 'insights') => 'School insights',
      (UserRole.teacher, 'classes') => 'My classes',
      (UserRole.teacher, 'grades') => 'Gradebook',
      (UserRole.teacher, 'attendance') => 'Attendance',
      (UserRole.student, 'grades') => 'My grades',
      (UserRole.student, 'attendance') => 'My attendance',
      (UserRole.student, 'announcements') => 'Announcements',
      (UserRole.parent, 'children') => 'My children',
      (UserRole.parent, 'attendance') => 'Attendance',
      (UserRole.parent, 'announcements') => 'Announcements',
      _ => 'School workspace',
    };
    return _SectionContent(title);
  }
}

class _SectionContent {
  const _SectionContent(this.title);

  final String title;
}
