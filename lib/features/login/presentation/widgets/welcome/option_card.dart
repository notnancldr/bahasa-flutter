import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OptionCard extends StatelessWidget {
  final bool primary;
  final IconData icon;
  final String route;
  final String title;
  final String description;

  const OptionCard({
    super.key,
    this.primary = false,
    required this.icon,
    required this.route,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t) = WidgetVars.of(context);
    final ink = primary ? c.onPrimaryContainer : c.onSurface;
    return Semantics(
      button: true,
      child: Material(
        color: primary ? c.primaryContainer : c.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          side: primary ? BorderSide.none : BorderSide(color: c.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Row(
              children: [
                Icon(icon, color: ink, size: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.titleMedium?.copyWith(color: ink)),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: t.bodyMedium?.copyWith(
                          color: primary ? ink : c.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, color: ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
