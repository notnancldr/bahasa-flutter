import 'package:bahasa/features/settings/presentation/widgets/connection_feedback.dart';
import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/bloc/generate_deck_state.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/widgets/deck_generation_review_step.dart';
import 'package:bahasa/features/login/presentation/pages/ai_model_selection_page.dart';
import 'package:bahasa/features/settings/data/datasources/online_ai_client.dart';
import 'package:bahasa/features/settings/data/repositories/online_ai_repository_impl.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:bahasa/features/settings/presentation/pages/online_ai_page.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:bahasa/features/decks/presentation/widgets/add_deck_method_modal.dart';
import 'package:bahasa/features/settings/presentation/pages/ai_settings_page.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget app(String locale, Widget page) => MaterialApp(
  theme: AppTheme.dark,
  locale: Locale(locale),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: page,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('connection ring only appears during verification', (
    tester,
  ) async {
    Widget button(bool checking) => app(
      'id',
      Scaffold(
        body: ConnectionButton(
          label: 'Hubungkan',
          checking: checking,
          onPressed: checking ? null : () {},
        ),
      ),
    );
    await tester.pumpWidget(button(false));
    final control = find.byKey(const ValueKey('connect-provider'));
    final size = tester.getSize(control);
    await tester.pumpWidget(button(true));
    await tester.pump(const Duration(milliseconds: 160));
    expect(find.byIcon(Icons.circle_outlined), findsOneWidget);
    expect(tester.widget<FilledButton>(control).onPressed, isNull);
    expect(tester.getSize(control), size);
    await tester.pumpWidget(button(false));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.circle_outlined), findsNothing);
    expect(tester.getSize(control), size);
  });
  if (kIsWeb) {
    testWidgets('web offers import without key fields or online onboarding', (
      tester,
    ) async {
      await tester.pumpWidget(app('en', const AiModelSelectionPage()));
      await tester.pumpAndSettle();
      expect(find.text('Connect online AI'), findsNothing);
      var imports = 0;
      await AddDeckMethodModal.show(
        tester.element(find.byType(AiModelSelectionPage)),
        onSelectGenerate: () => fail('Web must not launch AI'),
        onSelectImport: () => imports++,
      );
      expect(imports, 1);
      await tester.pumpWidget(app('en', const AiSettingsPage()));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('Import a deck'), findsOneWidget);
    });
    return;
  }
  for (final lang in ['id', 'en']) {
    testWidgets(
      '$lang compact dark setup needs consent, supports search and session only',
      (tester) async {
        tester.view.physicalSize = const Size(320, 540);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final calls = <http.Request>[];
        final repository = OnlineAiRepositoryImpl(
          client: OnlineAiClient(
            createClient: () => MockClient((r) async {
              calls.add(r);
              return http.Response(
                '{"data":[{"id":"alpha","max_completion_tokens":6000},{"id":"beta"}]}',
                200,
              );
            }),
          ),
        );
        await tester.pumpWidget(
          app(
            lang,
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => OnlineAiPage.open(context, repository),
                  child: const Text('start'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('start'));
        await tester.pumpAndSettle();
        final input = find.byKey(const ValueKey('api-key'));
        expect(tester.widget<TextField>(input).obscureText, isTrue);
        await tester.enterText(input, 'sk-ambiguous');
        await tester.pump();
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        await tester.enterText(input, 'gsk_fixture');
        await tester.pumpAndSettle();
        expect(calls, isEmpty);
        final connect = find.byKey(const ValueKey('connect-provider'));
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        for (var scroll = 0; scroll < 5; scroll++) {
          final rect = tester.getRect(connect);
          if (rect.top >= 0 && rect.bottom <= tester.view.physicalSize.height) {
            break;
          }
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -280),
          );
          await tester.pumpAndSettle();
        }
        await tester.tap(connect);
        await tester.pumpAndSettle();
        expect(find.byType(ConnectedFrame), findsOneWidget);
        expect(calls.single.url.host, 'api.groq.com');
        expect(calls.single.method, 'GET');
        expect(repository.active, isNull);
        expect(
          tester
              .widget<SwitchListTile>(
                find.widgetWithText(
                  SwitchListTile,
                  lang == 'id' ? 'Auto-Fallback model' : 'Model Auto-Fallback',
                ),
              )
              .value,
          isFalse,
        );
        await tester.ensureVisible(find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'beta');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.widgetWithText(ListTile, 'beta'));
        await tester.tap(find.widgetWithText(ListTile, 'beta'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(lang == 'id' ? 'Simpan dan gunakan' : 'Save and use'),
        );
        await tester.pumpAndSettle();
        expect(repository.active!.model.id, 'beta');
        expect(repository.active!.remember, isFalse);
        expect(calls, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'onboarding keeps skip and local download, online opens same form',
    (tester) async {
      await tester.pumpWidget(app('id', const AiModelSelectionPage()));
      await tester.pumpAndSettle();
      expect(find.text('Lanjut tanpa AI'), findsOneWidget);
      expect(find.textContaining('Unduh AI lokal'), findsOneWidget);
      await tester.tap(find.text('Hubungkan AI online'));
      await tester.pumpAndSettle();
      expect(find.byType(OnlineAiPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Lanjut tanpa AI'), findsOneWidget);
    },
  );

  testWidgets(
    'review discloses forwarding, model and chargeable request count',
    (tester) async {
      final count = TextEditingController(text: '100');
      addTearDown(count.dispose);
      await tester.pumpWidget(
        app(
          'en',
          Scaffold(
            body: DeckGenerationReviewStep(
              state: const GenerateDeckWizardState(
                name: 'Animals',
                language: 'en',
                step: 4,
              ),
              connection: const AiConnection(
                AiProvider.openRouter,
                AiModel('lab/text', limit: 2000),
                false,
              ),
              onEditStep: (_) {},
              onCreateDeck: (_) {},
              countController: count,
              onCancel: () {},
            ),
          ),
        ),
      );
      expect(find.textContaining('OpenRouter · lab/text'), findsOneWidget);
      expect(find.textContaining('12 requests'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '11');
      await tester.pumpAndSettle();
      expect(find.textContaining('4 requests'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '1');
      await tester.pumpAndSettle();
      expect(find.textContaining('One request'), findsOneWidget);
      expect(find.textContaining('may forward'), findsOneWidget);
    },
  );
}
