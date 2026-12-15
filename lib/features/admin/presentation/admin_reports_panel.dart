import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/section_header.dart';
import '../application/admin_providers.dart';
import '../application/admin_report_export.dart';

class AdminReportsPanel extends ConsumerStatefulWidget {
  const AdminReportsPanel({super.key});

  @override
  ConsumerState<AdminReportsPanel> createState() => _AdminReportsPanelState();
}

class _AdminReportsPanelState extends ConsumerState<AdminReportsPanel> {
  bool _exporting = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(adminOverviewProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: overview.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorState(
            message: 'Could not load report data: $error',
            onRetry: () => ref.invalidate(adminOverviewProvider),
          ),
          data: (data) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SectionHeader(
                title: 'School reports',
                subtitle:
                    'Export the current users, classes, grades, and attendance',
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current report includes',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${data.users.length} users · ${data.classes.length} classes · ${data.grades.length} grade records · ${data.attendance.length} attendance records',
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            onPressed: _exporting
                                ? null
                                : () => _shareCsv(data),
                            icon: const Icon(Icons.table_view_outlined),
                            label: const Text('Share CSV'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _exporting
                                ? null
                                : () => _sharePdf(data),
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: const Text('Share PDF'),
                          ),
                        ],
                      ),
                      if (_exporting) ...[
                        const SizedBox(height: 16),
                        const LinearProgressIndicator(),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareCsv(AdminOverview data) async {
    final csv = AdminReportExport.toCsv(
      users: data.users,
      classes: data.classes,
      grades: data.grades,
      attendance: data.attendance,
    );
    await _share(
      XFile.fromData(
        utf8.encode(csv),
        mimeType: 'text/csv',
        name: 'student-performance-report.csv',
      ),
      'student-performance-report.csv',
    );
  }

  Future<void> _sharePdf(AdminOverview data) async {
    setState(() {
      _exporting = true;
      _error = null;
    });
    try {
      final bytes = await AdminReportExport.toPdf(
        users: data.users,
        classes: data.classes,
        grades: data.grades,
        attendance: data.attendance,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/pdf',
              name: 'student-performance-report.pdf',
            ),
          ],
          subject: 'Student Performance Portal school report',
          fileNameOverrides: ['student-performance-report.pdf'],
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not share PDF report: $error');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _share(XFile file, String fileName) async {
    setState(() {
      _exporting = true;
      _error = null;
    });
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          subject: 'Student Performance Portal school report',
          fileNameOverrides: [fileName],
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not share report: $error');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }
}
