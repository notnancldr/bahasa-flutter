import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/features/home/domain/entities/home_activity.dart';
import 'package:bahasa/features/home/domain/entities/home_dashboard.dart';
import 'package:bahasa/features/home/presentation/pages/home_page.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final language in ['en', 'id']) {
    testWidgets('Home renders study recommendations in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          theme: language == 'en' ? AppTheme.light : AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HomePage(
            state: HomeDashboard(
              streakCount: 1,
              hasDecks: true,
              recommendation: ReviewRecommendationItem(
                id: 'sample',
                title: 'Kata kerja',
                daysSinceStudy: null,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          language == 'en' ? 'Never studied.' : 'Belum pernah dipelajari.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Home stays readable on a compact screen in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          theme: language == 'en' ? AppTheme.light : AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const HomePage(
            state: HomeDashboard(
              streakCount: 12,
              hasDecks: true,
              recommendation: ReviewRecommendationItem(
                id: 'sample',
                title: 'Japanese Cyber Security Vocabulary - Intermediate',
                daysSinceStudy: 2,
              ),
              recentActivities: [
                RecentActivityItem(
                  id: 'sample',
                  title: 'Japanese Cyber Security Vocabulary - Intermediate',
                  cardsCount: 25,
                  timeValue: 2,
                  timeUnit: 'hoursAgo',
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.textContaining('12'), findsWidgets);
      expect(
        find.text('Japanese Cyber Security Vocabulary - Intermediate'),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
