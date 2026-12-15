import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/domain/school_models.dart';
import '../application/admin_providers.dart';
import 'admin_helpers.dart';

class AdminClassesPanel extends ConsumerWidget {
  const AdminClassesPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classes = ref.watch(adminClassesProvider);
    final subjects = ref.watch(adminSubjectsProvider);
    final terms = ref.watch(adminTermsProvider);
    final assignments = ref.watch(adminAssignmentsProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SectionHeader(
              title: 'Classes and curriculum',
              subtitle:
                  'Manage classes, subjects, terms, and teaching assignments',
              action: FilledButton.icon(
                onPressed: () => _editClass(context, ref),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add class'),
              ),
            ),
            const SizedBox(height: 16),
            classes.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => ErrorState(
                message: 'Could not load classes: $error',
                onRetry: () => ref.invalidate(adminClassesProvider),
              ),
              data: (items) => items.isEmpty
                  ? const EmptyState(
                      icon: Icons.class_outlined,
                      title: 'No classes yet',
                      message: 'Add a class to start organizing your school.',
                    )
                  : assignments.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) => ErrorState(
                        message: 'Could not load assignments: $error',
                      ),
                      data: (assigned) => Column(
                        children: items
                            .map(
                              (schoolClass) => _ClassCard(
                                schoolClass: schoolClass,
                                assignments: assigned
                                    .where(
                                      (item) => item.classId == schoolClass.id,
                                    )
                                    .toList(growable: false),
                                onEdit: () =>
                                    _editClass(context, ref, schoolClass),
                                onDelete: () =>
                                    _deleteClass(context, ref, schoolClass),
                                onAssign: () =>
                                    _assignTeacher(context, ref, schoolClass),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            _SubjectSection(
              subjects: subjects,
              onAdd: () => _editSubject(context, ref),
              onEdit: (subject) => _editSubject(context, ref, subject),
              onDelete: (subject) => _deleteSubject(context, ref, subject),
            ),
            const SizedBox(height: 12),
            _TermSection(
              terms: terms,
              onAdd: () => _editTerm(context, ref),
              onEdit: (term) => _editTerm(context, ref, term),
              onDelete: (term) => _deleteTerm(context, ref, term),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editClass(
    BuildContext context,
    WidgetRef ref, [
    SchoolClass? schoolClass,
  ]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ClassEditorDialog(schoolClass: schoolClass),
    );
    if (saved == true) invalidateAdminData(ref);
  }

  Future<void> _deleteClass(
    BuildContext context,
    WidgetRef ref,
    SchoolClass schoolClass,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete class?'),
        content: Text(
          'Delete ${schoolClass.name} — ${schoolClass.section}? Classes with academic records or enrollments cannot be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(adminRepositoryProvider).deleteClass(schoolClass.id);
      invalidateAdminData(ref);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not delete class: $error')));
    }
  }

  Future<void> _assignTeacher(
    BuildContext context,
    WidgetRef ref,
    SchoolClass schoolClass,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => TeachingAssignmentDialog(schoolClass: schoolClass),
    );
    if (saved == true) invalidateAdminData(ref);
  }

  Future<void> _editSubject(
    BuildContext context,
    WidgetRef ref, [
    Subject? subject,
  ]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => SubjectEditorDialog(subject: subject),
    );
    if (saved == true) invalidateAdminData(ref);
  }

  Future<void> _editTerm(
    BuildContext context,
    WidgetRef ref, [
    Term? term,
  ]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => TermEditorDialog(term: term),
    );
    if (saved == true) invalidateAdminData(ref);
  }

  Future<void> _deleteSubject(
    BuildContext context,
    WidgetRef ref,
    Subject subject,
  ) async {
    final confirmed = await _confirmDelete(
      context,
      'Delete subject?',
      'Delete ${subject.name}? Subjects assigned to classes or referenced by grades cannot be removed.',
    );
    if (!confirmed) return;
    try {
      await ref.read(adminRepositoryProvider).deleteSubject(subject.id);
      invalidateAdminData(ref);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete subject: $error')),
      );
    }
  }

  Future<void> _deleteTerm(
    BuildContext context,
    WidgetRef ref,
    Term term,
  ) async {
    final confirmed = await _confirmDelete(
      context,
      'Delete academic term?',
      'Delete ${term.name}? Terms referenced by grades or enrollments cannot be removed.',
    );
    if (!confirmed) return;
    try {
      await ref.read(adminRepositoryProvider).deleteTerm(term.id);
      invalidateAdminData(ref);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not delete term: $error')));
    }
  }
}

