import 'package:bahasa/core/constants/language_options.dart';
import 'package:bahasa/core/localization/locale_cubit.dart';
import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/basa_splash.dart';
import 'package:bahasa/features/login/presentation/widgets/security_footnote.dart';
import 'package:bahasa/features/login/presentation/widgets/welcome/option_card.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :c, :t) = WidgetVars.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 496),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: PopupMenuButton<String>(
                        tooltip: l.newProfile_step_language_title,
                        initialValue: language,
                        onSelected: context.read<LocaleCubit>().previewLanguage,
                        itemBuilder: (_) => [
                          for (final option in kAppUiLanguageOptions)
                            CheckedPopupMenuItem(
                              value: option.code,
                              checked: option.code == language,
                              child: Text(option.name),
                            ),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Symbols.language, size: 22),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  l.languageName(language),
                                  style: t.bodyMedium,
                                ),
                              ),
                              const Icon(Symbols.expand_more),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                    child: Column(
                      children: [
                        const Spacer(),
                        const BasaCardMark(),
                        const SizedBox(height: 28),
                        Text(
                          l.welcome_startUsing,
                          textAlign: TextAlign.center,
                          style: t.displayLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l.welcome_description,
                          style: t.bodyLarge?.copyWith(
                            color: c.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 36),
                        OptionCard(
                          primary: true,
                          icon: Symbols.person_add_rounded,
                          route: AppRoutes.loginNew,
                          title: l.welcome_newProfile_title,
                          description: l.welcome_newProfile_description,
                        ),
                        if (!kIsWeb) ...[
                          const SizedBox(height: 12),
                          OptionCard(
                            icon: Symbols.move_to_inbox,
                            route: AppRoutes.loginTransfer,
                            title: l.welcome_transfer_title,
                            description: l.welcome_transfer_description,
                          ),
                        ],
                        const SizedBox(height: 32),
                        const Spacer(),
                        const SecurityFootnote(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
