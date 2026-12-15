import '../../school/domain/grade_calculator.dart';
import '../../school/domain/school_models.dart';

enum InsightKind { positive, attention, neutral }

class SmartInsight {
  const SmartInsight({
    required this.title,
    required this.message,
    required this.kind,
  });

  final String title;
  final String message;
  final InsightKind kind;
}

abstract final class SmartInsights {
  static List<SmartInsight> generate({
    required List<Grade> grades,
    required List<AttendanceRecord> attendance,
    required List<Term> terms,
    required List<Subject> subjects,
  }) {
    final orderedTerms = terms.toList()
      ..sort((first, second) => first.startsAt.compareTo(second.startsAt));
    final gradedTerms = orderedTerms
        .where((term) => grades.any((grade) => grade.termId == term.id))
        .toList(growable: false);
    final insights = <SmartInsight>[];

    if (gradedTerms.length >= 2) {
      final previous = gradedTerms[gradedTerms.length - 2];
      final latest = gradedTerms.last;
      final previousAverage = _termAverage(grades, previous.id);
      final latestAverage = _termAverage(grades, latest.id);
      if (previousAverage != null && latestAverage != null) {
        final change = latestAverage - previousAverage;
        if (change.abs() >= 1) {
          insights.add(
            SmartInsight(
              title: change > 0 ? 'Average improving' : 'Average dipped',
              message:
                  'Your overall average ${change > 0 ? 'improved' : 'dropped'} by ${change.abs().toStringAsFixed(1)} percentage points in ${latest.name}.',
              kind: change > 0 ? InsightKind.positive : InsightKind.attention,
            ),
          );
        }
      }

      for (final subject in subjects) {
        final previousSubject = _subjectAverage(
          grades,
          previous.id,
          subject.id,
        );
        final latestSubject = _subjectAverage(grades, latest.id, subject.id);
        if (previousSubject == null || latestSubject == null) continue;
        final change = latestSubject - previousSubject;
        if (change.abs() < 1) continue;
        insights.add(
          SmartInsight(
            title: change > 0
                ? '${subject.name} improved'
                : '${subject.name} needs attention',
            message:
                '${subject.name} ${change > 0 ? 'improved' : 'dropped'} ${change.abs().toStringAsFixed(1)} percentage points this term.',
            kind: change > 0 ? InsightKind.positive : InsightKind.attention,
          ),
        );
      }
    }

    final latestGradedTerm = gradedTerms.lastOrNull;
    if (latestGradedTerm != null) {
      final average = _termAverage(grades, latestGradedTerm.id);
      if (average != null && average < 70) {
        insights.add(
          SmartInsight(
            title: 'Extra academic support may help',
            message:
                '${latestGradedTerm.name} average is ${average.toStringAsFixed(1)}%. Consider checking in with a teacher.',
            kind: InsightKind.attention,
          ),
        );
      }
    }

    final overallAttendance = _attendanceRate(attendance);
    if (overallAttendance != null && overallAttendance < .8) {
      insights.add(
        SmartInsight(
          title: 'Attendance is below 80%',
          message:
              'Attendance is ${(overallAttendance * 100).toStringAsFixed(1)}%. A consistent routine may help.',
          kind: InsightKind.attention,
        ),
      );
    }
    final termsWithAttendance = orderedTerms
        .where(
          (term) => attendance.any(
            (record) =>
                !record.date.isBefore(term.startsAt) &&
                !record.date.isAfter(term.endsAt),
          ),
        )
        .toList(growable: false);
    if (termsWithAttendance.length >= 2) {
      final previousRate = _attendanceRateForTerm(
        attendance,
        termsWithAttendance[termsWithAttendance.length - 2],
      );
      final latestTerm = termsWithAttendance.last;
      final latestRate = _attendanceRateForTerm(attendance, latestTerm);
      if (previousRate != null &&
          latestRate != null &&
          previousRate - latestRate >= .08) {
        insights.add(
          SmartInsight(
            title: 'Attendance is dropping',
            message:
                'Attendance fell by ${((previousRate - latestRate) * 100).round()} percentage points in ${latestTerm.name}.',
            kind: InsightKind.attention,
          ),
        );
      }
    }

    if (insights.isEmpty) {
      insights.add(
        SmartInsight(
          title: 'Your school progress',
          message: grades.isEmpty && attendance.isEmpty
              ? 'Insights will appear when grades or attendance are recorded.'
              : 'More term records will build a clearer performance trend.',
          kind: InsightKind.neutral,
        ),
      );
    }
    return insights.take(4).toList(growable: false);
  }

  static double? _termAverage(List<Grade> grades, String termId) =>
      GradeCalculator.weightedAverage(
        grades.where((grade) => grade.termId == termId),
      );

  static double? _subjectAverage(
    List<Grade> grades,
    String termId,
    String subjectId,
  ) => GradeCalculator.weightedAverage(
    grades.where(
      (grade) => grade.termId == termId && grade.subjectId == subjectId,
    ),
  );

  static double? _attendanceRate(List<AttendanceRecord> records) {
    final eligible = records
        .where((record) => record.status != AttendanceStatus.excused)
        .toList(growable: false);
    if (eligible.isEmpty) return null;
    final attended = eligible
        .where(
          (record) =>
              record.status == AttendanceStatus.present ||
              record.status == AttendanceStatus.late,
        )
        .length;
    return attended / eligible.length;
  }

  static double? _attendanceRateForTerm(
    List<AttendanceRecord> records,
    Term term,
  ) => _attendanceRate(
    records
        .where(
          (record) =>
              !record.date.isBefore(term.startsAt) &&
              !record.date.isAfter(term.endsAt),
        )
        .toList(growable: false),
  );
}
