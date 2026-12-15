import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class GradeChip extends StatelessWidget {
  const GradeChip({
    required this.score,
    super.key,
    this.maxScore = 100,
    this.label,
  });

  final double score;
  final double maxScore;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final percentage = maxScore > 0 ? score / maxScore * 100 : 0.0;
    final scheme = Theme.of(context).colorScheme;
    final color = percentage >= 80
        ? scheme.primary
        : percentage >= 60
        ? scheme.secondary
        : scheme.error;
    final text = label ?? '${percentage.toStringAsFixed(0)}%';

    return Semantics(
      label: 'Grade $text',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
        ),
      ),
    );
  }
}
