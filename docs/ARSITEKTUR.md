# Peta kode Basa

## Jalur aplikasi

`lib/main.dart` menyiapkan aplikasi dan dependensi. `lib/core/router/app_router.dart` dan `app_routes.dart` mengatur navigasi serta pengalihan berdasarkan profil dan onboarding.

```mermaid
flowchart LR
  A[main.dart] --> B[Router]
  B --> C[Login dan onboarding]
  B --> D[Beranda]
  D --> E[Deck dan latihan]
  D --> F[Laga]
  D --> G[Pengaturan]
```

Fitur umumnya memakai lapisan presentation, domain dan data. Ikuti dependensi lewat pabrik `*_dependencies.dart` serta BLoC/Cubit sebelum mengubah kontrak. Beberapa fitur berbagi tipe dan layanan.

| Fitur | Titik masuk relatif ke `lib/features/` |
|---|---|
| Profil dan transfer | `login/`, `core/server/` relatif ke `lib/` |
| Beranda | `home/presentation/`, `home/data/datasources/home_local_data_source.dart` |
| Deck | `decks/decks_dependencies.dart`, `decks/deck_details/`, `decks/deck_history/` |
| Latihan | `decks/study/` untuk Flashcard dan Quiz |
| Generate | `decks/generate_deck/` dan repository AI di `settings/` |
| Impor/ekspor | `decks/import_deck/` dan `voice/euy_audio.dart` |
| Suara | `voice/`, `assets/voices.json` relatif ke root |
| Laga | `multiplayer/` |
| Pengaturan | `settings/settings_dependencies.dart`, `settings/` |

## Penyimpanan

- `lib/core/utils/main_db_loader.dart` membuka `basa.sqlite` dengan tabel `decks` dan `global_daily_activity`.
- `lib/core/utils/deck_db_loader.dart` membuka `decks/deck_<id>.sqlite` dengan tabel `cards`, `sessions`, `logs` dan `daily_deck_stats`. Pembukaan juga menjalankan migrasi kolom dan backfill yang ada.
- `cards.studyStatus` menyimpan status `new`, `learning` atau `mastered`. `audioPath` menunjuk klip lokal bila tersedia.
- `SharedPreferences` menyimpan preferensi dan profil. Kunci AI tersimpan di `flutter_secure_storage` melalui `ai_key_store.dart`. Draf generator tersimpan di direktori Application Support.
- `sqlite_platform.dart` memilih implementasi SQLite sesuai platform. Fitur native memiliki batasan platform tersendiri.

## Kontrak data

- Model `.euy` ada di `decks/import_deck/data/models/`. Berkas berupa objek JSON UTF-8 dengan batas 8 MiB.
- Properti deck wajib adalah `id`, `name`, `language`, `difficulty`, `rolePlay`, `explanationRolePlay` dan `listCards`. Nilai kesulitan adalah `beginner`, `intermediate` atau `expert`.
- Setiap kartu memuat `idCard`, `defaultLanguage`, `translation`, `phoneticLang`, `additionalContext`, `reps`, `correctAnswer` dan `finalScore`. Klip `audio` bersifat opsional. Jika ada audio, akar JSON memakai `audioVersion` bernilai 1. Lihat [suara](SUARA.md) untuk validasi klip.
- Status belajar dan kunci BYOK tidak menjadi bagian dari ekspor `.euy`.
- Transfer profil memakai `lib/core/server/transfer_payload.dart` dan tidak menyertakan kunci BYOK. Batas jaringan dijelaskan di [keamanan](KEAMANAN.md).
- Generator membagi target menjadi beberapa bagian. `generation_draft_store.dart` menyimpan hasil yang berhasil dan `generate_deck_chunks.dart` menyaring hasil sebelum meminta sisanya.
- `settings/data/datasources/online_ai_client.dart` menangani API penyedia. Repository mengelola koneksi, katalog dan kebijakan fallback. Pilihan model tetap dapat diisi manual jika metadata tidak mencukupi.

## UI dan pengujian

Tema dan komponen gerak bersama ada di `lib/core/theme/` dan `lib/core/widgets/`. Teks UI ada di kedua ARB di `lib/l10n/`. Tes mengikuti struktur fitur di `test/`. Jalankan generator lokalisasi setelah mengubah ARB.
