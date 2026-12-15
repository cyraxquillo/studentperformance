import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../auth/domain/portal_user.dart';
import '../../school/domain/grade_calculator.dart';
import '../../school/domain/school_models.dart';

abstract final class ParentReportExport {
  static Future<Uint8List> toPdf({
    required AppUser child,
    required List<Term> terms,
    required List<Subject> subjects,
    required List<Grade> grades,
    required List<AttendanceRecord> attendance,
    required List<Remark> remarks,
  }) async {
    final document = pw.Document();
    final sortedTerms = terms.toList()
      ..sort((first, second) => first.startsAt.compareTo(second.startsAt));
    final sortedGrades = grades.toList()
      ..sort((first, second) => second.recordedAt.compareTo(first.recordedAt));
    final sortedAttendance = attendance.toList()
      ..sort((first, second) => second.date.compareTo(first.date));
    final sortedRemarks = remarks.toList()
      ..sort((first, second) => second.createdAt.compareTo(first.createdAt));
    final eligibleAttendance = attendance
        .where((record) => record.status != AttendanceStatus.excused)
        .toList(growable: false);
    final attendedCount = eligibleAttendance
        .where(
          (record) =>
              record.status == AttendanceStatus.present ||
              record.status == AttendanceStatus.late,
        )
        .length;
    final attendanceRate = eligibleAttendance.isEmpty
        ? null
        : attendedCount / eligibleAttendance.length * 100;
    final subjectById = {for (final subject in subjects) subject.id: subject};
    final termById = {for (final term in terms) term.id: term};

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'Student Performance Portal - Report Card',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Student: ${child.displayName}'),
          pw.Text('Email: ${child.email}'),
          pw.Text('Generated: ${DateTime.now().toIso8601String()}'),
          pw.SizedBox(height: 14),
          pw.Text(
            'Term summaries',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (sortedTerms.isEmpty)
            pw.Text('No academic terms are configured.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Term', 'Average', 'GPA'],
              data: [
                for (final term in sortedTerms)
                  _termSummaryRow(
                    term,
                    GradeCalculator.weightedAverage(
                      grades.where((grade) => grade.termId == term.id),
                    ),
                  ),
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.indigo100,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.all(5),
            ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Attendance: ${attendanceRate == null ? 'No records' : '${attendanceRate.toStringAsFixed(1)}% ($attendedCount/${eligibleAttendance.length} days attended)'}',
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Grades',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (sortedGrades.isEmpty)
            pw.Text('No grades have been recorded.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Term', 'Subject', 'Assessment', 'Score'],
              data: [
                for (final grade in sortedGrades)
                  [
                    termById[grade.termId]?.name ?? grade.termId,
                    subjectById[grade.subjectId]?.name ?? grade.subjectId,
                    grade.assessmentType,
                    '${grade.score.toStringAsFixed(1)} / ${grade.maxScore.toStringAsFixed(1)}',
                  ],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.indigo100,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellPadding: const pw.EdgeInsets.all(4),
            ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Attendance record',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (sortedAttendance.isEmpty)
            pw.Text('No attendance records have been recorded.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Date', 'Status'],
              data: [
                for (final record in sortedAttendance)
                  [
                    record.date.toLocal().toIso8601String().substring(0, 10),
                    record.status.name,
                  ],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.indigo100,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.all(5),
            ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Teacher remarks',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (sortedRemarks.isEmpty)
            pw.Text('No teacher remarks have been recorded.')
          else
            ...sortedRemarks.map(
              (remark) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(
                  '${remark.createdAt.toLocal().toIso8601String().substring(0, 10)} - ${remark.content}',
                ),
              ),
            ),
        ],
      ),
    );
    return document.save();
  }

  static List<String> _termSummaryRow(Term term, double? average) => [
    term.name,
    average == null ? 'No grades' : '${average.toStringAsFixed(1)}%',
    average == null
        ? '-'
        : '${GradeCalculator.gpaForPercentage(average).toStringAsFixed(1)} / 4.0',
  ];
}
