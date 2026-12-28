import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/features/decks/deck_details/domain/entities/deck_card_item.dart';
import 'package:bahasa/features/decks/deck_details/domain/entities/deck_details_data.dart';
import 'package:bahasa/features/decks/deck_details/domain/entities/deck_progress_data.dart';
import 'package:bahasa/features/decks/deck_details/domain/repositories/deck_details_repository.dart';
import 'package:bahasa/features/decks/deck_details/domain/usecases/get_deck_progress_usecase.dart';
import 'package:bahasa/features/decks/deck_details/presentation/bloc/deck_progress_cubit.dart';
import 'package:bahasa/features/decks/deck_details/presentation/pages/deck_progress_page.dart';
import 'package:bahasa/features/decks/deck_details/presentation/widgets/period_detail_bottom_sheet.dart';
import 'package:bahasa/features/decks/deck_details/presentation/widgets/progress_calendar_heatmap.dart';
import 'package:bahasa/features/decks/deck_details/presentation/widgets/weekly_streaks_card.dart';
import 'package:bahasa/features/decks/domain/entities/deck_item.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class ProgressRepository implements DeckDetailsRepository {
  DateTime today = DateTime(2026, 9, 27, 14);
  bool failCards = false;
  final days = <String, DeckPeriodStats>{};
  final ranges = <(DateTime, DateTime)>[];

  ProgressRepository() {
    addDay('2026-09-27', 10, 8);
    addDay('2026-09-24', 4, 0);
    addDay('2026-09-22', 6, 5);
    addDay('2026-09-18', 10, 8);
    addDay('2026-08-31', 5, 3);
    addDay('2025-12-31', 5, 5);
  }

  void addDay(String key, int total, int correct) {
    days[key] = DeckPeriodStats(
      date: DateTime.parse(key),
      activeTimeMs: 120000,
      cardsPracticed: total,
      correctAnswer: correct,
    );
  }

  @override
  Future<DeckDetailsData> getDeckDetails(String deckId) =>
      throw UnimplementedError();

  @override
  Future<DeckProgressData> getDeckProgress(
    String deckId, {
    DateTime? referenceDate,
  }) async {
    return DeckProgressData(
      deck: const DeckItem(
        id: '1',
        name: 'Basa',
        language: 'ja',
        difficulty: 'beginner',
        activeTime: 0,
        createdAt: 0,
        updatedAt: 0,
      ),
      streakCount: 1,
      overallAccuracyPercent: 73,
      dailyStatsByDateKey: days,
      overallWeakestCards: const [],
      referenceDate: today,
    );
  }

  @override
  Future<List<WeakCardSummary>> getWeakestCardsForRange(
    String deckId, {
    required int startEpochMs,
    required int endEpochMs,
  }) async {
    if (failCards) throw StateError('Cards database unavailable');
    ranges.add((
      DateTime.fromMillisecondsSinceEpoch(startEpochMs),
      DateTime.fromMillisecondsSinceEpoch(endEpochMs),
    ));
    return const [
      WeakCardSummary(
        card: DeckCardItem(
          idCard: 'a',
          defaultLanguage: 'Selamat pagi',
          translation: 'Ohayou',
          phoneticLang: '',
          additionalContext: '',
          reps: 4,
          correctAnswer: 2,
          finalScore: 50,
        ),
        wrongCount: 2,
        accuracyPercent: 50,
      ),
    ];
  }
}

