enum VoiceMode { automatic, natural, device }

String localeOf(String raw) {
  final parts = raw.trim().toLowerCase().replaceAll('_', '-').split('-');
  const aliases = {
    'jp': 'ja',
    'kr': 'ko',
    'in': 'id',
    'iw': 'he',
    'english': 'en',
    'indonesian': 'id',
    'japanese': 'ja',
    'korean': 'ko',
    'german': 'de',
    'french': 'fr',
    'spanish': 'es',
  };
  parts[0] = aliases[parts.first] ?? parts.first;
  if (parts.length == 2) parts[1] = parts[1].toUpperCase();
  return parts.join('-');
}

class VoiceModel {
  final Map<String, dynamic> json;
  VoiceModel(this.json) {
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,96}$').hasMatch(id) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
        !['Apache-2.0', 'CC0-1.0', 'CC-BY-4.0', 'MIT'].contains(license) ||
        json['commercial'] != true ||
        json['redistributeAudio'] != true ||
        json['minAdapter'] != 1 ||
        json['version'] is! String ||
        !['kitten', 'piper', 'kokoro'].contains(family) ||
        tier != ['', 'kitten', 'piper', 'kokoro'].indexOf(family) ||
        locales.isEmpty ||
        locales.any((s) => !RegExp(r'^[a-z]{2,3}(-[A-Z]{2})?$').hasMatch(s)) ||
        (tier == 1 && locales.any((s) => s.split('-').first != 'en')) ||
        speaker < 0 ||
        speaker > 1024 ||
        size <= 0 ||
        size > 400000000 ||
        installed <= 0 ||
        installed > 650000000 ||
        attribution.isEmpty ||
        attribution.length > 500 ||
        !url.isScheme('https') ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        !assets.contains('*.onnx') ||
        assets.any(
          (s) => ![
            'tokens.txt',
            'espeak-ng-data',
            '*.onnx',
            'voices.bin',
          ].contains(s),
        ) ||
        !assets.contains('tokens.txt') ||
        !assets.contains('espeak-ng-data') ||
        (tier != 2 && !assets.contains('voices.bin'))) {
      throw const FormatException('Invalid voice');
    }
  }
  String get id => json['id'];
  String get hash => json['sha256'];
  String get key => '$id-$hash';
  String get license => json['license'];
  String get attribution => json['attribution'];
  String get family => json['family'];
  List<String> get locales => (json['locales'] as List).cast<String>();
  List<String> get assets => (json['assets'] as List).cast<String>();
  int get tier => json['tier'];
  int get size => json['bytes'];
  int get installed => json['installedBytes'];
  int get speaker => json['speaker'];
  Uri get url => Uri.parse(json['url']);
  bool supports(String code) =>
      locales.contains(code) ||
      (!code.contains('-') && locales.any((l) => l.split('-').first == code));
}

VoiceModel? pickVoice(
  List<VoiceModel> models,
  String language,
  VoiceMode mode,
) {
  if (mode == VoiceMode.device) return null;
  final code = localeOf(language);
  final candidates = models
      .where(
        (m) => m.supports(code) && (mode == VoiceMode.natural || m.tier != 3),
      )
      .toList();
  int rank(VoiceModel m) =>
      (m.tier == 3 ? 0 : m.tier) + (m.locales.contains(code) ? 0 : 4);
  candidates.sort(
    (a, b) => rank(a) == rank(b)
        ? a.size.compareTo(b.size)
        : rank(a).compareTo(rank(b)),
  );
  return candidates.firstOrNull;
}
