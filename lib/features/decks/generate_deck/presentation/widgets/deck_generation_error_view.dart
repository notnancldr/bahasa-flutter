import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Error view for a failed deck generation and its safe recovery actions.
class DeckGenerationErrorView extends StatelessWidget {
  const DeckGenerationErrorView({
    super.key,
    required this.errorMessage,
    required this.onBackToHome,
    this.onSettings,
    this.onTryAnotherModel,
    this.onChooseKey,
    this.onAddKey,
    this.onSavePartial,
    this.onDiscardDraft,
    this.readyCardCount = 0,
    this.requestUncertain = false,
  });

  final String errorMessage;
  final VoidCallback onBackToHome;
  final VoidCallback? onSettings;
  final VoidCallback? onTryAnotherModel;
  final VoidCallback? onChooseKey;
  final VoidCallback? onAddKey;
  final VoidCallback? onSavePartial;
  final VoidCallback? onDiscardDraft;
  final int readyCardCount;
  final bool requestUncertain;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 32),
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: c.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Symbols.error, size: 36, color: c.error),
                ),
                const SizedBox(height: 24),
                Text(
                  l.deck_gen_error_title,
                  style: t.titleMedium?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: c.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: c.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.outlineVariant),
                  ),
                  child: Text(
                    errorMessage.isNotEmpty
                        ? errorMessage
                        : l.deck_gen_error_subtitle,
                    style: t.bodySmall?.copyWith(
                      color: c.onSurfaceVariant,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.start,
                  ),
                ),
                if (requestUncertain)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                    child: Text(
                      l.ai_uncertain,
                      style: t.bodySmall?.copyWith(color: c.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        if (onTryAnotherModel != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: onTryAnotherModel,
                child: Text(l.deck_gen_error_try_model),
              ),
            ),
          ),
        if (onChooseKey != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onChooseKey,
                child: Text(l.deck_gen_error_choose_key),
              ),
            ),
          ),
        if (onAddKey != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextButton(
              onPressed: onAddKey,
              child: Text(l.deck_gen_error_add_key),
            ),
          ),
        if (onSavePartial != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onSavePartial,
                child: Text(l.deck_gen_error_save_partial(readyCardCount)),
              ),
            ),
          ),
        if (onDiscardDraft != null)
          TextButton(
            onPressed: onDiscardDraft,
            child: Text(l.deck_gen_draft_discard),
          ),
        if (onSettings != null)
          TextButton(onPressed: onSettings, child: Text(l.settings_ai_title)),
        EmbossedButton(
          l.deck_back_to_home,
          onPressed: onBackToHome,
          trailingIcon: Symbols.home,
        ),
      ],
    );
  }
}
