import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/features/login/presentation/bloc/transfer/transfer_state.dart';
import 'package:bahasa/features/login/presentation/widgets/transfer/non_receive/listening_step.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('receiving address and warning fit a compact screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const address = '192.168.100.120:7000#Z0123456789ABCDE';
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        theme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: ListeningStep(
              state: ListeningState(
                ipHost: '192.168.100.120',
                address: address,
                repeat: 0,
              ),
            ),
          ),
        ),
      ),
    );
    // Start all three staggered dots without waiting for the loop to finish.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(address), findsOneWidget);
    final warning = find.textContaining('TLS');
    await tester.ensureVisible(warning);
    await tester.pump();
    expect(warning.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
