import 'package:bahasa/features/voice/voice_jobs.dart';

import 'dart:io';

import 'package:bahasa/core/constants/server_routes.dart';
import 'package:bahasa/core/server/base.dart';
import 'package:bahasa/core/server/transfer_payload.dart';
import 'package:bahasa/core/server/transfer_server.dart';
import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/login/domain/entities/transfer_validation_result.dart';
import 'package:bahasa/features/login/domain/repositories/transfer_repository.dart';
import 'package:bahasa/features/settings/data/datasources/profile_local_data_source.dart';
import 'package:bahasa/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:bahasa/features/settings/data/models/app_theme_mode_model.dart';
import 'package:bahasa/features/settings/data/models/notification_settings_model.dart';
import 'package:bahasa/features/settings/data/models/user_profile_model.dart';

class TransferRepositoryImpl implements TransferRepository {
  final TransferServerBase _transferServer;
  final ProfileLocalDataSource _profileDataSource;
  final SettingsLocalDataSource _settingsDataSource;
  final MainDbLoader _mainDbLoader;
  final DeckDbLoader _deckDbLoader;
  final Directory? _overrideStorageDirectory;

  final Future<void> Function()? _resetConnections;

  TransferRepositoryImpl({
    this._resetConnections,
    TransferServerBase? transferServer,
    ProfileLocalDataSource? profileDataSource,
    SettingsLocalDataSource? settingsDataSource,
    MainDbLoader? mainDbLoader,
    DeckDbLoader? deckDbLoader,
    this._overrideStorageDirectory,
  }) : _transferServer = transferServer ?? TransferServer(),
       _profileDataSource = profileDataSource ?? ProfileLocalDataSourceImpl(),
       _settingsDataSource =
           settingsDataSource ?? SettingsLocalDataSourceImpl(),
       _mainDbLoader = mainDbLoader ?? const MainDbLoader(),
       _deckDbLoader = deckDbLoader ?? const DeckDbLoader();

  @override
  Stream<TransferServerEvent> get events => _transferServer.events;

  @override
  Future<void> startServer() async {
    await _transferServer.start();
  }

  @override
  Future<void> restartServer() async {
    await _transferServer.restart();
  }

  @override
  Future<void> cancelServer() async {
    await _transferServer.cancel();
    await _transferServer.stop();
  }

  @override
  Future<TransferValidationResult> validateTransferredFile(
    String? tempFilePath,
  ) async {
    if (tempFilePath == null || tempFilePath.isEmpty) {
      return const TransferValidationResult(
        isValid: false,
        errorMessage: 'File path is missing or invalid.',
      );
    }

    final file = File(tempFilePath);
    if (!await file.exists()) {
      return const TransferValidationResult(
        isValid: false,
        errorMessage: 'Transferred file not found.',
      );
    }

    try {
      if (await file.length() > maxTransferBytes) throw const FormatException();
      final payload = TransferPayload.fromJsonString(await file.readAsString());
      final username = payload.profile['username'] as String?;
      final language =
          (payload.profile['default_language'] ??
                  payload.profile['defaultLanguage'])
              as String?;
      if (username == null ||
          username.trim().isEmpty ||
          username.length > 64 ||
          language == null ||
          !RegExp(r'^[a-zA-Z]{2}$').hasMatch(language)) {
        throw const FormatException();
      }
      final profileModel = UserProfileModel.fromJson({
        ...payload.profile,
        'default_language': language,
        'photo_path': null,
      });
      final theme = payload.settings['themeMode'] as String?;
      final notifications = payload.settings['notificationsEnabled'] as bool?;
      _validateDatabase(payload.database);
      await VoiceJobs.instance.restore(
        () => _restoreDatabase(payload.database),
      );
      if (theme != null) {
        await _settingsDataSource.saveThemeMode(
          AppThemeModeModel.fromStorage(theme),
        );
      }
      if (notifications != null) {
        await _settingsDataSource.saveNotificationSettings(
          NotificationSettingsModel(isEnabled: notifications),
        );
      }
      await _resetConnections?.call();
      await _profileDataSource.saveProfile(profileModel);

      return TransferValidationResult(
        isValid: true,
        username: profileModel.username,
        defaultLanguage: profileModel.defaultLanguage,
        joinSince: (profileModel.updatedAt ?? payload.exportedAt)
            .toIso8601String(),
      );
    } catch (_) {
      return const TransferValidationResult(
        isValid: false,
        errorMessage: 'Invalid transfer or storage unavailable.',
      );
    } finally {
      await cleanupTempFiles(tempFilePath);
    }
  }

