import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum PortalStatus { passing, attention, atRisk, neutral }

class StatusChip extends StatelessWidget {
  const StatusChip({required this.label, required this.status, super.key});

  final String label;
  final PortalStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      PortalStatus.passing => PortalColors.success,
      PortalStatus.attention => PortalColors.warning,
      PortalStatus.atRisk => PortalColors.danger,
      PortalStatus.neutral => Theme.of(context).colorScheme.onSurfaceVariant,
    };

    return Semantics(
      label: '$label, ${status.name.replaceAll('atRisk', 'at risk')} status',
      child: Chip(
        label: Text(label),
        labelStyle: TextStyle(color: color, fontWeight: FontWeight.w700),
        backgroundColor: color.withValues(alpha: .1),
        side: BorderSide(color: color.withValues(alpha: .22)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
