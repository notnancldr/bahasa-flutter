# Rencana BYOK multi-provider untuk Basa

**Status — Diimplementasikan untuk v2.1.0.** Acuan awal adalah `main` pada `54bc0fb` (v1.1.0).

## Hasil yang diinginkan

Pengguna memasukkan API key miliknya di **Pengaturan → Mode Pemrosesan AI → Online**. Basa menyarankan penyedia, mengambil katalog model yang tersedia dan membantu memilih model untuk membuat deck. Pengguna dapat mengganti model atau kunci, memperbarui katalog dan memutus koneksi. AI lokal dan latihan tanpa AI tetap dapat digunakan.

**Batas deteksi otomatis.** Satu kunci dapat mengakses banyak model. Awalan kunci hanya memberi petunjuk tentang penyedia. Ketersediaan model berasal dari API dan keberhasilan membuat deck baru dapat dipastikan saat model digunakan. Aplikasi tidak menjanjikan model termurah, tercepat, atau kompatibel hanya berdasarkan nama.

## Alur pengguna

1. **Masukkan kunci.** Kolom tersamarkan. Saat pengguna mengetik, deteksi berjalan di perangkat tanpa permintaan jaringan. Contoh petunjuk adalah `gsk_` untuk Groq, `sk-ant-api` untuk Anthropic dan `sk-or-v1-` untuk OpenRouter. Format Google seperti `AIza` hanya menyarankan Gemini karena dapat dipakai oleh layanan Google lain. Format baru, ambigu atau tidak dikenal tetap bisa dipilih manual. Jangan menebak dari `sk-` saja.
2. **Periksa penyedia.** Tampilkan nama dan domain tujuan pada tombol, misalnya **Hubungkan ke Groq**. Pengguna bisa mengoreksinya. Jika awalan spesifik bertentangan dengan pilihan, hentikan dan minta koreksi. Hanya tombol ini yang memulai pengambilan katalog. Kunci tidak pernah dicoba ke beberapa layanan.
3. **Pilih model.** Tampilkan hasil yang bisa dicari, rekomendasi otomatis beserta alasan singkat, serta **Muat ulang**. Memeriksa katalog tidak mengirim topik deck atau menjalankan inferensi. Kunci yang tidak punya izin membaca katalog mendapat pesan khusus.
4. **Simpan pilihan.** Satu kunci per penyedia, satu pasangan penyedia dan model aktif. Kunci baru menggantikan yang lama hanya setelah katalog berhasil dimuat dan pengguna menyimpan pilihan. Tampilkan nama penyedia dan model aktif saat meninjau deck.
5. **Buat deck.** Sebelum permintaan pertama jelaskan bahwa topik, bahasa, tingkat, deskripsi dan kosakata yang sudah dihasilkan dalam sesi ini akan dikirim ke penyedia. Penggunaan dapat dikenai biaya. Untuk OpenRouter jelaskan bahwa permintaan dapat diteruskan ke layanan model. Tidak ada tes berbayar otomatis.

## Cakupan awal dan kontrak API

Target awal Android dan iOS mengikuti alur AI native saat ini. Web tetap menyediakan impor dan belajar tanpa meminta kunci. Empat penyedia memakai satu klien HTTP dengan tiga format pesan. Tautan berikut adalah acuan untuk katalog dan pembuatan teks.