  // Validate all identifiers and row structures before opening any database.
  void _validateDatabase(Map<String, dynamic> database) {
    final ids = <String>{};
    for (final deck in _rows(database, 'decks')) {
      DeckDbLoader.validateId(deck['id']);
      if (!ids.add(deck['id'] as String) ||
          deck['name'] is! String ||
          deck['language'] is! String ||
          deck['difficulty'] is! String) {
        throw const FormatException();
      }
    }
    for (final row in _rows(database, 'globalDailyActivity')) {
      if (row['date'] is! String) throw const FormatException();
    }
    final files = database['deckDatabases'] as Map<String, dynamic>? ?? {};
    for (final entry in files.entries) {
      if (!ids.contains(entry.key)) throw const FormatException();
      final tables = entry.value as Map<String, dynamic>;
      final cards = <String>{};
      final sessions = <String>{};
      final logs = <String>{};
      for (final row in _rows(tables, 'cards')) {
        if (row['defaultLanguage'] is! String ||
            row['translation'] is! String ||
            !cards.add(row['idCard'] as String)) {
          throw const FormatException();
        }
      }
      for (final row in _rows(tables, 'sessions')) {
        if (row['gameType'] is! String ||
            row['startedAt'] is! int ||
            !sessions.add(row['idSession'] as String)) {
          throw const FormatException();
        }
      }
      for (final row in _rows(tables, 'logs')) {
        if (!cards.contains(row['idCard']) ||
            !sessions.contains(row['idSession']) ||
            row['questionType'] is! String ||
            row['timestamp'] is! int ||
            !logs.add(row['idLog'] as String)) {
          throw const FormatException();
        }
      }
      for (final row in _rows(tables, 'dailyDeckStats')) {
        if (row['date'] is! String) throw const FormatException();
      }
    }
  }

  List<Map<String, dynamic>> _rows(Map<String, dynamic> data, String key) {
    final rows = data[key] as List<dynamic>? ?? [];
    for (final row in rows) {
      if (row is! Map<String, dynamic> ||
          row.values.any((v) => v != null && v is! String && v is! num)) {
        throw const FormatException();
      }
    }
    return rows.cast<Map<String, dynamic>>();
  }