Widget progressApp(
  ProgressRepository repository, {
  bool dark = true,
  String locale = 'id',
  double scale = 1,
  DeckProgressMetricType metric = DeckProgressMetricType.accuracy,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: dark ? AppTheme.dark : AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: Locale(locale),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: DeckProgressPage(
      deckId: '1',
      metricType: metric,
      cubit: DeckProgressCubit(
        '1',
        getDeckProgressUseCase: GetDeckProgressUseCase(repository),
      ),
    ),
  );
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late ProgressRepository repository;

  setUp(() {
    repository = ProgressRepository();
  });

  Finder cell(String date) => find.byKey(ValueKey(DateTime.parse(date)));
  Finder detailText(String value) => find.descendant(
    of: find.byType(PeriodDetailBottomSheet),
    matching: find.text(value),
  );

  testWidgets('accuracy opens on the month and shows only the selected day', (
    tester,
  ) async {
    await tester.pumpWidget(progressApp(repository));
    await tester.pumpAndSettle();
    expect(find.text('70%'), findsOneWidget);
    expect(find.text('+10 poin dari bulan lalu (60%)'), findsOneWidget);
    expect(find.text('3/7'), findsOneWidget);
    expect(find.byType(ProgressCalendarHeatmap), findsOneWidget);
    await tapVisible(tester, cell('2026-09-27'));
    expect(detailText('Minggu, 27 September 2026'), findsOneWidget);
    for (final value in ['80%', '10', '8', '2', '2 Menit', 'Ohayou']) {
      expect(detailText(value), findsOneWidget);
    }
    expect(repository.ranges.single, (
      DateTime(2026, 9, 27),
      DateTime(2026, 9, 27, 23, 59, 59, 999),
    ));
    await tapVisible(tester, find.byTooltip('Tutup rincian'));
    await tapVisible(tester, cell('2026-09-26'));
    expect(detailText('Tidak ada latihan pada tanggal ini.'), findsOneWidget);
    expect(find.text('Ohayou'), findsNothing);
    expect(repository.ranges, hasLength(1));
  });

  testWidgets(
    'weekly day opens details and distinguishes zero from no practice',
    (tester) async {
      await tester.pumpWidget(progressApp(repository));
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(WeeklyStreaksCard),
          matching: find.text('Kam'),
        ),
      );
      expect(detailText('Kamis, 24 September 2026'), findsOneWidget);
      expect(detailText('0%'), findsOneWidget);
      expect(repository.ranges.single.$1, DateTime(2026, 9, 24));
    },
  );

  testWidgets(
    'month and year navigation preserve dates across a year boundary',
    (tester) async {
      repository.today = DateTime(2026, 1, 1);
      await tester.pumpWidget(progressApp(repository));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada latihan di bulan ini'), findsOneWidget);
      expect(find.text('73%'), findsNothing);
      await tapVisible(tester, cell('2025-12-31'));
      expect(detailText('100%'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Tutup rincian'));
      await tapVisible(tester, find.byIcon(Icons.chevron_left_rounded));
      expect(find.text('Desember 2025'), findsOneWidget);
      await tapVisible(tester, find.text('Tahun'));
      expect(find.text('2025'), findsOneWidget);
      await tapVisible(tester, find.text('Des'));
      expect(detailText('Desember 2025'), findsOneWidget);
      expect(detailText('100%'), findsOneWidget);
      await tapVisible(tester, find.text('Lihat kalender'));
      expect(cell('2025-12-31'), findsOneWidget);
      expect(repository.ranges, isEmpty);
    },
  );

  testWidgets('English and enlarged text fit a narrow light screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 590);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      progressApp(repository, locale: 'en', dark: false, scale: 1.6),
    );
    await tester.pumpAndSettle();
    expect(find.text('Weekly Streaks'), findsOneWidget);
    await tapVisible(tester, find.text('Year'));
    await tapVisible(tester, find.text('Sep'));
    expect(detailText('70%'), findsOneWidget);
    expect(repository.ranges.single, (
      DateTime(2026, 9),
      DateTime(2026, 9, 30, 23, 59, 59, 999),
    ));
    await tapVisible(tester, find.text('View calendar'));
    await tapVisible(tester, cell('2026-09-24'));
    expect(detailText('0%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('active time still starts on the year tab', (tester) async {
    await tester.pumpWidget(
      progressApp(repository, metric: DeckProgressMetricType.streak),
    );
    await tester.pumpAndSettle();
    expect(find.text('Waktu Aktif'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
    await tapVisible(tester, find.text('Bulan'));
    await tapVisible(tester, cell('2026-09-27'));
    expect(detailText('2 Menit'), findsOneWidget);
  });
  testWidgets('failure to read card logs still leaves the day totals visible', (
    tester,
  ) async {
    repository.failCards = true;
    await tester.pumpWidget(progressApp(repository));
    await tester.pumpAndSettle();
    await tapVisible(tester, cell('2026-09-27'));
    expect(detailText('80%'), findsOneWidget);
    expect(detailText('Daftar kartu belum bisa dimuat.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a leap day and a month without a baseline show real totals', (
    tester,
  ) async {
    repository.today = DateTime(2024, 2, 29);
    repository.days.clear();
    repository.addDay('2024-02-29', 5, 4);
    await tester.pumpWidget(progressApp(repository));
    await tester.pumpAndSettle();
    expect(find.text('4 / 5 Benar'), findsOneWidget);
    expect(find.textContaining('bulan lalu'), findsNothing);
    await tapVisible(tester, cell('2024-02-29'));
    expect(detailText('Kamis, 29 Februari 2024'), findsOneWidget);
    expect(detailText('80%'), findsOneWidget);
  });
}
