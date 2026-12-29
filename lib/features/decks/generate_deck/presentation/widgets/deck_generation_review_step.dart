import 'package:bahasa/features/voice/voice_jobs.dart';
import 'package:bahasa/features/voice/voice_ui.dart';
import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../bloc/generate_deck_state.dart';

/// Review summary step allowing the user to review choices and jump back to edit.
class DeckGenerationReviewStep extends StatelessWidget {
  final GenerateDeckWizardState state;
  final ValueChanged<int> onEditStep;
  final ValueChanged<int> onCreateDeck;
  final VoidCallback onCancel;
  final TextEditingController countController;
  final AiConnection? connection;

  const DeckGenerationReviewStep({
    super.key,
    required this.state,
    required this.onEditStep,
    required this.onCreateDeck,
    required this.onCancel,
    required this.countController,
    this.connection,
  });

  String _formatDifficulty(String diff, WidgetVars v) {
    return switch (diff) {
      'beginner' => v.l.deck_gen_diff_beginner,
      'intermediate' => v.l.deck_gen_diff_intermediate,
      'expert' => v.l.deck_gen_diff_expert,
      _ => diff,
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: countController,
    builder: (context, _) => _buildReview(context),
  );

  Widget _buildReview(BuildContext context) {
    final v = WidgetVars.of(context);
    final WidgetVars(:c, :t, :l) = v;

    final langName = l.languageName(state.language);
    final diffLabel = _formatDifficulty(state.difficulty, v);
    final descText = state.description.isEmpty ? '-' : state.description;
    final target = int.tryParse(countController.text.trim(), radix: 10);
    final valid = target != null && target > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              const SizedBox(height: 12),
              Text(
                l.deck_gen_review_title,
                style: t.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: c.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l.deck_gen_review_desc,
                style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 24),

              TextField(
                controller: countController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                selectAllOnFocus: true,
                decoration: InputDecoration(
                  labelText: l.deck_gen_card_count,
                  prefixIcon: const Icon(Symbols.style),
                  errorText: valid ? null : l.deck_gen_card_count_error,
                  errorMaxLines: 2,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final count in [10, 25, 50, 100])
                    ChoiceChip(
                      label: Text('$count'),
                      selected: target == count,
                      showCheckmark: false,
                      onSelected: (_) {
                        countController.text = '$count';
                        FocusScope.of(context).unfocus();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (connection case final ai?) ...[
                Text(
                  '${ai.provider.label} · ${ai.model.id}',
                  style: t.titleSmall,
                ),
                const SizedBox(height: 6),
                if (valid)
                  Text(
                    l.ai_disclosure(state.toRequest(target, ai).maxRequests),
                  ),
                if (ai.provider == AiProvider.openRouter) Text(l.ai_forwarded),
                const SizedBox(height: 16),
              ],
              if (supportsVoice) VoiceSelection(language: state.language),
              // Summary Container Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.outline),
                ),
                child: Column(
                  children: [
                    _ReviewRow(
                      badgeBg: AppColors.secondary,
                      iconColor: const Color(0xFF7C2D12),
                      icon: Symbols.title,
                      label: l.deck_gen_name_label,
                      value: state.name,
                      onEdit: () => onEditStep(0),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: c.outlineVariant,
                      ),
                    ),
                    _ReviewRow(
                      badgeBg: AppColors.tertiary,
                      iconColor: const Color(0xFF5B21B6),
                      icon: Symbols.public,
                      label: l.deck_gen_country_title,
                      value: langName,
                      onEdit: () => onEditStep(1),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: c.outlineVariant,
                      ),
                    ),
                    _ReviewRow(
                      badgeBg: AppColors.secondary,
                      iconColor: const Color(0xFF7C2D12),
                      icon: Symbols.bar_chart,
                      label: l.deck_gen_diff_title,
                      value: diffLabel,
                      onEdit: () => onEditStep(2),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: c.outlineVariant,
                      ),
                    ),
                    _ReviewRow(
                      badgeBg: AppColors.tertiary,
                      iconColor: const Color(0xFF5B21B6),
                      icon: Symbols.description,
                      label: l.deck_gen_desc_title,
                      value: descText,
                      onEdit: () => onEditStep(3),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
        EmbossedButton(
          l.deck_gen_create_button,
          onPressed: valid ? () => onCreateDeck(target) : null,
        ),
        const SizedBox(height: 12),

        // Secondary: Batal
        EmbossedButton(
          l.deck_gen_cancel_button,
          onPressed: onCancel,
          type: EmbossedButtonType.outlined,
        ),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final Color badgeBg;
  final Color iconColor;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onEdit;

  const _ReviewRow({
    required this.badgeBg,
    required this.iconColor,
    required this.icon,
    required this.label,
    required this.value,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :s, :l) = WidgetVars.of(context);

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: t.labelSmall?.copyWith(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: t.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: c.onSurface,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onEdit,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            l.deck_gen_review_change,
            style: t.labelMedium?.copyWith(
              color: s.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
