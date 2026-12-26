import 'dart:io';

import 'package:sqlite3/sqlite3.dart';
import 'package:sqlite3/common.dart';

Future<CommonDatabase> openStore(String path) async {
  if (await FileSystemEntity.isLink(path)) {
    throw const FileSystemException('Invalid database path.');
  }
  return sqlite3.open(path);
}

Future<void> deleteStore(String path) async {
  for (final suffix in const ['', '-wal', '-shm', '-journal']) {
    final file = File('$path$suffix');
    if (await file.exists()) await file.delete();
  }
}

Future<void> flushStore() async {}
Future<void> clearBrowserStore() => throw UnsupportedError('Browser only');
