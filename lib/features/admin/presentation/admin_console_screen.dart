import 'package:flutter/material.dart';

import 'admin_announcements_panel.dart';
import 'admin_classes_panel.dart';
import 'admin_insights_panel.dart';
import 'admin_people_panel.dart';
import 'admin_reports_panel.dart';

class AdminConsoleScreen extends StatelessWidget {
  const AdminConsoleScreen({required this.section, super.key});

  final String section;

  @override
  Widget build(BuildContext context) => switch (section) {
    'people' => const AdminPeoplePanel(),
    'classes' => const AdminClassesPanel(),
    'insights' => const AdminInsightsPanel(),
    'announcements' => const AdminAnnouncementsPanel(),
    'reports' => const AdminReportsPanel(),
    _ => const AdminInsightsPanel(),
  };
}
