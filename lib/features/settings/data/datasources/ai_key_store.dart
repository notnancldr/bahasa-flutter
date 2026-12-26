import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keep the snapshot together so a failed rotation cannot mix keys and models.
class AiKeyStore {
  static const _vault = 'basa.online.v1';
  static const _providers = 'app_online_providers';
  static const _secure = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    // iOS Keychain may outlive an installation. Never reopen an orphaned vault.
    if (!prefs.containsKey(_providers)) return null;
    return _secure.read(key: _vault);
  }

  Future<void> write(String snapshot, List<String> providers) async {
    final prefs = await SharedPreferences.getInstance();
    final fresh = !prefs.containsKey(_providers);
    if (fresh) await _secure.delete(key: _vault);
    if (!await prefs.setStringList(_providers, providers)) {
      throw StateError('Storage');
    }
    try {
      await _secure.write(key: _vault, value: snapshot);
    } catch (_) {
      if (fresh) await prefs.remove(_providers);
      rethrow;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_providers)) return;
    await _secure.delete(key: _vault);
    if (!await prefs.remove(_providers)) throw StateError('Storage');
  }
}
