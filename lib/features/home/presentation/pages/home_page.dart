import 'package:bahasa/core/router/app_router.dart';
import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/basa_app_logo.dart';
import 'package:bahasa/core/widgets/main_scaffold.dart';
import 'package:bahasa/features/decks/presentation/widgets/add_deck_method_modal.dart';
import 'package:bahasa/features/home/home_dependencies.dart';
import 'package:bahasa/features/home/presentation/bloc/home_bloc.dart';
import 'package:bahasa/features/home/domain/entities/home_dashboard.dart';
import 'package:bahasa/features/home/presentation/bloc/home_event.dart';
import 'package:bahasa/features/home/presentation/bloc/home_state.dart';
import 'package:bahasa/features/home/presentation/widgets/home_tour.dart';
import 'package:bahasa/features/home/presentation/widgets/recent_activity_tile.dart';
import 'package:bahasa/features/home/presentation/widgets/review_recommendation_card.dart';
import 'package:bahasa/features/home/presentation/widgets/starter_lesson.dart';
import 'package:bahasa/features/home/presentation/widgets/streak_section.dart';
import 'package:bahasa/features/home/presentation/widgets/streak_ignition_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

/// The primary landing screen of the Bahasa app displaying live database metrics.
class HomePage extends StatelessWidget {
  /// Optional dashboard state override (e.g. for testing or previews).
  final HomeDashboard? state;

  /// Optional bloc override for testing.
  final HomeBloc? bloc;

  const HomePage({super.key, this.state, this.bloc});

  @override
  Widget build(BuildContext context) {
    if (state != null) {
      return Scaffold(
        body: SafeArea(child: _HomeDashboardView(dashboard: state!)),
      );
    }

    return BlocProvider(
      create: (_) =>
          (bloc ?? HomeDependencies.createHomeBloc())
            ..add(const LoadHomeDashboardEvent()),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> with RouteAware {
  int? _lastBranchIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      AppRouter.routeObserver.subscribe(this, route);
    }

    final shell = StatefulNavigationShell.maybeOf(context);
    if (shell != null) {
      final currentBranch = shell.currentIndex;
      if (_lastBranchIndex != null &&
          _lastBranchIndex != currentBranch &&
          currentBranch == 0) {
        context.read<HomeBloc?>()?.add(const RefreshHomeDashboardEvent());
      }
      _lastBranchIndex = currentBranch;
    }
  }

  @override
  void dispose() {
    AppRouter.routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    context.read<HomeBloc?>()?.add(const RefreshHomeDashboardEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) {
            return switch (state) {
              HomeInitial() ||
              HomeLoading() => const Center(child: CircularProgressIndicator()),
              HomeLoaded(:final dashboard, :final streakIgnitionFrom) =>
                RefreshIndicator(
                  onRefresh: () async {
                    context.read<HomeBloc>().add(
                      const RefreshHomeDashboardEvent(),
                    );
                  },
                  child: _HomeDashboardView(
                    dashboard: dashboard,
                    streakIgnitionFrom: streakIgnitionFrom,
                  ),
                ),
              HomeError() => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        WidgetVars.of(context).l.home_loadError,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => context.read<HomeBloc>().add(
                          const LoadHomeDashboardEvent(),
                        ),
                        child: Text(WidgetVars.of(context).l.tryAgain),
                      ),
                    ],
                  ),
                ),
              ),
            };
          },
        ),
      ),
    );
  }
}

class _HomeDashboardView extends StatefulWidget {
  final HomeDashboard dashboard;
  final int? streakIgnitionFrom;

  const _HomeDashboardView({required this.dashboard, this.streakIgnitionFrom});

  @override
  State<_HomeDashboardView> createState() => _HomeDashboardViewState();
}

class _HomeDashboardViewState extends State<_HomeDashboardView> {
  final _study = GlobalKey();
  final _streak = GlobalKey();
  int? _ignitionFrom;
  String? _playedIgnitionDay;
  bool _showIgnition = false;

