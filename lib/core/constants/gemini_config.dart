import 'package:flutter/foundation.dart' show kDebugMode;

abstract final class GeminiConfig {
  // A client build cannot protect a developer credential.
  static String? get debugApiKey {
    if (!kDebugMode) return null;
    const raw = String.fromEnvironment('GEMINI_API_KEY');
    final key = raw.trim();
    return key.isEmpty || key == 'YOUR_GEMINI_API_KEY' ? null : key;
  }
}
