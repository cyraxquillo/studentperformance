import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class StatTile extends StatelessWidget {
  const StatTile({
    required this.label,
    required this.value,
    required this.icon,
    super.key,
    this.caption,
    this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? caption;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? Theme.of(context).colorScheme.primary;
    final valueMatch = RegExp(r'^(-?\d+(?:\.\d+)?)(.*)$').firstMatch(value);
    final number = valueMatch?.group(1);
    final decimalPlaces = number != null && number.contains('.')
        ? number.split('.').last.length
        : 0;
    final animatedValue = valueMatch == null
        ? Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w800),
          )
        : TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: double.parse(number!)),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, current, child) => Text(
              '${current.toStringAsFixed(decimalPlaces)}${valueMatch.group(2)}',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w800),
            ),
          );
    return Semantics(
      label: '$label: $value${caption == null ? '' : ', $caption'}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 140),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const Spacer(),
            animatedValue,
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            if (caption != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                caption!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