Future<bool> _confirmDelete(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;

class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.schoolClass,
    required this.assignments,
    required this.onEdit,
    required this.onDelete,
    required this.onAssign,
  });

  final SchoolClass schoolClass;
  final List<TeachingAssignment> assignments;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.class_rounded)),
            title: Text('${schoolClass.name} — ${schoolClass.section}'),
            subtitle: Text(
              '${schoolClass.academicYear} · ${schoolClass.studentIds.length} students · ${assignments.length} teaching assignments',
            ),
            trailing: Wrap(
              spacing: 2,
              children: [
                IconButton(
                  tooltip: 'Assign teacher and subject',
                  onPressed: onAssign,
                  icon: const Icon(Icons.assignment_ind_outlined),
                ),
                IconButton(
                  tooltip: 'Edit class',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete class',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
          if (assignments.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: assignments
                    .map(
                      (item) => Chip(
                        avatar: const Icon(Icons.menu_book_outlined, size: 16),
                        label: Text('${item.subjectId} · ${item.teacherId}'),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
        ],
      ),
    ),
  );
}

class _SubjectSection extends StatelessWidget {
  const _SubjectSection({
    required this.subjects,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final AsyncValue<List<Subject>> subjects;
  final VoidCallback onAdd;
  final ValueChanged<Subject> onEdit;
  final ValueChanged<Subject> onDelete;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      leading: const Icon(Icons.menu_book_outlined),
      title: const Text('Subjects'),
      trailing: IconButton(
        tooltip: 'Add subject',
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded),
      ),
      children: [
        subjects.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Could not load subjects: $error'),
          ),
          data: (items) => items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No subjects yet.'),
                )
              : Column(
                  children: items
                      .map(
                        (subject) => ListTile(
                          title: Text(subject.name),
                          subtitle: Text(subject.code),
                          trailing: Wrap(
                            spacing: 2,
                            children: [
                              IconButton(
                                tooltip: 'Edit subject',
                                onPressed: () => onEdit(subject),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete subject',
                                onPressed: () => onDelete(subject),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
        ),
      ],
    ),
  );
}

class _TermSection extends StatelessWidget {
  const _TermSection({
    required this.terms,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final AsyncValue<List<Term>> terms;
  final VoidCallback onAdd;
  final ValueChanged<Term> onEdit;
  final ValueChanged<Term> onDelete;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      leading: const Icon(Icons.calendar_month_outlined),
      title: const Text('Academic terms'),
      trailing: IconButton(
        tooltip: 'Add term',
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded),
      ),
      children: [
        terms.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Could not load terms: $error'),
          ),
          data: (items) => items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No terms yet.'),
                )
              : Column(
                  children: items
                      .map(
                        (term) => ListTile(
                          title: Text(term.name),
                          subtitle: Text(
                            '${_date(term.startsAt)} – ${_date(term.endsAt)}',
                          ),
                          trailing: Wrap(
                            spacing: 2,
                            children: [
                              IconButton(
                                tooltip: 'Edit term',
                                onPressed: () => onEdit(term),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete term',
                                onPressed: () => onDelete(term),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
        ),
      ],
    ),
  );
}

String _date(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class ClassEditorDialog extends ConsumerStatefulWidget {
  const ClassEditorDialog({super.key, this.schoolClass});

  final SchoolClass? schoolClass;

  @override
  ConsumerState<ClassEditorDialog> createState() => _ClassEditorDialogState();
}

class _ClassEditorDialogState extends ConsumerState<ClassEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.schoolClass?.name ?? '',
  );
  late final _section = TextEditingController(
    text: widget.schoolClass?.section ?? '',
  );
  late final _year = TextEditingController(
    text: widget.schoolClass?.academicYear ?? DateTime.now().year.toString(),
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _section.dispose();
    _year.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.schoolClass == null ? 'Add class' : 'Edit class'),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Class name'),
            validator: _required,
          ),
          TextFormField(
            controller: _section,
            decoration: const InputDecoration(labelText: 'Section'),
            validator: _required,
          ),
          TextFormField(
            controller: _year,
            decoration: const InputDecoration(labelText: 'Academic year'),
            validator: _required,
          ),
          if (_error != null) Text(_error!),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: const Text('Save'),
      ),
    ],
  );

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final current = widget.schoolClass;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .saveClass(
            SchoolClass(
              id: current?.id ?? newAdminId('class'),
              name: _name.text.trim(),
              section: _section.text.trim(),
              academicYear: _year.text.trim(),
              teacherIds: current?.teacherIds ?? const [],
              subjectIds: current?.subjectIds ?? const [],
              studentIds: current?.studentIds ?? const [],
            ),
          );
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }
}

