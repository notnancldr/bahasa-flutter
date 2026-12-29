import 'package:bahasa/features/voice/voice_jobs.dart';
import 'package:bahasa/core/storage/sqlite_platform.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:io';

import 'package:bahasa/core/errors/settings_error.dart';
import 'package:bahasa/core/server/transfer_payload.dart';
import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/settings/data/datasources/data_transfer_client.dart';
import 'package:bahasa/features/settings/data/datasources/profile_local_data_source.dart';
import 'package:bahasa/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:bahasa/features/settings/data/models/app_theme_mode_model.dart';
import 'package:bahasa/features/settings/domain/entities/data_transfer_result.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart';

/// Local data source interface for data storage, transfers, and data wiping.
abstract class DataStorageLocalDataSource {
  /// Exports the profile and databases to a paired receiver.
  Future<DataTransferResult> transferData({required String receiverCode});

  /// Deletes application database files (`basa.sqlite` and `deck_<uuid>.sqlite`).
  /// Leaves shared preferences untouched.
  Future<void> deleteAppData();
}

/// Implementation of [DataStorageLocalDataSource] managing local file persistence.
class DataStorageLocalDataSourceImpl implements DataStorageLocalDataSource {
  final Future<Directory> Function()? _tempDirProvider;
  final Future<Directory> Function()? _appDocsDirProvider;
  final MainDbLoader _mainDbLoader;
  final DeckDbLoader _deckDbLoader;
  final ProfileLocalDataSource? _profileDataSource;
  final SettingsLocalDataSource? _settingsDataSource;
  final DataTransferClient _dataTransferClient;

  /// Creates a [DataStorageLocalDataSourceImpl] with optional directory providers,
  /// database loaders, profile/settings sources, and data transfer client.
  DataStorageLocalDataSourceImpl({
    this._tempDirProvider,
    Future<Directory> Function()? appDocsDirProvider,
    MainDbLoader? mainDbLoader,
    DeckDbLoader? deckDbLoader,
    this._profileDataSource,
    this._settingsDataSource,
    DataTransferClient? dataTransferClient,
  }) : _appDocsDirProvider = appDocsDirProvider,
       _mainDbLoader = mainDbLoader ?? MainDbLoader(appDocsDirProvider),
       _deckDbLoader = deckDbLoader ?? DeckDbLoader(appDocsDirProvider),
       _dataTransferClient =
           dataTransferClient ?? const DataTransferClientImpl();

  Future<Directory> _getTempDir() async {
    return _tempDirProvider != null
        ? await _tempDirProvider()
        : await getTemporaryDirectory();
  }

  Future<Directory> _getAppDocsDir() async {
    return _appDocsDirProvider != null
        ? await _appDocsDirProvider()
        : await getApplicationDocumentsDirectory();
  }

  @override
  Future<DataTransferResult> transferData({
    required String receiverCode,
  }) async {
    final target = _dataTransferClient.resolveReceiverUri(receiverCode);
    if (!await _dataTransferClient.checkReceiver(target)) {
      throw const DataTransferFailure('Could not connect to the receiver.');
    }

    final temp = await (await _getTempDir()).createTemp('basa_transfer_');
    try {
      final profile = await _profileDataSource?.getProfile();
      if (profile == null) {
        throw const DataTransferFailure('Profile unavailable.');
      }
      final theme = await _settingsDataSource?.getThemeMode();
      final notifications = await _settingsDataSource
          ?.getNotificationSettings();
      final payload = TransferPayload(
        exportedAt: DateTime.now(),
        profile: profile.toJson()..remove('photo_path'),
        settings: {
          if (theme != null) 'themeMode': AppThemeModeModel.toStorage(theme),
          if (notifications != null)
            'notificationsEnabled': notifications.isEnabled,
        },
        database: await _exportDatabase(),
      );
      final file = File('${temp.path}/bahasa_transfer_bundle.json');
      await file.writeAsString(payload.toJsonString());
      final bytes = await _dataTransferClient.sendTransferFile(target, file);
      return DataTransferResult(
        isSuccess: true,
        message: 'Data transfer completed successfully.',
        bytesTransferred: bytes,
      );
    } on SettingsFailure {
      rethrow;
    } catch (_) {
      throw const DataTransferFailure('Could not export data.');
    } finally {
      await temp.delete(recursive: true);
    }
  }

  Future<Map<String, dynamic>> _exportDatabase() async {
    final docs = await _getAppDocsDir();
    final main = await _mainDbLoader.openDatabase(overrideDirectory: docs);
    final List<Map<String, dynamic>> decks;
    final List<Map<String, dynamic>> activities;
    try {
      decks = _rows(main, 'SELECT * FROM decks');
      activities = _rows(main, 'SELECT * FROM global_daily_activity');
    } finally {
      main.close();
    }

    final databases = <String, dynamic>{};
    for (final deck in decks) {
      final id = deck['id'] as String;
      final db = await _deckDbLoader.openDeckDatabase(
        id,
        overrideDirectory: docs,
      );
      try {
        databases[id] = {
          'cards': _rows(db, 'SELECT * FROM cards')
            ..forEach((row) => row.remove('audioPath')),
          'sessions': _rows(db, 'SELECT * FROM sessions'),
          'logs': _rows(db, 'SELECT * FROM logs'),
          'dailyDeckStats': _rows(db, 'SELECT * FROM daily_deck_stats'),
        };
      } finally {
        db.close();
      }
    }
    return {
      'decks': decks,
      'globalDailyActivity': activities,
      'deckDatabases': databases,
    };
  }

  List<Map<String, dynamic>> _rows(CommonDatabase db, String sql) =>
      db.select(sql).map((row) => Map<String, dynamic>.from(row)).toList();

  @override
  Future<void> deleteAppData() async {
    try {
      if (kIsWeb) {
        await clearBrowserStore();
        return;
      }
      await VoiceJobs.instance.reset();
      // On desktop the documents directory can also contain unrelated user files.
      final root = await _mainDbLoader.getStorageDirectory();
      for (final suffix in const ['', '-wal', '-shm', '-journal']) {
        final file = File(
          '${root.path}/${MainDbLoader.databaseFileName}$suffix',
        );
        if (await file.exists()) await file.delete();
      }

      final decks = await _deckDbLoader.getDecksDirectory();
      final owned = RegExp(
        r'^deck_[A-Za-z0-9_-]{1,128}\.sqlite(?:-wal|-shm|-journal)?$',
      );
      await for (final entry in decks.list(followLinks: false)) {
        if (entry is File && owned.hasMatch(entry.uri.pathSegments.last)) {
          await entry.delete();
        }
      }
      if (await decks.list().isEmpty) await decks.delete();
    } on FileSystemException {
      throw const StorageOperationFailure('Could not delete application data.');
    }
  }
}
