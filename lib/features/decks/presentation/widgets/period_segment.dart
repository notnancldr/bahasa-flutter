import 'package:flutter/material.dart';

class PeriodSegment extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  const PeriodSegment({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      selected: isSelected,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: isSelected
              ? colors.primaryContainer
              : Colors.transparent,
          foregroundColor: isSelected
              ? colors.onPrimaryContainer
              : colors.onSurfaceVariant,
          minimumSize: const Size.fromHeight(36),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          textStyle: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