| Penyedia dan host HTTPS | Katalog dengan GET | Pembuatan dengan POST | Autentikasi |
|---|---|---|---|
| Groq · `api.groq.com` | [`/openai/v1/models`](https://console.groq.com/docs/models) | [`/openai/v1/chat/completions`](https://console.groq.com/docs/api-reference) | Bearer |
| Gemini · `generativelanguage.googleapis.com` | [`/v1beta/models`](https://aistudio.google.com/api-reference/models/list-models) | [`/v1beta/models/{id}:generateContent`](https://ai.google.dev/api/generate-content) | [`x-goog-api-key`](https://ai.google.dev/gemini-api/docs/api-key) |
| Claude · `api.anthropic.com` | [`/v1/models`](https://platform.claude.com/docs/en/api/models/list) | [`/v1/messages`](https://platform.claude.com/docs/en/api/messages/create) | [`x-api-key` dan `anthropic-version`](https://platform.claude.com/docs/en/api/overview) |
| OpenRouter · `openrouter.ai` | [`/api/v1/models/user`](https://openrouter.ai/docs/api_reference/models) | [`/api/v1/chat/completions`](https://openrouter.ai/docs/api-reference/chat-completion) | [Bearer](https://openrouter.ai/docs/api_reference/authentication) |

**Model baru** dapat muncul setelah penyegaran tanpa pembaruan aplikasi selama kontrak API tetap sama. **Penyedia baru** memerlukan pendaftaran domain, autentikasi dan format tepercaya. Penyedia dengan format Chat Completions yang kompatibel dapat berbagi implementasi Groq dan OpenRouter. Jangan menerima URL bebas dari pengguna atau dari respons katalog.

## Aturan katalog dan pilihan otomatis

- Ambil semua halaman yang diperlukan. Ikuti `nextPageToken` Gemini dan `has_more` + `last_id` Claude. Batasi waktu, ukuran dan halaman, deteksi kursor berulang, serta tandai hasil yang belum lengkap. Normalisasi ID, nama tampilan, status aktif, kemampuan teks, dukungan JSON dan batas keluaran bila tersedia. Hilangkan duplikat per penyedia. Normalisasi awalan `models/` Gemini sekali saja.
- Singkirkan model yang jelas nonaktif atau hanya mendukung audio, gambar, embedding, atau moderasi. Gemini harus mendukung `generateContent`. Jika metadata kurang lengkap, tampilkan **Kompatibilitas belum diketahui** dan izinkan pilihan manual. Katalog sukses tidak menjamin izin inferensi.
- Pilih otomatis model terakhir yang masih tersedia untuk koneksi yang sama. Untuk koneksi baru, isi pilihan awal dengan kandidat teks yang paling sesuai berdasarkan dukungan JSON terstruktur dan kapasitas keluaran yang memadai. Jika beberapa kandidat setara, gunakan urutan ID yang stabil. Pengguna bisa menggantinya sebelum menyimpan. Jika semua kandidat meragukan, minta pilihan manual. Jangan memilih dari nama merek, urutan hasil API, atau daftar ID bawaan.
- Cache katalog di memori selama 15 menit per koneksi. Perbarui saat terhubung, saat pengguna meminta, atau saat membuka pemilih dengan cache kedaluwarsa. Buang cache dan abaikan respons lama saat kunci atau penyedia berubah. Jangan memuat katalog setiap kali widget dibangun atau setiap bagian deck dibuat.
- Jika model tersimpan hilang atau ditolak, muat ulang sekali, tunjukkan pilihan pengganti dan tunggu persetujuan. Jangan pindah penyedia atau model secara diam-diam. Jika API gagal, pertahankan konfigurasi terakhir dan bedakan status offline, kunci salah, izin kurang, kuota habis, katalog kosong dan layanan bermasalah.

## Arsitektur ramping

Alur pengaturan mengikuti **UI → Cubit/use case → repository → klien HTTP dan penyimpanan**. Alur deck tetap melalui `GenerateDeckBloc` serta `GenerateDeckRepositoryImpl`. Gunakan satu sumber status kesiapan untuk pengaturan, onboarding, halaman pembuatan dan pemeriksaan sebelum mengirim permintaan.

| Bagian | Perubahan yang direncanakan |
|---|---|
| Domain | Tipe Dart kecil untuk penyedia, metadata model dan pilihan aktif. Pisahkan data tampilan dari kredensial. |
| Data | Ganti `gemini_deck_generator_datasource.dart` yang mengunci `gemini-3.8-flash` dengan sumber data online bersama. Satu tabel konfigurasi penyedia dan tiga fungsi pemetaan permintaan/respons. Gunakan `http` sebagai dependensi langsung dan hapus `google_generative_ai` jika sudah tidak dipakai. |
| Pengaturan | Gunakan repository dan injeksi dependensi yang ada di `settings_dependencies.dart` dan `decks_dependencies.dart`. Tambahkan satu pembungkus penyimpanan kunci serta satu Cubit kecil untuk koneksi dan katalog. Tidak membuat SDK, BLoC atau berkas adapter terpisah untuk setiap merek. |
| Pembuatan deck | Pakai ulang `generateDeckChunks`, `AiDeckJsonParser`, progres dan `saveDeck`. Gunakan target kartu yang dipilih saat peninjauan. Sesuaikan ukuran bagian jika batas keluaran model diketahui lebih kecil. Kunci pilihan koneksi selama satu proses. |

Basa mengizinkan pembuatan deck tanpa jeda atau jatah harian untuk BYOK dan AI lokal. Batas API dan biaya dari penyedia tetap berlaku. Pilihan `disabled` dan Gemma lokal tetap berjalan tanpa kunci. Kunci debug pengembang tidak pernah menjadi cadangan untuk BYOK.

## Perlindungan data dan biaya

- Kunci hanya di memori secara default. Opsi **Ingat di perangkat ini** memakai [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) dengan penyimpanan terlindungi Android dan Keychain iOS. Kecualikan rahasia dari cadangan dan sinkronisasi. Bila penyimpanan gagal, tawarkan mode sesi. Jelaskan risiko perangkat yang telah disusupi. Jangan membundel kunci pengembang di aplikasi.
- Jangan menaruh kunci di URL, log, exception mentah, state yang dapat dicatat, analitik, `SharedPreferences`, SQLite, ekspor `.euy`, atau transfer profil. Hanya ID penyedia dan model yang boleh disimpan sebagai preferensi biasa. Bersihkan isian dan batalkan permintaan tertunda saat koneksi dihapus. Putuskan koneksi saat menghapus data, menghapus atau mengganti profil. Pertahankan pembersihan kunci Gemini lama.
- Gunakan HTTPS ke host terdaftar, autentikasi lewat header, tanpa mengikuti redirect. Perlakukan ID model sebagai data, validasi dan enkode sebelum dipakai pada path. Hindari membocorkan isi respons galat. Tidak ada server perantara milik Basa pada rancangan ini.
- Pisahkan percobaan ulang katalog dari inferensi. Perbaiki perilaku lama yang mencoba ulang semua galat hingga tiga kali. Untuk BYOK hentikan permintaan saat autentikasi, izin, model atau kuota ditolak. Hormati `Retry-After`. Jika status permintaan berbayar tidak jelas, minta konfirmasi sebelum mengulang. Simpan deck hanya jika jumlah kartu valid dan unik tepat sesuai target, baik untuk BYOK maupun Gemma lokal.

## Tahap implementasi

| Tahap | Lingkup dan ketergantungan | Kriteria selesai dan verifikasi |
|---|---|---|
| 1 | Deteksi, konfigurasi domain dan penyimpanan kunci | [x] Tes dengan kunci contoh membuktikan input ambigu tidak memicu jaringan, data sensitif tidak tercatat, serta simpan, ganti, hapus dan reset berfungsi. |
| 2 | Koneksi Groq sampai pemilihan model di `ai_settings_page.dart`, setelah 1 | [x] Dengan HTTP tiruan, satu klik hanya menghubungi host yang dipilih. Model baru muncul setelah refresh. Kunci gagal tidak merusak pilihan aktif. |
| 3 | Integrasi pembuatan deck di repository dan `generate_deck_page.dart`, setelah 2 | [x] Uji dari pilihan model hingga kartu tersimpan, progres, pembuatan berturut-turut, pembatalan, penolakan hasil yang tidak lengkap dan kegagalan tanpa pengulangan berbayar otomatis. |
| 4 | Gemini, Claude dan OpenRouter dalam klien yang sama, setelah 3 | [x] Uji kontrak setiap penyedia memakai data tiruan, termasuk paginasi, ekstraksi teks, keluaran JSON, katalog kosong, model dicabut, timeout, 401/403, 429 dan 5xx. |
| 5 | Konsistensi onboarding, pengaturan, impor dan terjemahan, setelah 4 | [x] Ganti ketergantungan UI pada `GeminiConfig.debugApiKey`. Pakai ulang layar koneksi dari onboarding. Verifikasi ID/EN, layar kecil, tema gelap, pilihan lewati, web, lokal dan hapus profil. Perbarui dokumentasi arsitektur dan keamanan. |

**Pemeriksaan setelah tahap 2 dan 4** — Jalankan tes fitur terkait dan `flutter analyze`. Cek respons yang tiba terlambat, pergantian kunci, redirect dan ketiadaan ID model tetap.

**Pemeriksaan akhir** — Jalankan `flutter gen-l10n`, pemeriksaan format, `flutter analyze`, `flutter test`, build Android dan web serta build iOS tanpa penandatanganan bila lingkungan mendukung. Periksa penyimpanan ulang setelah aplikasi ditutup. Gunakan data tiruan untuk tes otomatis. Verifikasi langsung dengan API nyata hanya jika tersedia kredensial pengujian yang sah dan persetujuan biaya. Laporkan terpisah apa yang berhasil diuji langsung dan apa yang hanya diuji dengan simulasi.

## Hasil verifikasi lokal

- Flutter 3.47.4 dan Dart 3.13.3. Resolusi dependensi dengan lockfile, generasi terjemahan, format 379 berkas, analisis statis dan 154 tes Flutter lulus.
- APK rilis Android ARM64 berhasil dibuat (55,0 MB). Verifikasi tanda tangan APK v2 lulus. Manifest hasil build menonaktifkan HTTP biasa dan merujuk kedua aturan pengecualian cadangan. Build masih memberi peringatan tentang Kotlin 2.2.20, plugin flutter_litert_lm dan font CupertinoIcons.
- Satu tes tambahan di Chrome memastikan alur web langsung menawarkan impor dan tidak menampilkan isian kunci. Build web berhasil.
- Tes HTTP tiruan mencakup keempat penyedia, autentikasi, paginasi, pemilihan manual dan otomatis, cache, penggantian kunci, kuota, respons terlambat serta penolakan model. Tes deck menulis ke SQLite di direktori sementara. Tes penyimpanan memakai implementasi tiruan plugin untuk simulasi membuka kembali aplikasi.
- Belum ada permintaan ke API asli, pengujian biaya, pengujian fisik Android Keystore atau Keychain, maupun pengujian model Gemma pada perangkat. Build iOS memerlukan Xcode lengkap. Konfigurasi proyek dan entitlements lulus pemeriksaan sintaks plutil.
- Target rilis Android ARM64 adalah `BASA.apk` versi `2.1.0+3`. Verifikasi sertifikat terhadap v1.1.0 dan cocokkan SHA-256 dengan aset GitHub setiap kali menerbitkan rilis.

## Rencana: alur Flashcard → Quiz dan status belajar per kartu

### Tujuan

Setiap kartu memiliki status belajar permanen per deck. Flashcard mengambil batch kartu baru berisi maksimal 10 item. Quiz hanya memakai kartu yang sudah masuk tahap belajar dan memberi prioritas pada kartu learning atau yang sering salah.

### Temuan kode saat ini

- Skema per-deck ada di `lib/core/utils/deck_db_loader.dart`. Tabel `cards` belum menyimpan status belajar dan belum memiliki migrasi untuk kolom baru.
- `StudyLocalDataSourceImpl.getSessionCards` membaca semua kartu lalu mengacaknya. `StartStudySessionUseCase` membaca semua kartu sekali lagi untuk pengecoh Quiz.
- `FlashcardBloc` dan `QuizBloc` memakai use case sesi yang sama. Saat ini Quiz dapat mengambil kartu new dan juga menerima semua kartu sebagai pengecoh.
- Jawaban dicatat ke `logs` dengan jenis pertanyaan dan ID sesi. Penyelesaian sesi memperbarui log sesi dan statistik harian. Penyelesaian Flashcard menjadi titik aman untuk mengubah status batch secara atomik.
- Halaman detail deck menampilkan tombol Quiz dan Flashcard melalui `DeckDetailsData` serta `DeckGameButtonsRow`. Data detail belum memiliki hitungan status.
- Halaman selesai Flashcard saat ini hanya menawarkan tombol selesai. Router Quiz belum menerima daftar ID kartu batch.

### Perubahan yang direncanakan

1. **Skema dan status kartu**
   - Tambahkan status `new`, `learning`, dan `mastered` pada kartu di SQLite per deck, dengan nilai awal `new`.
   - Saat database lama dibuka, tambahkan kolom dengan migrasi kompatibel. Jangan reset kartu atau log lama.
   - Backfill kartu dengan riwayat sesi Flashcard selesai ke `learning`. Tandai `mastered` setelah kartu dijawab benar pada sedikitnya dua sesi Quiz yang selesai. Kartu tanpa riwayat Flashcard tetap `new` kecuali ada keputusan berbeda untuk bypass di bawah.
   - Baca status menjadi enum domain dan kembalikan hitungan ketiga status bersama data detail deck.
   - Dalam satu transaksi, penyelesaian Flashcard mengubah hanya kartu yang tercatat pada sesi itu dari `new` ke `learning`. Sesi yang belum selesai tidak mengubah status.

2. **Pemilihan kartu dan Quiz**
   - Flashcard meminta hingga 10 kartu berstatus `new`. Sesi berikutnya mengambil batch new yang tersisa.
   - Quiz mengambil hanya kartu `learning` dan `mastered`. Daftar pengecoh juga difilter agar tidak pernah memasukkan kartu `new`.
   - Bila pool eligible lebih dari 10, pilih 7 kartu dari pool learning atau yang sering salah dan 3 kartu mastered. Isi slot yang kosong dari pool eligible lain, lalu acak urutan.
   - Bila pool memiliki 10 atau kurang kartu, gunakan semuanya tanpa menambahkan kartu new. Pertahankan fallback pengecoh berbasis teks saat pool belum cukup besar.
   - Dukung daftar ID opsional pada rute Quiz agar CTA setelah Flashcard dapat menguji batch yang baru selesai. Pembukaan Quiz biasa tetap memakai seleksi berbobot.

3. **Halaman detail deck**
   - Tambahkan bar progres tiga status dengan hitungan New, Learning, dan Mastered, serta teks lokal seperti “10/50 dipelajari”.
   - Ketika belum ada kartu eligible, tampilkan Mulai Flashcard sebagai aksi utama dan nonaktifkan Quiz dengan penjelasan singkat.
   - Setelah tersedia kartu learning atau mastered, aktifkan Quiz normal.
   - Tambahkan alur konfirmasi kecil untuk bypass. **Spesifikasi bypass perlu keputusan Anda sebelum implementasi.** Status learning didefinisikan sebagai sudah dipelajari lewat Flashcard, sedangkan Quiz dilarang mengambil kartu new. Karena itu Quiz yang langsung berjalan saat pool eligible kosong tidak dapat memenuhi kedua aturan sekaligus.

4. **Transisi setelah batch**
   - Perluas hasil/status selesai Flashcard agar membawa ID batch dan informasi apakah masih ada kartu new.
   - Tampilkan dua aksi setelah sesi selesai, “Lanjut Quiz (10 kartu ini)” dan “Lanjut 10 kartu berikutnya”. Sembunyikan atau nonaktifkan aksi batch berikutnya jika tidak ada kartu new tersisa.
   - CTA Quiz mengirim daftar ID batch melalui router. Pastikan daftar itu diverifikasi kembali terhadap status eligible di data layer.

5. **Terjemahan dan pengujian**
   - Tambahkan string Indonesia dan Inggris untuk status, hitungan, lock, bypass, keadaan pool kosong, dan aksi transisi melalui kedua ARB lalu generator l10n.
   - Tes mencakup migrasi dan backfill database lama, pemilihan batch Flashcard dan Quiz, perubahan status setelah sesi selesai, penentuan mastered, tampilan hitungan dan soft lock, callback bypass, serta transisi sesi.
   - Setelah disetujui, jalankan tes terkait dan analisis Dart. Simpan kode agar bisa diperiksa lewat hot reload. Tidak menjalankan build APK.

### File utama yang akan disentuh

- `lib/core/utils/deck_db_loader.dart`
- `lib/features/decks/deck_details/domain/entities/deck_card_item.dart`
- `lib/features/decks/deck_details/domain/entities/deck_details_data.dart`
- `lib/features/decks/deck_details/data/datasources/deck_details_local_data_source.dart`
- `lib/features/decks/study/data/datasources/study_local_data_source.dart`
- `lib/features/decks/study/domain/entities/study_session_result.dart`
- `lib/features/decks/study/domain/usecases/study_session_usecases.dart`
- `lib/features/decks/study/presentation/bloc/flashcard_bloc.dart`
- `lib/features/decks/study/presentation/bloc/quiz_bloc.dart`
- `lib/features/decks/study/presentation/pages/flashcard_page.dart` dan `quiz_page.dart`
- `lib/features/decks/study/presentation/widgets/flashcard_complete_view.dart`
- `lib/features/decks/deck_details/presentation/pages/deck_details_page.dart` dan `deck_game_buttons_row.dart`
- Kedua ARB serta tes pada `test/features/decks/study/` dan `test/features/decks/deck_details/`

### Keputusan bypass

**Disetujui B.** Pengguna boleh memilih maksimal 10 kartu baru yang sudah dipahami. Pilihan itu ditandai `learning` sebagai pengakuan pengetahuan sebelumnya, lalu dikirim sebagai pool Quiz khusus. Quiz tetap memvalidasi status dan hanya menerima kartu `learning` atau `mastered`.


### Hasil eksekusi

- Pilihan bypass B diterapkan: pengguna memilih maksimal 10 kartu baru, mengonfirmasi sudah memahami kartu tersebut, lalu kartu ditandai `learning` sebelum Quiz dibuka.
- Status kartu, migrasi database lama, filter soal dan pengecoh Quiz, progress tiga status, soft lock, serta CTA setelah batch Flashcard sudah diterapkan.
- Tes terarah lulus dan `flutter analyze` pada kode deck, study, router, serta migrasi tidak menemukan masalah.
- Perubahan disimpan untuk dicoba melalui hot reload. APK tidak dibangun.

## Rencana: multi-API key, fallback model, dan chunk yang bisa dilanjutkan

**Status: disetujui dan diimplementasikan.** Perubahan disimpan untuk diperiksa lewat hot reload/restart. APK tidak dibangun.

### Tujuan dan temuan kode saat ini

- Pengguna dapat menyimpan beberapa koneksi, termasuk beberapa key untuk provider yang sama. Tiap koneksi punya label, model pilihan, status primary, dan posisi cadangan.
- Key tetap berada di `flutter_secure_storage` atau memori sesi. Jangan letakkan key di SharedPreferences, SQLite, log, `.euy`, pesan galat, atau draft.
- Jika pembuatan gagal, pengguna dapat memilih model lain pada key yang sama, memilih/menambahkan key lain, atau menyimpan kartu yang sudah selesai.
- Chunk valid disimpan segera sebagai draft lokal. Melanjutkan memakai hanya jumlah kartu yang belum terpenuhi dan mengirim semua kata yang telah dibuat sebagai daftar pengecualian.
- `OnlineAiRepositoryImpl` memakai map yang dikunci oleh provider, jadi key kedua untuk provider yang sama menimpa koneksi pertama. `AiKeyStore` menyimpan satu snapshot vault secure-storage dengan daftar provider sebagai penanda nonrahasia di SharedPreferences.
- `generateDeckChunks` mengakumulasi kartu di memori, sementara `GenerateDeckRepositoryImpl` menyimpan deck hanya setelah jumlah target terpenuhi. Saat salah satu request gagal, kartu sesi itu tidak tersedia untuk dilanjutkan.
- `AiFailure` sudah membedakan key salah, model, kuota, offline, layanan, dan output rusak, tetapi kebijakan error belum membedakan kapan boleh mencoba model lain. Error view sekarang hanya menawarkan kembali ke beranda atau pengaturan.

### Keputusan arsitektur

1. **Identitas koneksi, bukan provider, menjadi kunci akun.** Tambahkan ID acak lokal yang tidak memuat rahasia. Satu profil berisi ID, label, provider, model, dan referensi key di memori. Beberapa profil boleh memakai provider sama.
2. **Vault berversi tetap menjadi satu nilai secure-storage.** Snapshot terlindungi memuat profil yang diingat, key, label, pilihan model, primary ID, dan urutan cadangan. SharedPreferences hanya menyimpan penanda bahwa vault tersedia dan preferensi `autoFallback`; tidak pernah menyimpan key atau snapshot berisi key. Key yang tidak diingat hanya hidup di memori.
3. **Migrasikan vault lama tanpa kehilangan koneksi.** Saat snapshot v2 belum ada, baca format v1 dari secure storage, validasi, ubah menjadi satu profil ber-ID, tulis format baru, lalu hapus format lama. Marker SharedPreferences lama dibaca hanya untuk kompatibilitas dan diganti dengan penanda keberadaan vault.
4. **Primary menentukan koneksi awal.** Daftar cadangan dan urutannya ditampilkan pada pemilih koneksi setelah kegagalan. Key lain tidak dicoba diam-diam. Mengganti koneksi untuk deck yang sedang dibuat menjadi pilihan eksplisit pengguna.
5. **Auto-Fallback model mati secara default.** Jika dinyalakan, hanya coba model lain yang belum dipakai pada provider dan key yang sama. Kegagalan 401 langsung membuka pilihan/tambah koneksi dan tidak mencoba model lain pada key itu. Offline menghentikan proses dan menyimpan draft untuk dilanjutkan manual. Untuk 429, hormati `Retry-After`; jangan menembus masa tunggu. Batasi percobaan alternatif per chunk dan jangan mengulang model yang sama.
6. **Fallback mencakup validasi isi chunk.** Operasi per chunk mencakup request, decode JSON, dan validasi kartu. Dengan begitu JSON yang rusak dapat memicu fallback model sesuai toggle. Jangan ulangi keseluruhan deck.
7. **Draft berisi kartu, bukan kredensial.** Simpan satu draft aktif di folder lokal privat aplikasi sebagai JSON berversi. Tulis atomik lewat berkas sementara lalu rename setelah satu chunk valid. Draft memuat ID stabil, metadata deck/request, target, kartu unik, nama/keterangan yang sudah didapat, serta informasi percobaan model yang aman. Jangan sertakan API key atau isi error mentah.
8. **Resume memerlukan tindakan pengguna.** Setelah error atau aplikasi dibuka ulang, tampilkan jumlah kartu yang aman dan aksi lanjut, simpan yang sudah jadi, atau buang draft. Jangan mengirim request otomatis saat restore.
9. **Simpan parsial hanya setelah konfirmasi.** `Simpan kartu yang sudah jadi saja` aktif bila ada setidaknya satu kartu valid. Deck akhir menyimpan jumlah aktual dan memakai ID draft yang stabil, supaya pemulihan setelah proses berhenti tidak membuat deck duplikat. Hapus draft hanya setelah penyimpanan deck berhasil.

### Rencana implementasi berurutan

#### Tahap 1 — Banyak koneksi dengan vault aman

- Ubah tipe koneksi agar memiliki ID dan label yang stabil. Ubah repository dari `Map<AiProvider, _Account>` menjadi kumpulan profil berdasarkan ID. Tambahkan aksi tambah, pilih, rename, atur primary, ubah urutan cadangan, ganti model, dan putuskan satu koneksi.
- Perbarui `AiKeyStore` untuk snapshot secure-storage v2 dan migrasi satu koneksi per provider dari v1. Simpan hanya marker vault dan toggle boolean biasa di SharedPreferences.
- Perbarui halaman/kubit Online AI supaya menampilkan daftar beberapa koneksi, badge Primary, label, urutan cadangan, dan form tambah key baru tanpa menghapus koneksi lain. Key tetap tersamarkan dan dikosongkan setelah katalog diperiksa.
- Buat pemeriksaan `run` dan pembatalan request memakai ID koneksi. Disconnect satu profil tidak boleh membatalkan request profil lain; reset semua koneksi tetap membatalkan request aktif.

**Kriteria selesai tahap 1:** dua key pada provider sama dapat disimpan, dipilih, diurutkan, diputuskan satu per satu, lalu dipulihkan setelah aplikasi dibuka ulang. Migrasi vault lama mempertahankan key/model tanpa membuat duplikat. Pemeriksaan SharedPreferences, SQLite, log, dan ekspor memastikan tidak ada nilai key.

#### Tahap 2 — Klasifikasi error dan pilihan fallback

- Pertahankan status terstruktur tanpa membawa body respons sensitif ke UI. Pastikan 401, 403, 404/model hilang, 429, 5xx, offline, timeout, dan output JSON rusak dapat dibedakan.
- Tambahkan toggle Auto-Fallback di pengaturan koneksi, default OFF. Model cadangan harus berasal dari katalog koneksi yang sama, kompatibel untuk teks/JSON, belum dicoba pada chunk itu, serta tetap menghormati batas Retry-After.
- Ganti error view dengan bottom sheet yang memberi pilihan sesuai penyebab: **Coba model lain di API key ini**, **Pilih/tambah API key**, **Lanjutkan nanti**, dan bila tersedia **Simpan kartu yang sudah jadi saja**. Untuk 401 tampilkan langsung pemilih/tambah key tanpa opsi model dari key yang gagal. Untuk offline tampilkan status jeda tanpa mencoba provider lain.
- Tampilkan model/key yang akan dipakai sebelum request lanjutan. Tunjukkan bahwa fallback dapat mengirim request berbayar baru; jangan mencetak key atau respons mentah.

**Kriteria selesai tahap 2:** auto-fallback tetap nonaktif pada instalasi baru. Saat aktif, error retryable menghindari model yang gagal dan pindah terbatas ke model lain pada provider/key yang sama. 401 langsung meminta key lain, offline tidak melakukan fallback, dan pilihan manual tidak mengubah primary permanen tanpa persetujuan.

#### Tahap 3 — Draft chunk, resume, dan simpan parsial

- Tambahkan penyimpanan draft lokal atomik yang bisa diinjeksi direktori sementara pada tes. Simpan hanya setelah satu chunk berhasil diparse, divalidasi, dan dideduplikasi.
- Ubah generator chunk menerima kartu awal dari draft, target total, dan callback komit per chunk. Progress naik setelah write draft sukses. Prompt lanjutan meminta tepat sisa jumlah kartu dan menyertakan seluruh kata yang sudah tersimpan sebagai pengecualian.
- Pertahankan draft dan request di state/repository ketika error. Pilihan model lain atau koneksi lain hanya melanjutkan kekurangan kartu; key yang gagal tidak disimpan ke draft.
- Tambahkan aksi simpan parsial dan buang draft. Gunakan jalur `saveDeck` yang ada untuk deck lengkap maupun parsial, lalu hapus draft sesudah transaksi sukses. Saat aplikasi dimulai kembali, tawarkan resume atau buang, tanpa request jaringan otomatis.
- Pastikan pemakaian AI lokal yang berbagi generator tetap berfungsi. Jika draft hanya diaktifkan untuk BYOK, pertahankan kontrak/generator lokal yang ada dan verifikasi tidak berubah.

**Kriteria selesai tahap 3:** jika chunk berikutnya gagal, chunk yang sudah sukses tetap terlihat di draft. Setelah ganti model/key, request hanya menargetkan jumlah yang kurang, prompt mengecualikan semua kata tersimpan, dan tidak ada kartu duplikat pada hasil. Setelah simpan parsial/berhasil, draft dihapus dan restore tidak membuat deck kedua.

#### Tahap 4 — UI, terjemahan, dan verifikasi

- Tambahkan terjemahan ID/EN untuk label koneksi, Primary, urutan cadangan, toggle Auto-Fallback, pilihan error, jeda offline, progress draft, resume, simpan parsial, dan buang draft.
- Tambahkan tes storage/repository, fallback provider tiruan, penyimpanan draft per chunk, resume dengan model/key berbeda, deduplikasi, simpan parsial, restore setelah restart, dan alur UI layar kecil.
- Jalankan tes Flutter yang relevan, `flutter analyze`, dan `git diff --check`. Tidak build APK atau platform lain.

### File utama yang kemungkinan disentuh

- `lib/features/settings/domain/repositories/online_ai_repository.dart`
- `lib/features/settings/data/datasources/ai_key_store.dart`
- `lib/features/settings/data/datasources/online_ai_client.dart`
- `lib/features/settings/data/repositories/online_ai_repository_impl.dart`
- `lib/features/settings/presentation/bloc/online_ai_cubit.dart`
- `lib/features/settings/presentation/pages/online_ai_page.dart`
- `lib/features/settings/settings_dependencies.dart`
- `lib/features/decks/generate_deck/domain/entities/deck_generation_request.dart` dan `generated_deck_result.dart`
- `lib/features/decks/generate_deck/domain/repositories/generate_deck_repository.dart`
- `lib/features/decks/generate_deck/data/datasources/generate_deck_chunks.dart`
- `lib/features/decks/generate_deck/data/repositories/generate_deck_repository_impl.dart`
- Tambahan satu model dan satu data source/repository draft kecil di `generate_deck/data/`
- `lib/features/decks/generate_deck/presentation/bloc/generate_deck_bloc.dart`, `generate_deck_state.dart`, `generate_deck_event.dart`
- `lib/features/decks/generate_deck/presentation/pages/generate_deck_page.dart` dan `widgets/deck_generation_error_view.dart`
- `lib/l10n/app_id.arb`, `lib/l10n/app_en.arb`, tes pada `test/features/settings/` dan `test/features/decks/generate_deck/`

### Checkpoint dan batas kerja

- Setelah Tahap 1: verifikasi migrasi vault v1, beberapa koneksi provider sama, dan tidak ada key di penyimpanan nonrahasia.
- Setelah Tahap 2: verifikasi matriks error 401/404/429/5xx/JSON/offline dengan HTTP tiruan dan pastikan jumlah request fallback terbatas.
- Setelah Tahap 3: verifikasi kegagalan setelah satu chunk, resume, hasil unik tepat target, simpan parsial, dan pemulihan setelah restart.
- Kode cukup disimpan untuk hot reload/restart; tidak ada build APK.

### Hasil eksekusi

- Vault secure-storage v2 sekarang menyimpan beberapa koneksi ber-ID, termasuk beberapa key pada provider yang sama. Label, model, primary dan urutan cadangan ikut dipulihkan; SharedPreferences hanya menyimpan marker dan toggle Auto-Fallback.
- Auto-Fallback mati secara default. Kegagalan 401/403, offline, kuota dan timeout tidak mencoba model lain. Error model, JSON rusak, layanan 5xx dan 429 masuk kebijakan fallback yang dibatasi. Jika penyedia memberi Retry-After aktif, request alternatif berhenti sampai pengguna melanjutkan setelah masa tunggu; aplikasi tidak menembus batas itu.
- Setiap chunk BYOK yang valid tersimpan sebagai draft lokal atomik tanpa API key. Resume menggunakan kartu yang sudah ada sebagai pengecualian, hanya meminta kekurangannya, dan memeriksa ID deck agar pemulihan tidak menggandakan deck yang telah tersimpan. Tersedia lanjut, pilih/tambah koneksi, simpan parsial, dan buang draft.
- UI koneksi dan error tersedia dalam bahasa Indonesia dan Inggris. Model/koneksi baru dipilih lewat tindakan pengguna; tidak ada key lain yang dicoba diam-diam.
- Dengan Flutter 3.47.4/Dart 3.13.3, `flutter analyze` lulus tanpa isu dan seluruh 180 tes Flutter lulus. Pemeriksaan `git diff --check` lulus.
- APK yang disiapkan menggunakan sertifikat yang sama dengan v2.1.0 (SHA-256 sertifikat `8261db45ced42fd1c1b54519b1a745bb44d93859f0ad606f9dbbf98d16a8f057`).
