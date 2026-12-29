# Basa

Basa adalah aplikasi Flutter untuk belajar bahasa dengan flashcard, kuis, dan latihan bersama. Deck dan riwayat belajar disimpan di perangkat. Pembuatan deck dengan AI dan unduhan model memerlukan koneksi.

## Konteks Cepat untuk AI

- Mulai di [agent.md](agent.md), lalu buka fitur terkait di `lib/features/` dan tes di `test/`.
- Navigasi ada di `lib/core/router/`, tema di `lib/core/theme/`, teks ID/EN di `lib/l10n/`.
- Alur fitur memakai BLoC/Cubit, use case dan repository. Lihat [peta kode](docs/ARSITEKTUR.md).
- SQLite utama dan per deck dibuka oleh `lib/core/utils/`. Jangan ubah skema atau migrasi tanpa rencana.
- Impor/ekspor `.euy`, penyimpanan kunci BYOK dan channel `basa/voice` punya kontrak khusus. Lihat [keamanan](docs/KEAMANAN.md) dan [suara](docs/SUARA.md).
- Pilih skill sesuai tugas dari [panduan skill](docs/SKILLS.md). Jangan masukkan kunci, profil atau hasil Graphify ke Git.
- Status pekerjaan ada di [PLAN.md](PLAN.md). Jalankan `flutter analyze`, `flutter test` dan `git diff --check` untuk perubahan kode.

## Fitur

- **Belajar** menggunakan flashcard per batch dan kuis dari kartu yang sudah dipelajari. Detail deck menampilkan status Baru, Belajar dan Dikuasai.
- **Statistik** menampilkan aktivitas, streak dan akurasi dari data lokal.
- **Generate Deck** mendukung model Gemma lokal dan koneksi BYOK Groq, Gemini, Claude serta OpenRouter. Katalog model dimuat dari penyedia. Pilihan dan kunci dikelola di Pengaturan.
- **Suara** memakai model lokal yang didukung atau TTS perangkat. Klip yang tersedia dapat ikut dalam ekspor deck. Lihat [panduan suara](docs/SUARA.md).
- **Bermain bersama** menyediakan latihan dua pemain melalui jaringan lokal. **Transfer profil** memakai koneksi langsung dengan verifikasi sertifikat lewat kode QR.
- **Berkas deck** dapat diimpor dan diekspor dengan format `.euy`. Transfer profil memakai format terpisah.

## Menjalankan aplikasi

Gunakan Flutter yang menyediakan Dart sesuai `pubspec.yaml`. Audit ini memakai Flutter 3.47.4 dan Dart 3.13.3. SDK yang lebih lama dapat gagal saat resolusi dependensi.

```sh
flutter --version
flutter pub get --enforce-lockfile
flutter devices
flutter run -d <device-id>
```

Pilih ID dari keluaran `flutter devices`. Untuk perubahan Dart/UI, gunakan hot reload atau restart. Perubahan plugin atau kode native memerlukan menjalankan ulang aplikasi.

## Pemeriksaan

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
git diff --check
python3 tool/audit_structure.py --list
```

Tema utama memakai warna navy solid, aksen teal dan font Nunito Sans. Animasi mengikuti pengaturan pengurangan gerakan perangkat. Dukungan fitur native berbeda menurut platform, terutama suara lokal.

## Dokumentasi

- [Arsitektur](docs/ARSITEKTUR.md) dan [batas keamanan](docs/KEAMANAN.md)
- [Audit pengalaman pengguna](docs/AUDIT-UX.md) dan [hasil audit kode](docs/AUDIT.md)
- [Fase 1](docs/FASE-1.md), [rencana saat ini](PLAN.md) dan [panduan skill](docs/SKILLS.md)