  Future<void> _restoreDatabase(Map<String, dynamic> dbPayload) async {
    if (dbPayload.isEmpty) return;

    // 1. Restore basa.sqlite (decks & global_daily_activity)
    final mainDb = await _mainDbLoader.openDatabase(
      overrideDirectory: _overrideStorageDirectory,
    );
    try {
      mainDb.execute('BEGIN;');
      final decks = dbPayload['decks'] as List<dynamic>? ?? [];
      for (final d in decks) {
        final m = d as Map<String, dynamic>;
        mainDb.execute(
          '''
          INSERT OR REPLACE INTO decks (
            id, name, language, difficulty, description, rolePlay,
            explanationRolePlay, activeTime, lastStudiedAt, createdAt, updatedAt
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        ''',
          [
            m['id'],
            m['name'],
            m['language'],
            m['difficulty'],
            m['description'],
            m['rolePlay'],
            m['explanationRolePlay'],
            m['activeTime'] ?? 0,
            m['lastStudiedAt'],
            m['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
            m['updatedAt'] ?? DateTime.now().millisecondsSinceEpoch,
          ],
        );
      }

      final activities =
          dbPayload['globalDailyActivity'] as List<dynamic>? ?? [];
      for (final a in activities) {
        final m = a as Map<String, dynamic>;
        mainDb.execute(
          '''
          INSERT OR REPLACE INTO global_daily_activity (
            date, activeTime, cardsReviewed, decksStudied
          ) VALUES (?, ?, ?, ?);
        ''',
          [
            m['date'],
            m['activeTime'] ?? 0,
            m['cardsReviewed'] ?? 0,
            m['decksStudied'] ?? 0,
          ],
        );
      }
      mainDb.execute('COMMIT;');
    } finally {
      // Closing an uncommitted SQLite connection rolls back this database.
      mainDb.close();
    }

    // 2. Restore per-deck databases (deck_<uuid>.sqlite)
    final deckDbs = dbPayload['deckDatabases'] as Map<String, dynamic>? ?? {};
    for (final entry in deckDbs.entries) {
      final deckId = entry.key;
      final tables = entry.value as Map<String, dynamic>;
      final deckDb = await _deckDbLoader.openDeckDatabase(
        deckId,
        overrideDirectory: _overrideStorageDirectory,
      );
      try {
        deckDb.execute('BEGIN;');
        final cards = tables['cards'] as List<dynamic>? ?? [];
        for (final c in cards) {
          final m = c as Map<String, dynamic>;
          deckDb.execute(
            '''
            INSERT OR REPLACE INTO cards (
              idCard, defaultLanguage, translation, phoneticLang, audioPath,
              additionalContext, reps, correctAnswer, finalScore, createdAt, updatedAt
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
          ''',
            [
              m['idCard'],
              m['defaultLanguage'],
              m['translation'],
              m['phoneticLang'],
              null,
              m['additionalContext'],
              m['reps'] ?? 0,
              m['correctAnswer'] ?? 0,
              m['finalScore'] ?? 0,
              m['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
              m['updatedAt'] ?? DateTime.now().millisecondsSinceEpoch,
            ],
          );
        }

        final sessions = tables['sessions'] as List<dynamic>? ?? [];
        for (final s in sessions) {
          final m = s as Map<String, dynamic>;
          deckDb.execute(
            '''
            INSERT OR REPLACE INTO sessions (
              idSession, gameType, startedAt, completedAt, totalQuestions,
              correctCount, finalScore, duration
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?);
          ''',
            [
              m['idSession'],
              m['gameType'],
              m['startedAt'],
              m['completedAt'],
              m['totalQuestions'] ?? 10,
              m['correctCount'] ?? 0,
              m['finalScore'] ?? 0.0,
              m['duration'] ?? 0,
            ],
          );
        }

        final logs = tables['logs'] as List<dynamic>? ?? [];
        for (final l in logs) {
          final m = l as Map<String, dynamic>;
          deckDb.execute(
            '''
            INSERT OR REPLACE INTO logs (
              idLog, idSession, idCard, questionType, isCorrect, timeSpent, timestamp
            ) VALUES (?, ?, ?, ?, ?, ?, ?);
          ''',
            [
              m['idLog'],
              m['idSession'],
              m['idCard'],
              m['questionType'],
              m['isCorrect'] ?? 0.0,
              m['timeSpent'] ?? 0,
              m['timestamp'],
            ],
          );
        }

        final stats = tables['dailyDeckStats'] as List<dynamic>? ?? [];
        for (final st in stats) {
          final m = st as Map<String, dynamic>;
          deckDb.execute(
            '''
            INSERT OR REPLACE INTO daily_deck_stats (
              date, totalActiveTime, cardsPracticed, correctAnswer, accuracyRate
            ) VALUES (?, ?, ?, ?, ?);
          ''',
            [
              m['date'],
              m['totalActiveTime'] ?? 0,
              m['cardsPracticed'] ?? 0,
              m['correctAnswer'] ?? 0,
              m['accuracyRate'] ?? 0.0,
            ],
          );
        }
        deckDb.execute('COMMIT;');
      } finally {
        deckDb.close();
      }
    }
  }

  @override
  Future<void> cleanupTempFiles([String? tempFilePath]) async {
    if (tempFilePath != null && tempFilePath.isNotEmpty) {
      try {
        final file = File(tempFilePath);
        if (await file.exists()) {
          await file.delete();
        }
      } on FileSystemException {
        // A cache cleanup error must not repeat a completed restore.
      }
    }
  }

  @override
  Future<void> dispose() async {
    await _transferServer.dispose();
  }
}
