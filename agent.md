# Panduan singkat agen Basa

Basa adalah aplikasi Flutter untuk belajar bahasa. Mulai dari `lib/main.dart` untuk bootstrap atau langsung ke fitur terkait di `lib/features/`.

| Tugas | Buka lebih dulu |
|---|---|
| Navigasi dan sesi | `lib/core/router/app_router.dart`, `app_routes.dart` |
| Pengalaman pengguna | [Audit UX](docs/AUDIT-UX.md), `lib/core/theme/` |
| Perilaku fitur | `*_dependencies.dart`, BLoC/Cubit dan tes terkait |
| Deck, SQLite, AI | [Peta kode](docs/ARSITEKTUR.md) |
| Jaringan dan data pribadi | [Batas keamanan](docs/KEAMANAN.md), [suara](docs/SUARA.md) |
| Skill dan kualitas | [Panduan skill](docs/SKILLS.md), [audit](docs/AUDIT.md) |
| Status pekerjaan | [PLAN.md](PLAN.md) |

## Aturan kerja

- Ikuti alur halaman → BLoC/Cubit → use case → kontrak repository → data. Jaga domain bebas dari I/O dan UI.
- Cari simbol dengan `rg`. Baca pemanggil dan tes terdekat. Pilih skill sesuai tugas dari panduan skill.
- Gunakan tema dan widget yang ada. Ubah kedua ARB di `lib/l10n/`, lalu jalankan `flutter gen-l10n`. Jangan edit hasil generator secara manual.
- Jangan ubah skema SQLite, migrasi, format `.euy`, penyimpanan BYOK atau channel `basa/voice` tanpa permintaan yang jelas.
- Jangan masukkan kunci, data profil atau hasil Graphify ke Git. Grafik lokal dapat kedaluwarsa, jadi periksa sumber sebelum menyimpulkan.
- Gunakan SDK sesuai `pubspec.yaml`. Audit memakai Flutter 3.47.4 dan Dart 3.13.3. Siapkan dependensi dengan `flutter pub get --enforce-lockfile`.
- Jalankan tes terkait, `flutter analyze`, `flutter test` dan `git diff --check`. Untuk pengukuran struktur gunakan `python3 tool/audit_structure.py --list`.
- Laporkan hasil nyata dan batas pengujian. Jangan build APK jika tidak diminta.
