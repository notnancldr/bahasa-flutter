# Peta kode Basa

## Jalur aplikasi

```mermaid
flowchart LR
  A[main.dart] --> B[AppBootstrap]
  B --> C[MaterialApp.router]
  C --> D{Profil dan onboarding lengkap?}
  D -- Belum --> E[Login baru atau transfer]
  E --> F[Pilihan AI atau lewati]
  F --> G[Home]
  D -- Ya --> G
  G --> H[Deck dan latihan]
  G --> I[Multiplayer]
  G --> J[Pengaturan]
```

`lib/main.dart` memasang LocaleCubit, ThemeBloc, AccountBloc, MultiplayerBloc dan GenerateDeckBloc. GoRouter mengecek profil lokal dan status onboarding. Pemeriksaan itu mengatur navigasi dan tidak memberi hak akses jaringan.

## Titik masuk per pekerjaan

Semua jalur fitur di bawah relatif terhadap `lib/features/`. Masing-masing fitur utama memiliki pabrik dependensi di `<fitur>_dependencies.dart`.

| Fitur | Telusuri dari | Data yang disentuh |
|---|---|---|
| Login | `login/presentation/bloc/login/` dan `login/presentation/bloc/transfer/` | Profil, onboarding dan pemulihan |
| Home | `home/domain/entities/home_dashboard.dart` dan `home/data/datasources/home_local_data_source.dart` | Streak, rekomendasi dan lima deck terbaru |
| Deck | `decks/decks_dependencies.dart` → `deck_details/`, `deck_history/`, `study/` | Metadata, kartu, sesi dan statistik |
| Impor dan AI | `decks/import_deck/`, `decks/generate_deck/` → `decks/data/datasources/save_deck.dart` | Satu transaksi SQLite untuk metadata dan kartu |
| Suara Flashcard | `voice/voice_model.dart` → `voice_catalog.dart`, `voice_jobs.dart`, `synthesis.dart`, `clips.dart` dan `euy_audio.dart` | [Katalog, sintesis lokal, penyimpanan dan pertukaran klip](SUARA.md) |
| Multiplayer | `multiplayer/data/datasources/multiplayer_{client,server}.dart` | Kuis dua pemain, TLS dan SSE |
| Pengaturan | `settings/settings_dependencies.dart` → `settings/data/datasources/` | Profil, tema, preferensi, ekspor dan penghapusan |

## Penyimpanan dan batas modul

- `lib/core/utils/main_db_loader.dart` membuka `basa.sqlite` untuk `decks` dan `global_daily_activity`. `lib/core/storage/sqlite_platform.dart` memilih SQLite FFI native atau SQLite WASM dengan IndexedDB saat dibangun untuk web.
- `lib/core/utils/deck_db_loader.dart` membuka `decks/deck_<id>.sqlite` untuk `cards`, `sessions`, `logs` dan `daily_deck_stats`. Skema dibentuk saat basis data dibuka. Perubahan kolom lama perlu migrasi tersendiri.
- `AiModelType.disabled` menyimpan pilihan untuk melewati AI. `GenerateDeckPage` memeriksa ketersediaan model sebelum membuka formulir. `GenerateDeckRepositoryImpl` memeriksa lagi sebelum menjalankan model.
- `SharedPreferences` menyimpan profil JSON, tema, notifikasi, pilihan AI dan status onboarding. Jangan simpan kredensial di sana.
- `login/data/services/model_download_service.dart` mengunduh model ke folder dukungan aplikasi. Nama lokal lama dipertahankan. Periksa nama model pada URL sumber sebelum menulis spesifikasi.
- `.euy` adalah objek JSON UTF-8. Periksa `euy_deck_model.dart` dan `euy_card_model.dart` untuk nama properti. Cadangan transfer memakai skema berbeda di `lib/core/server/transfer_payload.dart`.
- Pengirim berangkat dari Settings, penerima dari Login. `lib/core/server/transfer_events.dart` membawa status tanpa mengimpor HTTP ke domain. Lihat [alur transfer](KEAMANAN.md).
- Ada dependensi lintas fitur. Login memakai profil dari Settings, generator memakai layanan unduh Login, dan Study memakai data Deck Details. Telusuri pemanggil sebelum memindahkan tipe publik.

## AI online di Android dan iOS

- Onboarding dan Pengaturan membuka `settings/presentation/pages/online_ai_page.dart`. `OnlineAiCubit` memuat katalog dan menangani simpan serta putus koneksi. `SettingsDependencies.onlineAi` membagikan satu repository ke pengaturan, pembuat deck, login dan penghapusan data.
- `settings/domain/repositories/online_ai_repository.dart` berisi kontrak dan tipe Dart tanpa kunci di objek tampilan. `online_ai_repository_impl.dart` mengelola satu koneksi per penyedia, satu pilihan aktif, pemeriksaan sebelum simpan dan cache 15 menit di memori. `ai_key_store.dart` hanya menyimpan pilihan yang disetujui pengguna.
- `settings/data/datasources/online_ai_client.dart` berbagi satu klien untuk empat katalog dan tiga format pembuatan teks. Model baru dapat ditemukan lewat **Muat ulang**. Metadata yang tidak memadai memerlukan pilihan manual. Lihat [kontrak penyedia](../PLAN.md).
- `GenerateDeckPage` meneruskan target kartu dan koneksi yang ditinjau ke `GenerateDeckBloc`. `DeckGenerationRequest` menentukan ukuran tiap bagian dan jumlah maksimum permintaan. `generateDeckChunks` menyaring kartu kosong dan duplikat, lalu meminta sisanya. `GenerateDeckRepositoryImpl` memeriksa mode, koneksi dan jumlah kartu sebelum menyimpan. `saveDeck` memeriksa pembatalan sebelum transaksi SQLite.
- Tes utama ada di `test/features/settings/online_ai*_test.dart` dan `test/features/decks/generate_deck/online_generation_test.dart`. Gunakan HTTP tiruan dan direktori sementara, tanpa kunci asli.
