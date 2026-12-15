import 'package:flutter/material.dart';

enum TrendDirection { up, down, steady }

class TrendArrow extends StatelessWidget {
  const TrendArrow({
    required this.direction,
    super.key,
    this.changePercent,
    this.label,
  });

  final TrendDirection direction;
  final double? changePercent;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color, directionLabel) = switch (direction) {
      TrendDirection.up => (Icons.trending_up_rounded, scheme.primary, 'up'),
      TrendDirection.down => (
        Icons.trending_down_rounded,
        scheme.error,
        'down',
      ),
      TrendDirection.steady => (
        Icons.trending_flat_rounded,
        scheme.onSurfaceVariant,
        'steady',
      ),
    };
    final value = changePercent == null
        ? null
        : '${changePercent!.abs().toStringAsFixed(1)}%';
    final text = label ?? value ?? directionLabel;

    return Semantics(
      label: 'Trend $directionLabel${value == null ? '' : ', $value change'}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
