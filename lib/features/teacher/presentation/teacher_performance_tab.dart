import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/grade_chip.dart';
import '../../../core/widgets/section_header.dart';
import '../../school/domain/grade_calculator.dart';
import '../application/teacher_providers.dart';

class TeacherPerformanceTab extends StatefulWidget {
  const TeacherPerformanceTab({required this.details, super.key});

  final TeacherClassDetails details;

  @override
  State<TeacherPerformanceTab> createState() => _TeacherPerformanceTabState();
}

class _TeacherPerformanceTabState extends State<TeacherPerformanceTab> {
  String? _termId;

  @override
  Widget build(BuildContext context) {
    final terms = widget.details.terms;
    if (terms.isEmpty) {
      return const EmptyState(
        title: 'No academic terms configured',
        message: 'Add a term before reviewing class performance.',
      );
    }
    final termId = terms.any((term) => term.id == _termId)
        ? _termId!
        : terms.first.id;
    final term = terms.firstWhere((item) => item.id == termId);
    final grades = widget.details.grades
        .where((grade) => grade.termId == termId)
        .toList(growable: false);
    final subjects = widget.details.assignedSubjects;
    final averages = [
      for (final subject in subjects)
        GradeCalculator.weightedAverage(
          grades.where((grade) => grade.subjectId == subject.id),
        ),
    ];
    final atRisk =
        widget.details.students
            .map((student) {
              final average = GradeCalculator.weightedAverage(
                grades.where((grade) => grade.studentId == student.id),
              );
              return (student: student, average: average);
            })
            .where((result) => result.average != null && result.average! < 70)
            .toList()
          ..sort((first, second) => first.average!.compareTo(second.average!));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Class performance',
          subtitle: 'Subject averages and students who may need support',
          action: SizedBox(
            width: 190,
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
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${term.name} average by subject',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (subjects.isEmpty ||
                    averages.every((value) => value == null))
                  const SizedBox(
                    height: 220,
                    child: EmptyState(
                      title: 'No grades to chart',
                      message: 'Enter grades for this term to see subject performance.',
                    ),
                  )
                else
                  SizedBox(
                    height: 240,
                    child: BarChart(
                      BarChartData(
                        minY: 0,
                        maxY: 100,
                        gridData: const FlGridData(show: true),
                        borderData: FlBorderData(show: false),
                        barGroups: [
                          for (var index = 0; index < subjects.length; index++)
                            BarChartGroupData(
                              x: index,
                              barRods: [
                                BarChartRodData(
                                  toY: averages[index] ?? 0,
                                  width: 22,
                                  borderRadius: BorderRadius.circular(5),
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ],
                            ),
                        ],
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
                              reservedSize: 34,
                              interval: 25,
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 42,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= subjects.length) {
                                  return const SizedBox.shrink();
                                }
                                return SideTitleWidget(
                                  meta: meta,
                                  child: Text(
                                    subjects[index].code,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (var index = 0; index < subjects.length; index++)
                      Chip(
                        label: Text(
                          '${subjects[index].name}: ${averages[index]?.toStringAsFixed(1) ?? '—'}%',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Students needing support',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (atRisk.isEmpty)
                  const EmptyState(
                    icon: Icons.celebration_outlined,
                    title: 'No students flagged',
                    message: 'Students below a 70% weighted term average will appear here.',
                  )
                else
                  ...atRisk.map(
                    (result) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.support_outlined),
                      title: Text(result.student.displayName),
                      subtitle: Text(result.student.email),
                      trailing: GradeChip(
                        score: result.average!,
                        label: '${result.average!.toStringAsFixed(1)}%',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
