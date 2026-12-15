import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../auth/domain/portal_user.dart';
import '../../school/domain/school_models.dart';

class AdminReportExport {
  const AdminReportExport._();

  static String toCsv({
    required List<AppUser> users,
    required List<SchoolClass> classes,
    required List<Grade> grades,
    required List<AttendanceRecord> attendance,
  }) => const CsvEncoder().convert(_rows(users, classes, grades, attendance));

  static Future<Uint8List> toPdf({
    required List<AppUser> users,
    required List<SchoolClass> classes,
    required List<Grade> grades,
    required List<AttendanceRecord> attendance,
  }) async {
    final document = pw.Document();
    final rows = _rows(users, classes, grades, attendance);
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'Student Performance Portal - School Report',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Generated ${DateTime.now().toIso8601String()}'),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: rows.first,
            data: rows.skip(1).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.indigo100,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.all(4),
          ),
        ],
      ),
    );
    return document.save();
  }

  static List<List<String>> _rows(
    List<AppUser> users,
    List<SchoolClass> classes,
    List<Grade> grades,
    List<AttendanceRecord> attendance,
  ) => [
    ['Type', 'Name / ID', 'Role / Class', 'Details'],
    ...users.map(
      (user) => [
        'User',
        user.displayName,
        user.role.label,
        '${user.email} - ${user.isActive ? 'Active' : 'Inactive'}',
      ],
    ),
    ...classes.map(
      (schoolClass) => [
        'Class',
        schoolClass.name,
        schoolClass.section,
        '${schoolClass.academicYear} - ${schoolClass.studentIds.length} students',
      ],
    ),
    ...grades.map(
      (grade) => [
        'Grade',
        grade.studentId,
        grade.classId,
        '${grade.subjectId} - ${grade.score}/${grade.maxScore}',
      ],
    ),
    ...attendance.map(
      (record) => [
        'Attendance',
        record.studentId,
        record.classId,
        '${record.date.toIso8601String().substring(0, 10)} - ${record.status.name}',
      ],
    ),
  ];
}
