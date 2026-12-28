import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the complete key vault as one protected snapshot.
///
/// SharedPreferences contains only a non-secret presence marker and the
/// non-secret Auto-Fallback preference. The legacy provider list is read only
/// so an existing v1 vault can be migrated without losing its keys.
class AiKeyStore {
  static const _vaultV1 = 'basa.online.v1';
  static const _vaultV2 = 'basa.online.v2';
  static const _legacyProviders = 'app_online_providers';
  static const _vaultPresent = 'app_online_vault_present';
  static const _autoFallback = 'app_online_auto_fallback';
  static const _secure = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final hasVault =
        prefs.getBool(_vaultPresent) == true ||
        prefs.containsKey(_legacyProviders);
    if (!hasVault) return null;
    return await _secure.read(key: _vaultV2) ??
        await _secure.read(key: _vaultV1);
  }

  /// [legacyMarkers] is accepted for source compatibility and is never stored.
  Future<void> write(String snapshot, List<String> legacyMarkers) async {
    final prefs = await SharedPreferences.getInstance();
    final hadMarker =
        prefs.getBool(_vaultPresent) == true ||
        prefs.containsKey(_legacyProviders);
    if (!hadMarker) {
      // Do not adopt an orphaned Keychain value from a previous installation.
      await _secure.delete(key: _vaultV1);
      await _secure.delete(key: _vaultV2);
    }

    await _secure.write(key: _vaultV2, value: snapshot);
    if (!await prefs.setBool(_vaultPresent, true)) {
      if (!hadMarker) await _secure.delete(key: _vaultV2);
      throw StateError('Storage');
    }
    await _secure.delete(key: _vaultV1);
    await prefs.remove(_legacyProviders);
  }

  Future<bool> readAutoFallback() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_autoFallback) ?? false;
  }

  Future<void> writeAutoFallback(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(_autoFallback, enabled)) {
      throw StateError('Storage');
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await _secure.delete(key: _vaultV2);
    await _secure.delete(key: _vaultV1);
    await prefs.remove(_vaultPresent);
    await prefs.remove(_legacyProviders);
  }
}
