import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/features/login/presentation/bloc/login/login_bloc.dart';
import 'package:bahasa/features/login/presentation/bloc/login/login_event.dart';
import 'package:bahasa/features/login/presentation/bloc/login/login_state.dart';
import 'package:bahasa/features/login/presentation/widgets/login_step_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class InputUsernameStep extends StatelessWidget {
  final InputState state;
  final VoidCallback? onNext;

  const InputUsernameStep({super.key, required this.state, this.onNext});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    final invalid = state.username.isNotEmpty && !state.isUsernameValid;
    final border = OutlineInputBorder(
      borderSide: BorderSide(color: c.outlineVariant),
      borderRadius: BorderRadius.circular(16),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LoginStepHeader(
          l.newProfile_step_username_title,
          description: l.newProfile_step_username_description,
        ),
        const SizedBox(height: 24),
        TextFormField(
          initialValue: state.username,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          onChanged: (value) =>
              context.read<LoginBloc>().add(InputUsername(username: value)),
          onFieldSubmitted: (_) => onNext?.call(),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.alternate_email, size: 20),
            labelText: l.newProfile_step_username_fieldName,
            floatingLabelStyle: t.bodyMedium,
            hintText: l.newProfile_step_username_fieldPlaceholder,
            helperText: l.newProfile_step_username_fieldHint,
            helperMaxLines: 5,
            errorText: invalid ? l.newProfile_step_username_fieldHint : null,
            errorMaxLines: 5,
            errorStyle: t.bodySmall?.copyWith(color: c.onErrorContainer),
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: BorderSide(color: c.onSurface, width: 2),
            ),
            errorBorder: border.copyWith(
              borderSide: BorderSide(color: c.onErrorContainer),
            ),
            focusedErrorBorder: border.copyWith(
              borderSide: BorderSide(color: c.onErrorContainer, width: 2),
            ),
            fillColor: c.surfaceContainerLowest,
          ),
        ),
      ],
    );
  }
}
