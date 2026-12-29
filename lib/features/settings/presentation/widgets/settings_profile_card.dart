import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/features/settings/presentation/bloc/account/account_bloc.dart';
import 'package:bahasa/features/settings/presentation/bloc/account/account_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

class SettingsProfileCard extends StatelessWidget {
  final VoidCallback onManageProfile;

  const SettingsProfileCard({super.key, required this.onManageProfile});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:theme, :c, :l) = WidgetVars.of(context);

    return BlocBuilder<AccountBloc, AccountState>(
      builder: (context, state) {
        final profile = state.profile;
        final username = (profile != null && profile.username.trim().isNotEmpty)
            ? profile.username
            : 'Unknown';

        return Card(
          color: c.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: c.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Symbols.person,
                    color: c.primary,
                    size: 26,
                    fill: 1.0,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.settings_activeStudent,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: c.onSurfaceVariant,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: onManageProfile,
                  iconAlignment: IconAlignment.end,
                  icon: Icon(
                    Symbols.arrow_forward,
                    size: 14,
                    color: c.primary,
                    weight: 600,
                  ),
                  label: Text(
                    l.settings_manageProfile,
                    style: TextStyle(
                      color: c.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.primaryContainer,
                    foregroundColor: c.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
