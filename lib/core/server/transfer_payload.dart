import 'dart:convert';

/// Complete backup bundle used for transferring data between devices.
class TransferPayload {
  /// Schema version of the payload.
  final int version;

  /// Timestamp when the export was generated.
  final DateTime exportedAt;

  /// Profile data payload.
  final Map<String, dynamic> profile;

  /// App settings preferences (theme mode, notifications).
  final Map<String, dynamic> settings;

  /// Database tables from basa.sqlite and per-deck databases.
  final Map<String, dynamic> database;

  /// Creates a [TransferPayload] instance.
  const TransferPayload({
    this.version = 1,
    required this.exportedAt,
    required this.profile,
    required this.settings,
    required this.database,
  });

  /// Serializes this payload to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'exportedAt': exportedAt.toIso8601String(),
      'profile': profile,
      'settings': settings,
      'database': database,
    };
  }

  /// Encodes this payload to a JSON string.
  String toJsonString() => jsonEncode(toJson());

  /// Deserializes a [TransferPayload] from a JSON map.
  factory TransferPayload.fromJson(Map<String, dynamic> json) {
    final version = json['version'];
    final exportedAt = DateTime.tryParse(json['exportedAt'] as String? ?? '');
    final profile = json['profile'];
    final settings = json['settings'];
    final database = json['database'];
    if (version is! int ||
        version != 1 ||
        exportedAt == null ||
        profile is! Map<String, dynamic> ||
        settings is! Map<String, dynamic> ||
        database is! Map<String, dynamic>) {
      throw const FormatException('Invalid or unsupported transfer bundle.');
    }

    return TransferPayload(
      version: version,
      exportedAt: exportedAt,
      profile: profile,
      settings: settings,
      database: database,
    );
  }

  /// Parses a [TransferPayload] from a JSON string.
  factory TransferPayload.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Root of payload must be a JSON object.');
    }
    return TransferPayload.fromJson(decoded);
  }
}
