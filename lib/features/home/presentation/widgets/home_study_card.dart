import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/features/decks/deck_details/presentation/bloc/deck_details_bloc.dart';
import 'package:bahasa/features/decks/deck_details/presentation/bloc/deck_details_event.dart';
import 'package:bahasa/features/decks/deck_details/presentation/bloc/deck_details_state.dart';
import 'package:bahasa/features/decks/decks_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeStudyCard extends StatelessWidget {
  const HomeStudyCard({
    super.key,
    required this.deckId,
    required this.title,
    required this.subtitle,
    required this.onContinue,
    this.loadProgress = true,
    this.progressRevision,
  });

  final String deckId, title, subtitle;
  final VoidCallback onContinue;
  final bool loadProgress;
  final Object? progressRevision;

  @override
  Widget build(BuildContext context) {
    if (!loadProgress) return _card(context);
    return BlocProvider(
      key: ValueKey((deckId, progressRevision)),
      create: (_) =>
          DecksDependencies.createDeckDetailsBloc()
            ..add(LoadDeckDetailsEvent(deckId)),
      child: BlocBuilder<DeckDetailsBloc, DeckDetailsState>(
        builder: (context, state) => _card(context, state),
      ),
    );
  }

  Widget _card(BuildContext context, [DeckDetailsState? state]) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final data = state is DeckDetailsLoaded ? state.data : null;
    final total = data?.cards.length ?? 0;
    final learned = data?.learnedCount ?? 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        border: Border.all(color: c.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.home_activeDeck,
            style: t.labelMedium?.copyWith(
              color: c.onSurfaceVariant,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(title, style: t.titleLarge),
          if (total == 0)
            Text(
              subtitle,
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
          if (total > 0) ...[
            const SizedBox(height: 4),
            Text(
              l.deck_learning_progress(learned, total),
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: learned / total,
                minHeight: 8,
                backgroundColor: c.surfaceContainerHighest,
                color: c.primary,
              ),
            ),
          ],
          const SizedBox(height: 14),
          EmbossedButton(
            l.home_continueStudy,
            leadingIcon: Icons.style_outlined,
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: onContinue,
          ),
        ],
      ),
    );
  }
}

class HomeDeckActions extends StatelessWidget {
  const HomeDeckActions({
    super.key,
    required this.onCreate,
    required this.onImport,
  });
  final VoidCallback onCreate, onImport;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    Widget action(IconData icon, String label, VoidCallback callback) =>
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Material(
            color: c.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: c.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              onTap: callback,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(icon, color: c.primary),
                    const SizedBox(width: 12),
                    Expanded(child: Text(label, style: t.titleSmall)),
                    Icon(Icons.chevron_right, color: c.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.home_createOrImport, style: t.titleSmall),
        action(Icons.auto_awesome_outlined, l.home_createWithAi, onCreate),
        action(Icons.folder_open_outlined, l.home_importFile, onImport),
      ],
    );
  }
}
