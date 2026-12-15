import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../school/domain/school_models.dart';
import '../application/teacher_providers.dart';

class TeacherRemarksTab extends ConsumerStatefulWidget {
  const TeacherRemarksTab({required this.details, super.key});

  final TeacherClassDetails details;

  @override
  ConsumerState<TeacherRemarksTab> createState() => _TeacherRemarksTabState();
}

class _TeacherRemarksTabState extends ConsumerState<TeacherRemarksTab> {
  final _content = TextEditingController();
  String? _studentId;
  String _type = 'academic';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final students = widget.details.students;
    final studentId = students.any((student) => student.id == _studentId)
        ? _studentId!
        : students.firstOrNull?.id;
    final studentNames = {
      for (final student in students) student.id: student.displayName,
    };
    final remarks = widget.details.remarks.toList()
      ..sort((first, second) => second.createdAt.compareTo(first.createdAt));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionHeader(
          title: 'Student remarks',
          subtitle: 'Record academic feedback and behavior notes',
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: studentId,
                  decoration: const InputDecoration(labelText: 'Student'),
                  items: students
                      .map(
                        (student) => DropdownMenuItem(
                          value: student.id,
                          child: Text(student.displayName),
                        ),
                      )
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _studentId = value),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'academic',
                      label: Text('Academic'),
                      icon: Icon(Icons.menu_book_outlined),
                    ),
                    ButtonSegment(
                      value: 'behavior',
                      label: Text('Behavior'),
                      icon: Icon(Icons.psychology_alt_outlined),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: _saving
                      ? null
                      : (selection) => setState(() => _type = selection.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('teacherRemarkContent'),
                  controller: _content,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Remark',
                    alignLabelWithHint: true,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _saving || studentId == null ? null : _save,
                  icon: const Icon(Icons.note_add_outlined),
                  label: Text(_saving ? 'Saving…' : 'Save remark'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Recent notes', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (remarks.isEmpty)
          const EmptyState(
            icon: Icons.notes_rounded,
            title: 'No remarks yet',
            message: 'Academic and behavior notes will appear here.',
          )
        else
          ...remarks.map(
            (remark) => Card(
              child: ListTile(
                leading: Icon(
                  remark.type == 'behavior'
                      ? Icons.psychology_alt_outlined
                      : Icons.menu_book_outlined,
                ),
                title: Text(studentNames[remark.studentId] ?? 'Student'),
                subtitle: Text(
                  '${remark.content}\n${remark.type == 'behavior' ? 'Behavior' : 'Academic'} · ${remark.createdAt.toLocal()}',
                ),
                isThreeLine: true,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _save() async {
    final studentId = _studentId ?? widget.details.students.firstOrNull?.id;
    if (studentId == null) {
      setState(() => _error = 'Choose a student.');
      return;
    }
    if (_content.text.trim().isEmpty) {
      setState(() => _error = 'Enter a remark before saving.');
      return;
    }
    final teacher = ref.read(authUserProvider).value;
    if (teacher == null) {
      setState(() => _error = 'Your teacher session has expired.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = DateTime.now();
    final remark = Remark(
      id: 'remark-${widget.details.schoolClass.id}-$studentId-${now.microsecondsSinceEpoch}',
      studentId: studentId,
      classId: widget.details.schoolClass.id,
      authorId: teacher.id,
      content: _content.text.trim(),
      createdAt: now,
      type: _type,
    );
    try {
      await ref.read(schoolRepositoryProvider).saveRemark(remark);
      if (!mounted) return;
      _content.clear();
      setState(() => _saving = false);
      ref.invalidate(
        teacherClassDetailsProvider(widget.details.schoolClass.id),
      );
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Remark saved.')));
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save remark: $error';
      });
    }
  }
}
