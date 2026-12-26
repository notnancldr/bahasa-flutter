import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/features/home/domain/entities/starter_deck.dart';
import 'package:bahasa/features/home/home_dependencies.dart';
import 'package:bahasa/features/home/presentation/bloc/home_bloc.dart';
import 'package:bahasa/features/home/presentation/bloc/home_event.dart';
import 'package:bahasa/features/home/presentation/bloc/starter_deck_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class StarterLesson extends StatelessWidget {
  const StarterLesson({
    super.key,
    required this.actionKey,
    required this.onAdd,
  });
  final GlobalKey actionKey;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    final learnEnglish = Localizations.localeOf(context).languageCode == 'id';
    final sample = StarterDeck.phrases.first;
    final compact = MediaQuery.sizeOf(context).height < 600;
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Transform.rotate(
                  angle: -.075,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.secondary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  vertical: compact ? 12 : 24,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceContainerLowest,
                  border: Border.all(color: c.outlineVariant),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Icon(Icons.wb_sunny_outlined, color: c.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text(
                      learnEnglish ? sample.en : sample.id,
                      style: t.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      learnEnglish ? sample.id : sample.en,
                      style: t.labelLarge,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 18 : 28),
        Text(
          l.home_starterTitle,
          style: t.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          l.home_starterHint,
          style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: compact ? 16 : 22),
        BlocProvider(
          create: (_) => HomeDependencies.createStarterDeckCubit(),
          child: BlocBuilder<StarterDeckCubit, StarterDeckStatus>(
            builder: (context, status) {
              final busy =
                  status == StarterDeckStatus.saving ||
                  status == StarterDeckStatus.saved;
              return Column(
                children: [
                  if (status == StarterDeckStatus.failed)
                    Semantics(
                      liveRegion: true,
                      child: Text(l.home_starterError),
                    ),
                  EmbossedButton(
                    busy ? l.home_starterSaving : l.home_starterAction,
                    key: actionKey,
                    leadingIcon: Icons.play_arrow_rounded,
                    onPressed: busy
                        ? null
                        : () async {
                            final id = await context
                                .read<StarterDeckCubit>()
                                .start(
                                  learnEnglish: learnEnglish,
                                  title: l.home_starterTitle,
                                );
                            if (id == null || !context.mounted) return;
                            final home = context.read<HomeBloc?>();
                            if (StatefulNavigationShell.maybeOf(context)
                                    ?.currentIndex ==
                                0) {
                              await context.push(
                                AppRoutes.deckFlashcardPath(id),
                              );
                            }
                            if (home != null && !home.isClosed) {
                              home.add(const RefreshHomeDashboardEvent());
                            }
                          },
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: busy ? null : onAdd,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l.home_addOther),
                    style: TextButton.styleFrom(foregroundColor: c.onSurface),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
