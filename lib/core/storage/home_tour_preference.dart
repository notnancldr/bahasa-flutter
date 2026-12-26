import 'package:shared_preferences/shared_preferences.dart';

/// Only new local profiles opt in to the automatic tour. Existing installations
/// can still open it from Home without being interrupted after an update.
abstract final class HomeTourPreference {
  static const _pending = 'app_home_tour_pending';

  static Future<void> schedule(SharedPreferences prefs) async {
    await prefs.setBool(_pending, true);
  }

  static Future<bool> isPending() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_pending) ?? false;
  }

  static Future<void> dismiss() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pending);
  }
}
