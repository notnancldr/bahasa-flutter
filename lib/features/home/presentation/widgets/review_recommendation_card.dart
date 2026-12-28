import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';

/// Card widget showing a deck recommendation or least active deck
/// with a pill badge, deck title, last studied relative time, and an "Ulas" action button.
class ReviewRecommendationCard extends StatelessWidget {
  /// Category badge label (e.g. 'Jarang Dipelajari').
  final String tag;

  /// Deck title (e.g. 'Tata Bahasa Modul 2').
  final String title;

  /// Relative study time (e.g. 'Terakhir dipelajari 12 hari lalu.').
  final String subtitle;

  /// Callback when the card or 'Ulas' action button is pressed.
  final VoidCallback onReview;
  final GlobalKey? actionKey;

  const ReviewRecommendationCard({
    super.key,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.onReview,
    this.actionKey,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l, :isDark) = WidgetVars.of(context);

    final accent = AppColors.streakDark;
    final cardBgColor = Color.lerp(
      c.surfaceContainerLow,
      accent,
      isDark ? .10 : .07,
    )!;
    final borderColor = Color.lerp(c.outlineVariant, accent, .28)!;
    final tagBgColor = accent.withValues(alpha: isDark ? .16 : .20);
    final tagTextColor = isDark ? AppColors.streakDark : AppColors.mainText;
    final buttonBgColor = accent;
    final buttonTextColor = c.onPrimary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cardBgColor, c.surfaceContainerLow],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? .08 : .10),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tagBgColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: tagTextColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: t.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: c.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: t.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.onSurfaceVariant,
                ),
              ),
            ],
          );

          final button = FilledButton.icon(
            key: actionKey,
            onPressed: onReview,
            iconAlignment: IconAlignment.end,
            icon: Icon(Icons.play_arrow, size: 16, color: buttonTextColor),
            label: Text(l.home_reviewButton),
            style: FilledButton.styleFrom(
              backgroundColor: buttonBgColor,
              foregroundColor: buttonTextColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: const Size(48, 48),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          );

          if (constraints.maxWidth < 280) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                const SizedBox(height: 12),
                Align(alignment: AlignmentDirectional.centerEnd, child: button),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: details),
              const SizedBox(width: 12),
              button,
            ],
          );
        },
      ),
    );
  }
}
