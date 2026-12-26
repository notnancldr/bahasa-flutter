import 'package:bahasa/core/localization/locale_cubit.dart';
import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/core/widgets/step_page_switcher.dart';
import 'package:bahasa/features/login/domain/enums/login_step_enum.dart';
import 'package:bahasa/features/login/login_dependencies.dart';
import 'package:bahasa/features/login/presentation/bloc/login/login_bloc.dart';
import 'package:bahasa/features/login/presentation/bloc/login/login_event.dart';
import 'package:bahasa/features/login/presentation/bloc/login/login_state.dart';
import 'package:bahasa/features/login/presentation/widgets/login/input_username_step.dart';
import 'package:bahasa/features/login/presentation/widgets/login/login_header.dart';
import 'package:bahasa/features/login/presentation/widgets/login/select_language_step.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginDependencies.createLoginBloc(
        localeCubit: context.read<LocaleCubit>(),
      ),
      child: const LoginView(),
    );
  }
}

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return BlocConsumer<LoginBloc, LoginState>(
      listener: (context, state) {
        if (state is ProfileSavedState) {
          context.go(kIsWeb ? AppRoutes.home : AppRoutes.loginAiSelection);
        }
      },
      builder: (context, state) {
        if (state is! InputState) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final first = state.step == LoginStep.username;
        final bloc = context.read<LoginBloc>();
        final valid = first ? state.isUsernameValid : state.isLanguageValid;
        void advance() {
          FocusScope.of(context).unfocus();
          bloc.add(
            first
                ? SelectDefaultLanguage(language: state.language)
                : SaveProfile(),
          );
        }

        return PopScope(
          canPop: first,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) bloc.add(PreviousStep());
          },
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                LoginHeader(
                                  state: state,
                                  current: first ? 0 : 1,
                                  total: 2,
                                ),
                                const SizedBox(height: 20),
                                StepPageSwitcher(
                                  currentStep: first ? 0 : 1,
                                  child: first
                                      ? InputUsernameStep(
                                          key: const ValueKey('username-step'),
                                          state: state,
                                          onNext: valid ? advance : null,
                                        )
                                      : SelectLanguageStep(
                                          key: const ValueKey('language-step'),
                                          state: state,
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (state.saveFailed)
                          Semantics(
                            liveRegion: true,
                            child: Text(l.newProfile_saveError),
                          ),
                        const SizedBox(height: 16),
                        EmbossedButton(
                          state.saving
                              ? l.newProfile_saving
                              : first
                              ? l.newProfile_nextButton
                              : l.newProfile_saveButton,
                          onPressed: valid && !state.saving ? advance : null,
                          trailingIcon: first
                              ? Icons.arrow_forward_rounded
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
