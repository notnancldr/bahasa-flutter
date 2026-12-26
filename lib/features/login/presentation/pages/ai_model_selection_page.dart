import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/features/login/login_dependencies.dart';
import 'package:bahasa/features/login/presentation/bloc/ai_onboarding/ai_onboarding_bloc.dart';
import 'package:bahasa/features/login/presentation/bloc/ai_onboarding/ai_onboarding_event.dart';
import 'package:bahasa/features/login/presentation/bloc/ai_onboarding/ai_onboarding_state.dart';
import 'package:bahasa/features/login/presentation/widgets/ai_mode/ai_mode_comparison_card.dart';
import 'package:bahasa/features/settings/presentation/pages/online_ai_page.dart';
import 'package:bahasa/features/settings/settings_dependencies.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AiModelSelectionPage extends StatelessWidget {
  const AiModelSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :c, :t) = WidgetVars.of(context);
    return BlocProvider(
      create: (_) => LoginDependencies.createAiOnboardingBloc(),
      child: BlocConsumer<AiOnboardingBloc, AiOnboardingState>(
        listener: (context, state) {
          if (state is AiOnboardingFinishedState) context.go(AppRoutes.home);
        },
        builder: (context, state) {
          final bloc = context.read<AiOnboardingBloc>();
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: c.primaryContainer,
                          foregroundColor: c.onPrimaryContainer,
                          child: const Icon(Icons.check_rounded, size: 40),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          l.newProfile_complete_title,
                          style: t.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l.ai_mode_choose_subtitle,
                          style: t.bodyLarge?.copyWith(
                            color: c.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                        EmbossedButton(
                          l.ai_skip,
                          onPressed: () => bloc.add(const SkipAiEvent()),
                        ),
                        if (!kIsWeb) ...[
                          const SizedBox(height: 14),
                          EmbossedButton(
                            l.ai_button_start_download,
                            type: EmbossedButtonType.outlined,
                            leadingIcon: Icons.download_rounded,
                            onPressed: () =>
                                context.push(AppRoutes.loginAiDownload),
                          ),
                        ],
                        if (SettingsDependencies.supportsOnlineAi) ...[
                          const SizedBox(height: 12),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: c.onSurface,
                            ),
                            onPressed: () async {
                              final saved = await OnlineAiPage.open(
                                context,
                                SettingsDependencies.onlineAi,
                              );
                              if (saved && context.mounted) {
                                bloc.add(const ChooseOnlineAiEvent());
                              }
                            },
                            child: Text(l.ai_button_continue_online),
                          ),
                          const AiModeComparisonCard(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
