import 'package:sqlite3/wasm.dart';

const _name = 'basa-v1';
Future<WasmSqlite3>? _loading;
late IndexedDbFileSystem _files;

// All attached databases must use the same VFS, including during first load.
Future<WasmSqlite3> _initialize() async {
  final sqlite = await WasmSqlite3.loadFromUrlString('sqlite3.wasm');
  _files = await IndexedDbFileSystem.open(dbName: _name);
  sqlite.registerVirtualFileSystem(_files, makeDefault: true);
  return sqlite;
}

Future<CommonDatabase> openStore(String path) async {
  final sqlite = await (_loading ??= _initialize());
  return sqlite.open(path);
}

Future<void> flushStore() async {
  if (_loading != null) await _files.flush();
}

Future<void> deleteStore(String path) async {
  await (_loading ??= _initialize());
  for (final suffix in const ['', '-wal', '-shm', '-journal']) {
    if (_files.xAccess('$path$suffix', 0) != 0) {
      _files.xDelete('$path$suffix', 1);
    }
  }
  await _files.flush();
}

Future<void> clearBrowserStore() async {
  if (_loading != null) {
    await _loading;
    await _files.close();
    _loading = null;
  }
  await IndexedDbFileSystem.deleteDatabase(_name);
}
