import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/grade_chip.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/portal_user.dart';
import '../../school/domain/grade_calculator.dart';
import '../../school/domain/school_models.dart';
import '../../home/application/dashboard_summary.dart';
import '../application/teacher_providers.dart';

class TeacherGradesTab extends ConsumerStatefulWidget {
  const TeacherGradesTab({required this.details, super.key});

  final TeacherClassDetails details;

  @override
  ConsumerState<TeacherGradesTab> createState() => _TeacherGradesTabState();
}

class _TeacherGradesTabState extends ConsumerState<TeacherGradesTab> {
  String? _subjectId;
  String? _termId;

  @override
  Widget build(BuildContext context) {
    final subjects = widget.details.assignedSubjects;
    final terms = widget.details.terms;
    if (subjects.isEmpty || terms.isEmpty) {
      return const EmptyState(
        icon: Icons.grade_outlined,
        title: 'Gradebook needs a subject and term',
        message:
            'Ask an administrator to configure curriculum and academic terms.',
      );
    }

    final subjectId = subjects.any((subject) => subject.id == _subjectId)
        ? _subjectId!
        : subjects.first.id;
    final termId = terms.any((term) => term.id == _termId)
        ? _termId!
        : terms.first.id;
    final subject = subjects.firstWhere((item) => item.id == subjectId);
    final term = terms.firstWhere((item) => item.id == termId);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Gradebook',
            subtitle: 'Weights are normalized across the recorded assessments',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: subjectId,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: subjects
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text('${item.name} (${item.code})'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _subjectId = value),
                ),
              ),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: termId,
                  decoration: const InputDecoration(labelText: 'Term'),
                  items: terms
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text(item.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _termId = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: widget.details.students.isEmpty
                ? const EmptyState(
                    title: 'No students in this class',
                    message: 'Class rosters will appear here when enrolled.',
                  )
                : ListView.separated(
                    itemCount: widget.details.students.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final student = widget.details.students[index];
                      final studentTermGrades = widget.details.grades
                          .where(
                            (grade) =>
                                grade.studentId == student.id &&
                                grade.termId == termId,
                          )
                          .toList(growable: false);
                      final subjectGrades = studentTermGrades
                          .where((grade) => grade.subjectId == subjectId)
                          .toList(growable: false);
                      final subjectAverage = GradeCalculator.weightedAverage(
                        subjectGrades,
                      );
                      final termAverage = GradeCalculator.weightedAverage(
                        studentTermGrades,
                      );
                      final termGpa = termAverage == null
                          ? null
                          : GradeCalculator.gpaForPercentage(termAverage);
                      return Card(
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            child: Text(_initial(student.displayName)),
                          ),
                          title: Text(student.displayName),
                          subtitle: Text(
                            termAverage == null
                                ? '${subjectGrades.length} ${subjectGrades.length == 1 ? 'assessment' : 'assessments'} · No term average yet'
                                : 'Term average ${termAverage.toStringAsFixed(1)}% · GPA ${termGpa!.toStringAsFixed(1)}',
                          ),
                          trailing: Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (subjectAverage != null)
                                GradeChip(score: subjectAverage),
                              IconButton(
                                tooltip:
                                    'Enter grade for ${student.displayName}',
                                onPressed: () =>
                                    _addGrade(context, student, subject, term),
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                          children: subjectGrades.isEmpty
                              ? const [
                                  ListTile(
                                    title: Text(
                                      'No assessments recorded for this subject and term.',
                                    ),
                                  ),
                                ]
                              : subjectGrades
                                    .map(
                                      (grade) => ListTile(
                                        dense: true,
                                        title: Text(grade.assessmentType),
                                        subtitle: Text(
                                          '${grade.recordedAt.toLocal().toString().split(' ').first} · Weight ${(grade.weight * 100).toStringAsFixed(0)}%',
                                        ),
                                        trailing: Text(
                                          '${grade.score.toStringAsFixed(1)} / ${grade.maxScore.toStringAsFixed(1)}',
                                        ),
                                      ),
                                    )
                                    .toList(growable: false),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _initial(String value) =>
      value.isEmpty ? '?' : value.characters.first.toUpperCase();

  Future<void> _addGrade(
    BuildContext context,
    AppUser student,
    Subject subject,
    Term term,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => GradeEntryDialog(
        schoolClass: widget.details.schoolClass,
        student: student,
        subject: subject,
        term: term,
      ),
    );
    if (saved == true) {
      ref.invalidate(
        teacherClassDetailsProvider(widget.details.schoolClass.id),
      );
      ref.invalidate(dashboardSummaryProvider);
    }
  }
}

class GradeEntryDialog extends ConsumerStatefulWidget {
  const GradeEntryDialog({
    required this.schoolClass,
    required this.student,
    required this.subject,
    required this.term,
    super.key,
  });

  final SchoolClass schoolClass;
  final AppUser student;
  final Subject subject;
  final Term term;

  @override
  ConsumerState<GradeEntryDialog> createState() => _GradeEntryDialogState();
}

class _GradeEntryDialogState extends ConsumerState<GradeEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _score = TextEditingController();
  final _maxScore = TextEditingController(text: '100');
  final _weight = TextEditingController(text: '100');
  String _assessmentType = 'Quiz';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _score.dispose();
    _maxScore.dispose();
    _weight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Enter grade - ${widget.student.displayName}'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${widget.subject.name} · ${widget.term.name}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _assessmentType,
                decoration: const InputDecoration(labelText: 'Assessment'),
                items: const ['Quiz', 'Exam', 'Project']
                    .map(
                      (type) =>
                          DropdownMenuItem(value: type, child: Text(type)),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _assessmentType = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _score,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Score'),
                validator: _validateNumber,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _maxScore,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Maximum score'),
                validator: _validateMaximum,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Weight (%)',
                  helperText:
                      'Each recorded assessment is normalized by its weight.',
                ),
                validator: _validateWeight,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Save grade'),
      ),
    ],
  );

  String? _validateNumber(String? value) {
    final score = double.tryParse(value ?? '');
    if (score == null || !score.isFinite || score < 0) {
      return 'Enter a non-negative number.';
    }
    return null;
  }

  String? _validateMaximum(String? value) {
    final maximum = double.tryParse(value ?? '');
    if (maximum == null || !maximum.isFinite || maximum <= 0) {
      return 'Maximum score must be greater than 0.';
    }
    final score = double.tryParse(_score.text);
    if (score != null && score > maximum) {
      return 'Score cannot exceed the maximum.';
    }
    return null;
  }

  String? _validateWeight(String? value) {
    final weight = double.tryParse(value ?? '');
    if (weight == null || !weight.isFinite || weight <= 0 || weight > 100) {
      return 'Weight must be greater than 0 and no more than 100%.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final score = double.parse(_score.text);
    final maximum = double.parse(_maxScore.text);
    final weight = double.parse(_weight.text) / 100;
    try {
      GradeCalculator.validate(score: score, maxScore: maximum, weight: weight);
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final now = DateTime.now();
    final grade = Grade(
      id: 'grade-${widget.schoolClass.id}-${widget.student.id}-${now.microsecondsSinceEpoch}',
      studentId: widget.student.id,
      classId: widget.schoolClass.id,
      subjectId: widget.subject.id,
      termId: widget.term.id,
      assessmentType: _assessmentType,
      score: score,
      maxScore: maximum,
      weight: weight,
      recordedAt: now,
    );
    try {
      await ref.read(schoolRepositoryProvider).saveGrade(grade);
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save grade: $error';
      });
    }
  }
}
