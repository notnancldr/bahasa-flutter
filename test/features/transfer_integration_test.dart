import 'dart:io';

import 'package:bahasa/core/server/transfer_server.dart';
import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/login/data/repositories/transfer_repository_impl.dart';
import 'package:bahasa/features/settings/data/datasources/data_storage_local_data_source.dart';
import 'package:bahasa/features/settings/data/datasources/data_transfer_client.dart';
import 'package:bahasa/features/settings/data/datasources/profile_local_data_source.dart';
import 'package:bahasa/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:bahasa/features/settings/data/models/user_profile_model.dart';
import 'package:bahasa/features/settings/domain/entities/app_theme_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory senderDir;
  late Directory receiverDir;

  late MainDbLoader senderMainDbLoader;
  late DeckDbLoader senderDeckDbLoader;
  late ProfileLocalDataSource senderProfileSource;
  late SettingsLocalDataSource senderSettingsSource;
  late DataStorageLocalDataSourceImpl senderDataSource;

  late MainDbLoader receiverMainDbLoader;
  late DeckDbLoader receiverDeckDbLoader;
  late ProfileLocalDataSource receiverProfileSource;
  late SettingsLocalDataSource receiverSettingsSource;
  late TransferRepositoryImpl receiverRepository;

  late TransferServer receiverServer;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});

    senderDir = await Directory.systemTemp.createTemp('sender_storage_');
    receiverDir = await Directory.systemTemp.createTemp('receiver_storage_');

    senderMainDbLoader = MainDbLoader(() async => senderDir);
    senderDeckDbLoader = DeckDbLoader(() async => senderDir);
    senderProfileSource = ProfileLocalDataSourceImpl();
    senderSettingsSource = SettingsLocalDataSourceImpl();

    senderDataSource = DataStorageLocalDataSourceImpl(
      appDocsDirProvider: () async => senderDir,
      tempDirProvider: () async => senderDir,
      mainDbLoader: senderMainDbLoader,
      deckDbLoader: senderDeckDbLoader,
      profileDataSource: senderProfileSource,
      settingsDataSource: senderSettingsSource,
      dataTransferClient: const DataTransferClientImpl(),
    );

    receiverMainDbLoader = MainDbLoader(() async => receiverDir);
    receiverDeckDbLoader = DeckDbLoader(() async => receiverDir);
    receiverProfileSource = ProfileLocalDataSourceImpl();
    receiverSettingsSource = SettingsLocalDataSourceImpl();

    receiverServer = TransferServer(
      tempDirectory: () async => receiverDir,
      getAddress: () async => '127.0.0.1',
      port: 0,
    );

    receiverRepository = TransferRepositoryImpl(
      transferServer: receiverServer,
      profileDataSource: receiverProfileSource,
      settingsDataSource: receiverSettingsSource,
      mainDbLoader: receiverMainDbLoader,
      deckDbLoader: receiverDeckDbLoader,
      overrideStorageDirectory: receiverDir,
    );
  });

  tearDown(() async {
    await receiverRepository.dispose();
    if (await senderDir.exists()) {
      await senderDir.delete(recursive: true);
    }
    if (await receiverDir.exists()) {
      await receiverDir.delete(recursive: true);
    }
  });

  test('end-to-end: sender exports and sends data to receiver which validates and restores', () async {
    // 1. Seed sender data
    await senderProfileSource.saveProfile(
      const UserProfileModel(username: 'alice_wanderer', defaultLanguage: 'en'),
    );
    await senderSettingsSource.saveThemeMode(AppThemeMode.dark);

    const deckId = 'deck-uuid-alice-1';
    final senderMainDb = await senderMainDbLoader.openDatabase(
      overrideDirectory: senderDir,
    );
    try {
      senderMainDb.execute(
        '''
        INSERT INTO decks (id, name, language, difficulty, createdAt, updatedAt)
        VALUES (?, ?, ?, ?, ?, ?);
      ''',
        [deckId, 'Japanese N5', 'ja', 'beginner', 1700000000000, 1700000000000],
      );

      senderMainDb.execute(
        '''
        INSERT INTO global_daily_activity (date, activeTime, cardsReviewed, decksStudied)
        VALUES (?, ?, ?, ?);
      ''',
        ['2026-10-15', 3600, 15, 1],
      );
    } finally {
      senderMainDb.close();
    }

    final senderDeckDb = await senderDeckDbLoader.openDeckDatabase(
      deckId,
      overrideDirectory: senderDir,
    );
    try {
      senderDeckDb.execute(
        '''
        INSERT INTO cards (idCard, defaultLanguage, translation, createdAt, updatedAt)
        VALUES (?, ?, ?, ?, ?);
      ''',
        ['card-jp-1', 'Arigatou', 'Thank you', 1700000000000, 1700000000000],
      );
    } finally {
      senderDeckDb.close();
    }

    final ready = receiverServer.events.first;
    await receiverRepository.startServer();
    final session = await ready as TransferServerListening;
    String? receivedFilePath;
    final fileReceivedCompleter = receiverServer.events.firstWhere(
      (e) => e is TransferServerComplete,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('app_online_providers', ['groq']);
    // 3. Sender sends data to receiver
    final transferResult = await senderDataSource.transferData(
      receiverCode: session.address,
    );
    expect(transferResult.isSuccess, isTrue);

    final event = await fileReceivedCompleter;
    receivedFilePath = (event as TransferServerComplete).filePath;

    final payload = await File(receivedFilePath).readAsString();
    expect(payload, isNot(contains('app_online_providers')));
    expect(payload, isNot(contains('basa.online.v1')));
    await receiverProfileSource.clearProfile();
    // 4. Receiver validates and restores
    final validation = await receiverRepository.validateTransferredFile(
      receivedFilePath,
    );
    expect(validation.isValid, isTrue);
    expect(validation.username, 'alice_wanderer');
    expect(validation.defaultLanguage, 'en');

    // 5. Verify restored state on receiver
    final restoredProfile = await receiverProfileSource.getProfile();
    expect(restoredProfile.username, 'alice_wanderer');

    final receiverMainDb = await receiverMainDbLoader.openDatabase(
      overrideDirectory: receiverDir,
    );
    try {
      final rows = receiverMainDb.select('SELECT * FROM decks WHERE id = ?;', [
        deckId,
      ]);
      expect(rows.length, 1);
      expect(rows.first['name'], 'Japanese N5');
    } finally {
      receiverMainDb.close();
    }
    final restored = await receiverDeckDbLoader.openDeckDatabase(deckId);
    try {
      expect(
        restored.select('SELECT translation FROM cards').single['translation'],
        'Thank you',
      );
    } finally {
      restored.close();
    }
  });
}