class TeachingAssignmentDialog extends ConsumerStatefulWidget {
  const TeachingAssignmentDialog({required this.schoolClass, super.key});

  final SchoolClass schoolClass;

  @override
  ConsumerState<TeachingAssignmentDialog> createState() =>
      _TeachingAssignmentDialogState();
}

class _TeachingAssignmentDialogState
    extends ConsumerState<TeachingAssignmentDialog> {
  String? _teacherId;
  String? _subjectId;
  String? _error;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(adminUsersProvider(''));
    final subjects = ref.watch(adminSubjectsProvider);
    return AlertDialog(
      title: Text('Assign ${widget.schoolClass.name}'),
      content: SizedBox(
        width: 400,
        child: users.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              ErrorState(message: 'Could not load teachers: $error'),
          data: (allUsers) => subjects.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) =>
                ErrorState(message: 'Could not load subjects: $error'),
            data: (allSubjects) {
              final teachers = allUsers
                  .where(
                    (user) => user.role == UserRole.teacher && user.isActive,
                  )
                  .toList(growable: false);
              if (teachers.isEmpty || allSubjects.isEmpty) {
                return const EmptyState(
                  title: 'Assignment needs a teacher and subject',
                  message:
                      'Add an active teacher and at least one subject first.',
                );
              }
              _teacherId ??= teachers.first.id;
              _subjectId ??= allSubjects.first.id;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _teacherId,
                    decoration: const InputDecoration(labelText: 'Teacher'),
                    items: teachers
                        .map(
                          (teacher) => DropdownMenuItem(
                            value: teacher.id,
                            child: Text(teacher.displayName),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _teacherId = value),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _subjectId,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: allSubjects
                        .map(
                          (subject) => DropdownMenuItem(
                            value: subject.id,
                            child: Text('${subject.name} (${subject.code})'),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _subjectId = value),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!),
                  ],
                ],
              );
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving || _teacherId == null || _subjectId == null
              ? null
              : _save,
          child: const Text('Assign'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .assignTeacherToSubject(
            teacherId: _teacherId!,
            classId: widget.schoolClass.id,
            subjectId: _subjectId!,
          );
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }
}

class SubjectEditorDialog extends ConsumerStatefulWidget {
  const SubjectEditorDialog({super.key, this.subject});

  final Subject? subject;

  @override
  ConsumerState<SubjectEditorDialog> createState() =>
      _SubjectEditorDialogState();
}

class _SubjectEditorDialogState extends ConsumerState<SubjectEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.subject?.name ?? '');
  late final _code = TextEditingController(text: widget.subject?.code ?? '');
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.subject == null ? 'Add subject' : 'Edit subject'),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Subject name'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null,
          ),
          TextFormField(
            controller: _code,
            decoration: const InputDecoration(labelText: 'Subject code'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null,
          ),
          if (_error != null) Text(_error!),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: const Text('Save'),
      ),
    ],
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .saveSubject(
            Subject(
              id: widget.subject?.id ?? newAdminId('subject'),
              name: _name.text.trim(),
              code: _code.text.trim(),
            ),
          );
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }
}

class TermEditorDialog extends ConsumerStatefulWidget {
  const TermEditorDialog({super.key, this.term});

  final Term? term;

  @override
  ConsumerState<TermEditorDialog> createState() => _TermEditorDialogState();
}

class _TermEditorDialogState extends ConsumerState<TermEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.term?.name ?? '');
  late DateTime _startsAt =
      widget.term?.startsAt ?? DateTime(DateTime.now().year, 1, 1);
  late DateTime _endsAt =
      widget.term?.endsAt ?? DateTime(DateTime.now().year, 6, 30);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.term == null ? 'Add academic term' : 'Edit academic term',
    ),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Term name'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          _dateButton('Starts', _startsAt, (date) {
            if (date != null) setState(() => _startsAt = date);
          }),
          _dateButton('Ends', _endsAt, (date) {
            if (date != null) setState(() => _endsAt = date);
          }),
          if (_error != null) Text(_error!),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: const Text('Save'),
      ),
    ],
  );

  Widget _dateButton(
    String label,
    DateTime value,
    ValueChanged<DateTime?> onChanged,
  ) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: _saving
          ? null
          : () async {
              final date = await showDatePicker(
                context: context,
                initialDate: value,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              onChanged(date);
            },
      icon: const Icon(Icons.calendar_today_outlined),
      label: Text('$label: ${_date(value)}'),
    ),
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .saveTerm(
            Term(
              id: widget.term?.id ?? newAdminId('term'),
              name: _name.text.trim(),
              startsAt: _startsAt,
              endsAt: _endsAt,
            ),
          );
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }
}