  @override
  void didUpdateWidget(_HomeDashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final from = widget.streakIgnitionFrom;
    if (from == null || MediaQuery.disableAnimationsOf(context)) return;
    final now = DateTime.now();
    final key = '${now.year}-${now.month}-${now.day}';
    if (_playedIgnitionDay == key) return;
    _playedIgnitionDay = key;
    _ignitionFrom = from;
    _showIgnition = true;
  }

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final dashboard = widget.dashboard;

    return Stack(
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const BasaAppLogo(size: 36, borderRadius: 10),
                      const SizedBox(width: 8),
                      Expanded(child: Text(l.appTitle, style: t.titleMedium)),
                      if (MainScaffold.deckTabOf(context) != null)
                        HomeTourButton(
                          study: _study,
                          streak: _streak,
                          hasDecks: dashboard.hasDecks,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  StreakSection(
                    key: _streak,
                    streakCount: dashboard.streakCount,
                    activeDate: dashboard.activeDate,
                    onTap: () {
                      context.push(AppRoutes.deckHistory);
                    },
                  ),

                  if (!dashboard.hasDecks) ...[
                    SizedBox(
                      height: MediaQuery.sizeOf(context).height < 600 ? 20 : 36,
                    ),
                    StarterLesson(
                      actionKey: _study,
                      onAdd: () {
                        AddDeckMethodModal.show(
                          context,
                          onSelectGenerate: () {
                            context.push(AppRoutes.deckGenerate);
                          },
                          onSelectImport: () {
                            context.push(AppRoutes.deckImport);
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    const SizedBox(height: 28),

                    // Review Recommendation Card (e.g. Least Active Deck)
                    if (dashboard.recommendation
                        case final recommendation?) ...[
                      ReviewRecommendationCard(
                        actionKey: _study,
                        tag: l.home_rarelyStudied,
                        title: recommendation.title,
                        subtitle: switch (recommendation.daysSinceStudy) {
                          null => l.home_neverStudied,
                          <= 0 => l.home_lastStudiedToday,
                          1 => l.home_lastStudiedYesterday,
                          final days => l.home_lastStudiedDaysAgo(days),
                        },
                        onReview: () async {
                          final homeBloc = context.read<HomeBloc?>();
                          await context.push(
                            AppRoutes.deckDetailsPath(recommendation.id),
                          );
                          homeBloc?.add(const RefreshHomeDashboardEvent());
                        },
                      ),
                      const SizedBox(height: 28),
                    ],

                    // Recent Activities Section
                    if (dashboard.recentActivities.isNotEmpty) ...[
                      Text(
                        l.home_recentActivityTitle,
                        style: t.titleMedium?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: c.onSurface,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: dashboard.recentActivities.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = dashboard.recentActivities[index];
                          final (icon, color) = switch (index % 4) {
                            0 => (Symbols.style, c.primary),
                            1 => (Symbols.translate, c.tertiary),
                            2 => (Symbols.format_quote, c.secondary),
                            _ => (Symbols.auto_stories, c.primary),
                          };
                          return RecentActivityTile(
                            title: item.title,
                            subtitle: l.home_recentActivitySubtitle(
                              item.cardsCount,
                              item.timeValue,
                              item.timeUnit,
                            ),
                            icon: icon,
                            color: color,
                            onTap: () async {
                              final homeBloc = context.read<HomeBloc?>();
                              await context.push(
                                AppRoutes.deckDetailsPath(item.id),
                              );
                              homeBloc?.add(const RefreshHomeDashboardEvent());
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
        if (_showIgnition && _ignitionFrom != null)
          Positioned.fill(
            child: StreakIgnitionOverlay(
              oldCount: _ignitionFrom!,
              newCount: dashboard.streakCount,
              semanticLabel: l.home_streakDays(dashboard.streakCount),
              onComplete: () {
                if (mounted) setState(() => _showIgnition = false);
              },
            ),
          ),
      ],
    );
  }
}
