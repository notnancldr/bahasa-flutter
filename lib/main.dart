import 'package:bahasa/features/decks/generate_deck/presentation/widgets/chunk_progress_card.dart';

import 'dart:async';

import 'package:bahasa/features/voice/voice_jobs.dart';
import 'package:bahasa/features/voice/voice_ui.dart';
import 'package:bahasa/core/localization/locale_cubit.dart';
import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/core/widgets/basa_splash.dart';
import 'package:bahasa/features/decks/decks_dependencies.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/bloc/generate_deck_event.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/bloc/generate_deck_state.dart';
import 'package:bahasa/features/settings/presentation/bloc/online_ai_cubit.dart';
import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/bloc/generate_deck_bloc.dart';
import 'package:bahasa/features/multiplayer/multiplayer_dependencies.dart';
import 'package:bahasa/features/multiplayer/presentation/bloc/multiplayer_bloc.dart';
import 'package:bahasa/features/settings/presentation/bloc/account/account_bloc.dart';
import 'package:bahasa/features/settings/presentation/bloc/account/account_event.dart';
import 'package:bahasa/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:bahasa/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:bahasa/features/settings/presentation/bloc/theme/theme_state.dart';
import 'package:bahasa/features/settings/settings_dependencies.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/router/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const AppBootstrap());
}

/// Wires up repositories and app-wide blocs before the app itself is built.
class AppBootstrap extends StatelessWidget {
  const AppBootstrap({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              LocaleCubit(SettingsDependencies.createProfileRepository()),
        ),
        BlocProvider(
          create: (_) =>
              SettingsDependencies.createThemeBloc()
                ..add(const LoadThemeEvent()),
        ),
        BlocProvider<AccountBloc>(
          create: (_) =>
              SettingsDependencies.createAccountBloc()
                ..add(const LoadAccountEvent()),
        ),
        BlocProvider<MultiplayerBloc>(
          create: (_) => MultiplayerDependencies.createMultiplayerBloc(),
        ),
        BlocProvider<GenerateDeckBloc>(
          create: (_) => DecksDependencies.createGenerateDeckBloc(),
        ),
      ],
      child: const BahasaApp(),
    );
  }
}

class BahasaApp extends StatefulWidget {
  const BahasaApp({super.key});

  @override
  State<BahasaApp> createState() => _BahasaAppState();
}

class _BahasaAppState extends State<BahasaApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter();
    unawaited(VoiceJobs.instance.initialized);
  }

  @override
  void dispose() {
    _appRouter.router.dispose();
    super.dispose();
  }

  void _onGenerationChanged(BuildContext context, GenerateDeckState state) {
    if (state is GenerateDeckSuccessState && state.result.isSuccess) {
      unawaited(VoiceJobs.instance.enqueue(state.result.deckId));
      final result = state.result;
      final l = AppLocalizations.of(context)!;
      final messenger = ScaffoldMessenger.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !messenger.mounted) return;
        messenger.showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: GenerationCount(
              key: ValueKey(result.deckId),
              count: result.cardCount,
              fromZero: true,
              builder: (n) => Text(
                '${result.name} · ${l.deck_gen_saved_count(n)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        );
      });
    }
    if (state is GenerateDeckErrorState) {
      final inWizard =
          _appRouter.router.routeInformationProvider.value.uri.path ==
          AppRoutes.deckGenerate;
      if (inWizard) return;
      final l = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.issue?.message(l) ?? state.errorMessage)),
      );
    } else if (state is! GenerateDeckSuccessState) {
      return;
    }
    context.read<GenerateDeckBloc>().add(const ConfirmGenerationCompleted());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        return BlocBuilder<LocaleCubit, LanguageState>(
          builder: (context, localeState) {
            return MaterialApp.router(
              onGenerateTitle: (context) =>
                  AppLocalizations.of(context)!.appTitle,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: localeState.locale,
              debugShowCheckedModeBanner: false,
              themeMode: themeState.themeMode,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              builder: (context, child) =>
                  BlocListener<GenerateDeckBloc, GenerateDeckState>(
                    listener: _onGenerationChanged,
                    child: BasaSplash(
                      child: VoicePrompts(
                        router: _appRouter.router,
                        child: child!,
                      ),
                    ),
                  ),
              routerConfig: _appRouter.router,
            );
          },
        );
      },
    );
  }
}
