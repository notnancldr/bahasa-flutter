import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

class SettingsMenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBackgroundColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  final bool border;
  final bool background;

  const SettingsMenuTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBackgroundColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.border = true,
    this.background = true,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:theme, :c, :isDark) = WidgetVars.of(context);
    final cardShape = theme.cardTheme.shape as RoundedRectangleBorder;

    return FilledButton(
      onPressed: onTap,
      style: ButtonStyle(
        overlayColor: WidgetStateProperty.fromMap({
          WidgetState.hovered: c.inverseSurface.withAlpha(10),
        }),
        elevation: WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          border
              ? cardShape
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                  side: BorderSide.none,
                ),
        ),
        backgroundColor: WidgetStatePropertyAll(
          background ? c.surfaceContainerLow : Colors.transparent,
        ),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDark
                    ? Color.alphaBlend(
                        iconColor.withValues(alpha: .18),
                        c.surfaceContainerHigh,
                      )
                    : iconBackgroundColor,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Icon(
                icon,
                color: isDark
                    ? Color.lerp(iconColor, c.onSurface, .65)
                    : iconColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                const Icon(
                  Symbols.chevron_right,
                  size: 20,
                  color: Color(0xFF9EAAB0),
                ),
          ],
        ),
      ),
    );
  }
}
