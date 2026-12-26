import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/waiting_dots.dart';
import 'package:bahasa/features/login/presentation/bloc/transfer/transfer_state.dart';
import 'package:bahasa/features/login/presentation/widgets/login_step_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

class ListeningStep extends StatelessWidget {
  final ListeningState state;

  const ListeningStep({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :s, :l) = WidgetVars.of(context);

    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: .start,
        crossAxisAlignment: .start,
        children: [
          LoginStepHeader(
            l.transfer_listening_title,
            description: l.transfer_listening_description,
          ),

          SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Text(l.transfer_listening_address, style: t.bodyMedium),
                  SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 8,
                    children: [
                      SelectableText(state.address, style: t.titleMedium),
                      OutlinedButton(
                        onPressed: () async {
                          final data = ClipboardData(text: state.address);
                          await Clipboard.setData(data);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l.copied),
                              duration: Durations.extralong4,
                            ),
                          );
                        },
                        style: ButtonStyle(
                          foregroundColor: WidgetStateColor.fromMap({
                            WidgetState.any: s.primaryDark,
                          }),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Symbols.content_copy),
                            SizedBox(width: 8),
                            Text(l.copy),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Chip(
                    avatar: Icon(
                      Symbols.qr_code_scanner,
                      size: 16,
                      color: s.primaryDark,
                    ),
                    label: Text(
                      l.transfer_listening_aboveQr,
                      style: t.bodySmall,
                    ),
                    backgroundColor: c.surfaceContainerLow,
                    side: BorderSide.none,
                  ),

                  SizedBox(height: 16),

                  Card.outlined(
                    color: Colors.white,
                    child: SizedBox(
                      height: 152,
                      width: 152,
                      child: PrettyQrView.data(
                        decoration: const PrettyQrDecoration(
                          shape: PrettyQrSmoothSymbol(),
                          quietZone: .pixels(12),
                        ),
                        data: state.address,
                      ),
                    ),
                  ),

                  SizedBox(height: 16),
                  WaitingDots(color: c.primary),
                  SizedBox(height: 16),

                  Text(
                    l.transfer_listening_belowQr,
                    style: t.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 8),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  Icon(
                    Symbols.wifi,
                    size: 16,
                    color: s.primaryDark,
                    weight: 800,
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      l.transfer_listening_note,
                      style: t.labelMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
