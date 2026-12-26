# Panduan singkat agen Basa

Basa adalah aplikasi Flutter untuk belajar bahasa. Data utama tersimpan di perangkat. Mulai di `lib/main.dart` untuk bootstrap atau langsung ke fitur terkait di `lib/features/`.

| Tugas | Buka lebih dulu |
|---|---|
| Navigasi dan sesi lokal | `lib/core/router/app_router.dart`, `app_routes.dart` |
| Profil baru, tur Beranda dan latihan awal | [Audit pengalaman pertama](docs/AUDIT-UX.md) |
| Perilaku satu fitur | `<fitur>_dependencies.dart`, BLoC, lalu tes yang setara di `test/features/` |
| Deck, SQLite, impor atau AI | [Peta kode](docs/ARSITEKTUR.md) |
| Jaringan, data pribadi, konfigurasi | [Batas keamanan](docs/KEAMANAN.md) |
| Tampilan, kualitas kode atau cara memakai Graphify | [Pemilihan skill](docs/SKILLS.md) |
| Prioritas dan hasil | [Fase 1](docs/FASE-1.md) atau [audit](docs/AUDIT.md) |

## Aturan kerja

- Ikuti alur halaman → BLoC/Cubit → use case → kontrak repository → data. Pertahankan domain sebagai Dart murni.
- Gunakan tema, widget yang ada dan kedua ARB di `lib/l10n/`. Jalankan `flutter gen-l10n` setelah mengubah teks. Jangan edit hasil generator secara manual.
- Cari simbol dengan `rg`, baca pemanggil dan tes terdekat. Muat satu skill yang diperlukan. Abaikan `build/`, grafik mentah dan berkas hasil generator untuk pencarian umum.
- Pastikan SDK cocok dengan `pubspec.yaml`. Acuan audit Flutter 3.47.4 dengan Dart 3.13.3. Jalankan `flutter pub get --enforce-lockfile` saat menyiapkan checkout.
- Jalankan tes spesifik lebih dulu, lalu `flutter analyze`, `flutter test`, dan `dart format --output=none --set-exit-if-changed lib test`. Untuk skor jalankan `python3 tool/audit_structure.py --list`.
- Laporkan hasil nyata, keterbatasan dan perubahan kompatibilitas. Simpan log panjang di luar repo.
