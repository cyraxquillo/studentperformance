import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../home/application/dashboard_summary.dart';
import '../../school/domain/school_models.dart';
import '../application/teacher_providers.dart';

class TeacherAttendanceTab extends ConsumerStatefulWidget {
  const TeacherAttendanceTab({required this.details, super.key});

  final TeacherClassDetails details;

  @override
  ConsumerState<TeacherAttendanceTab> createState() =>
      _TeacherAttendanceTabState();
}

class _TeacherAttendanceTabState extends ConsumerState<TeacherAttendanceTab> {
  DateTime _selectedDate = DateTime.now();
  final Map<String, AttendanceStatus?> _changes = {};
  bool _saving = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final dateKey = _dateKey(_selectedDate);
    final existing = {
      for (final record in widget.details.attendance)
        if (_dateKey(record.date) == dateKey) record.studentId: record,
    };

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Daily attendance',
            subtitle: 'Mark each student present, absent, late, or excused',
            action: OutlinedButton.icon(
              onPressed: _saving ? null : _selectDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(_dateLabel(_selectedDate)),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _saving || widget.details.students.isEmpty
                    ? null
                    : _markAllPresent,
                icon: const Icon(Icons.done_all_rounded),
                label: const Text('Mark all present'),
              ),
              FilledButton.icon(
                onPressed: _saving || widget.details.students.isEmpty
                    ? null
                    : () => _save(existing),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Saving…' : 'Save attendance'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: widget.details.students.isEmpty
                ? const EmptyState(
                    title: 'No students in this class',
                    message: 'A class roster is needed to take attendance.',
                  )
                : ListView.separated(
                    itemCount: widget.details.students.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final student = widget.details.students[index];
                      final status = _changes.containsKey(student.id)
                          ? _changes[student.id]
                          : existing[student.id]?.status;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              student.displayName.isEmpty
                                  ? '?'
                                  : student.displayName.characters.first
                                        .toUpperCase(),
                            ),
                          ),
                          title: Text(student.displayName),
                          subtitle: Text(
                            existing.containsKey(student.id)
                                ? 'Previously recorded for this date'
                                : 'Not yet marked',
                          ),
                          trailing: SizedBox(
                            width: 160,
                            child: DropdownButtonFormField<AttendanceStatus>(
                              isExpanded: true,
                              initialValue: status,
                              decoration: const InputDecoration(
                                labelText: 'Status',
                                isDense: true,
                              ),
                              hint: const Text('Not marked'),
                              items: AttendanceStatus.values
                                  .map(
                                    (item) => DropdownMenuItem(
                                      value: item,
                                      child: Text(_statusLabel(item)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _saving
                                  ? null
                                  : (value) => setState(() {
                                      _changes[student.id] = value;
                                      _error = null;
                                    }),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2010),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedDate = DateTime(selected.year, selected.month, selected.day);
      _changes.clear();
      _error = null;
    });
  }

  void _markAllPresent() {
    setState(() {
      for (final student in widget.details.students) {
        _changes[student.id] = AttendanceStatus.present;
      }
      _error = null;
    });
  }

  Future<void> _save(Map<String, AttendanceRecord> existing) async {
    final missing = widget.details.students
        .where((student) {
          final status = _changes.containsKey(student.id)
              ? _changes[student.id]
              : existing[student.id]?.status;
          return status == null;
        })
        .toList(growable: false);
    if (missing.isNotEmpty) {
      setState(
        () => _error = 'Choose a status for every student before saving.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final date = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final records = widget.details.students
        .map((student) {
          final status = _changes.containsKey(student.id)
              ? _changes[student.id]!
              : existing[student.id]!.status;
          return AttendanceRecord(
            id: 'attendance_${widget.details.schoolClass.id}_${student.id}_${_dateKey(date)}',
            studentId: student.id,
            classId: widget.details.schoolClass.id,
            date: date,
            status: status,
          );
        })
        .toList(growable: false);
    try {
      await ref.read(schoolRepositoryProvider).saveAttendanceRecords(records);
      if (!mounted) return;
      setState(() => _saving = false);
      _changes.clear();
      ref.invalidate(
        teacherClassDetailsProvider(widget.details.schoolClass.id),
      );
      ref.invalidate(dashboardSummaryProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Attendance saved.')));
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save attendance: $error';
      });
    }
  }
}

String _statusLabel(AttendanceStatus status) => switch (status) {
  AttendanceStatus.present => 'Present',
  AttendanceStatus.absent => 'Absent',
  AttendanceStatus.late => 'Late',
  AttendanceStatus.excused => 'Excused',
};

String _dateKey(DateTime date) {
  final local = date.toLocal();
  return '${local.year}${local.month.toString().padLeft(2, '0')}${local.day.toString().padLeft(2, '0')}';
}

String _dateLabel(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
