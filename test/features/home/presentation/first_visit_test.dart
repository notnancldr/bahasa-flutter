import 'package:bahasa/core/storage/home_tour_preference.dart';
import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/core/widgets/basa_splash.dart';
import 'package:bahasa/core/widgets/main_scaffold.dart';
import 'package:bahasa/features/home/domain/entities/home_dashboard.dart';
import 'package:bahasa/features/home/presentation/pages/home_page.dart';
import 'package:bahasa/features/settings/data/datasources/profile_local_data_source.dart';
import 'package:bahasa/features/settings/data/models/user_profile_model.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

GoRouter _router() => GoRouter(
  routes: [
    StatefulShellRoute(
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const HomePage(
                state: HomeDashboard(streakCount: 0, hasDecks: false),
              ),
            ),
          ],
        ),
        for (final path in ['/multiplayer', '/deck', '/settings'])
          StatefulShellBranch(
            routes: [
              GoRoute(path: path, builder: (_, _) => const SizedBox.shrink()),
            ],
          ),
      ],
      builder: (_, _, shell) => shell,
      navigatorContainerBuilder: (_, shell, children) =>
          MainScaffold(navigationShell: shell, children: children),
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'NunitoSans',
    )..addFont(rootBundle.load('fonts/NunitoSans-Regular.ttf'))).load();
  });
  for (final language in ['id', 'en']) {
    testWidgets('First visit, skip, replay and finish in $language', (
      tester,
    ) async {
      final id = language == 'id';
      tester.view.physicalSize = id
          ? const Size(320, 550)
          : const Size(686, 340);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final profiles = ProfileLocalDataSourceImpl();
      final profile = UserProfileModel(
        username: 'tester',
        defaultLanguage: language,
      );
      await profiles.saveProfile(profile);
      expect(await HomeTourPreference.isPending(), isTrue);

      final router = _router();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: id ? AppTheme.light : AppTheme.dark,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: !id),
            child: BasaSplash(child: child!),
          ),
        ),
      );
      expect(find.byType(BasaCardMark), id ? findsOneWidget : findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(BasaCardMark), findsNothing);
      expect(find.text('1/3'), findsOneWidget);

      Future<void> press(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await press(id ? 'Lewati' : 'Skip');
      expect(await HomeTourPreference.isPending(), isFalse);
      expect(find.text('1/3'), findsNothing);
      await profiles.saveProfile(profile);
      expect(await HomeTourPreference.isPending(), isFalse);

      final replay = find.byTooltip(id ? 'Lihat panduan' : 'Show tour');
      await tester.ensureVisible(replay);
      await tester.pumpAndSettle();
      await tester.tap(replay);
      await tester.pumpAndSettle();
      expect(find.text('1/3'), findsOneWidget);
      final next = id ? 'Lanjut' : 'Next';
      await press(next);
      expect(find.text('2/3'), findsOneWidget);
      await press(next);
      expect(find.text('3/3'), findsOneWidget);
      await press('OK');
      expect(find.text('3/3'), findsNothing);
      expect(
        find.text(id ? 'Simpan dan belajar' : 'Save and study'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
