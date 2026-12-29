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

## Rencana aktif — AI Voice lokal untuk Flashcard dan audio .euy

**Disetujui pemilik dan disimpan sebagai perubahan lokal.** Lihat [panduan implementasi dan cakupan suara](docs/SUARA.md). Analisis statis Dart telah dilakukan. Build, pengujian runtime di perangkat dan publikasi katalog belum dilakukan. Daftar di bawah tetap menjadi kriteria penerimaan untuk verifikasi perangkat. Endpoint dan kunci publik belum dikonfigurasi.

### Perilaku yang dituju

- Di tinjauan pembuatan deck, tampilkan bahasa target, suara yang akan dipakai, ukuran unduhan aktual dan ruang terpasang. Pilihan awal **Otomatis**, dengan opsi **Suara natural** dan **Suara perangkat saja**. Sediakan opsi melewati unduhan. Gunakan bahasa deck yang dinormalisasi ke BCP 47, termasuk pemetaan kode lama. Bacakan `translation` yang tampil di sisi pertanyaan, satu klip per kartu. `defaultLanguage` adalah artinya dan `phoneticLang` adalah panduan baca.
- Setelah deck berhasil tersimpan, siapkan audio otomatis. Pengguna bisa langsung belajar, melihat progres, membatalkan, atau melanjutkan dari Detail Deck. Tampilkan jumlah klip yang siap, gagal dan tersisa. Kegagalan suara tidak membatalkan penyimpanan deck atau mengulangi permintaan AI.
- Ketuk speaker untuk memutar berkas lokal yang valid, termasuk hasil impor. Jika klip belum ada atau gagal diputar, gunakan suara offline OS yang sesuai lewat `flutter_tts`. Tidak ada unduhan saat belajar. Saat suara OS tidak tersedia, tampilkan petunjuk memasang suara offline atau menyiapkan audio deck. Latihan tetap berfungsi.
- Sesudah seluruh klip selesai, tutup sesi model lalu tawarkan **Hapus model (ukuran)** atau **Simpan sementara**. Jelaskan bahwa audio kartu tetap tersedia. Cache sementara diusulkan kedaluwarsa setelah 7 hari tanpa pemakaian, dibersihkan saat aplikasi dibuka atau saat mengelola model. Penutupan dialog menyimpan sementara. Tunda penghapusan selama model dipakai pekerjaan lain.
- Di **Pengaturan → Suara AI**, tampilkan mode, model terpasang, bahasa, versi, lisensi, pemakaian ruang, waktu terakhir dipakai dan tombol hapus per model. Bedakan ukuran model bersama dan audio per deck. Detail Deck menyediakan **Siapkan audio**, **Lanjutkan** dan **Ekspor .euy** sesuai status. Teks dan aksesibilitas mengikuti ARB Indonesia dan Inggris.

### Pemilihan model dan sumber

| Tier | Kandidat dan perkiraan awal | Aturan |
|---|---|---|
| 1 | KittenTTS Nano INT8, 15–25 MB | Khusus Inggris, pilihan otomatis pertama jika kompatibel. |
| 2 | Piper VITS, 15–65 MB per suara | Pilih paket paling ringan yang sesuai bahasa dan varian. Prioritaskan Jerman, Prancis, Spanyol, Jepang dan Korea. Inggris dapat memakai Piper jika Nano tidak tersedia. |
| 3 | Kokoro-82M, 80–320 MB | Hanya jika pengguna memilih natural dan paket benar-benar mendukung bahasa serta speaker itu. Pakai satu paket bersama bila multibahasa. Jika tidak tersedia, kembali ke otomatis sebelum mengunduh. |
| 4 | Suara OS, 0 MB model dari Basa | Untuk bahasa tanpa paket layak, misalnya Indonesia, atau jika pengguna melewati unduhan. Suara OS mungkin perlu dipasang di perangkat. |

Angka di atas adalah sasaran. Ukuran unduhan, ekstraksi, dan kebutuhan RAM berbeda. Pilih satu paket sebelum mulai, gunakan ulang cache yang valid, jangan mengunduh seluruh tier saat terjadi error. Saat unduhan gagal, pakai model cocok yang sudah ada atau OS dan tawarkan coba lagi. Jangan mengganti bahasa untuk mengejar ukuran. Untuk bahasa dengan varian berbeda, utamakan locale persis lalu hanya varian yang dinyatakan cocok.

Gunakan satu runtime inferensi suara `sherpa_onnx` di Android/iOS. Periksa [konfigurasi Dart](https://pub.dev/documentation/sherpa_onnx/latest/sherpa_onnx/OfflineTtsModelConfig-class.html), [Kitten](https://k2-fsa.github.io/sherpa/onnx/tts/kitten), [konversi Piper](https://k2-fsa.github.io/sherpa/onnx/tts/piper.html) dan [paket Kokoro](https://k2-fsa.github.io/sherpa/onnx/tts/pretrained_models/kokoro.html). Dukungan bahasa dalam daftar umum Sherpa belum menjamin tersedianya paket Piper yang cocok. Verifikasi khusus Jepang dan Korea, termasuk pemrosesan aksara. Jika belum ada paket yang lolos, pakai tier 4 dan laporkan cakupan aktual. [flutter_tts](https://pub.dev/packages/flutter_tts) hanya untuk suara lokal OS. Periksa pemasangan dan atribut kebutuhan jaringan di Android, pilih suara lokal yang tersedia di iOS. Jika lokalitas tak dapat dipastikan, jangan kirim teks ke layanan jaringan.

### Urutan implementasi setelah persetujuan

Ikuti halaman → Cubit/BLoC → use case → kontrak Dart → repository/data. Setiap nomor menggunakan hasil tahap sebelumnya kecuali dependensi lain disebutkan. Gunakan pabrik dependensi yang ada dan pisahkan layanan suara dari BYOK, Gemma, serta transfer profil.

#### A. Katalog dan keputusan offline

- [ ] **1. Tentukan paket yang layak.** Di `pubspec.yaml` dan adaptor native, pilih versi Sherpa yang menyediakan Kitten, VITS dan Kokoro. Periksa target Android/iOS, ABI, koeksistensi pustaka native dan registrasi TTS Android. Jangan sertakan bobot di APK. Buat daftar aset lengkap per paket, termasuk token, suara, leksikon dan data fonem yang diperlukan. Cek lisensi runtime, data pendukung, model dan masing-masing suara beserta ketentuan atribusi dan distribusi klip. Keluarkan CC BY-NC, lisensi tidak jelas dan paket yang belum disetujui untuk penggunaan komersial. Catat hasil per suara.
- [ ] **2. Buat katalog dinamis.** Di `lib/features/voice/`, sediakan manifest JSON bawaan kecil dan pembaca pembaruan HTTPS berversi. Kontrak berisi `schemaVersion`, revisi, ID dan versi paket, keluarga runtime, versi minimum, locale, speaker, tier, URL, byte unduhan/terpasang, SHA-256, daftar aset, lisensi, sumber dan atribusi. Validasi skema, ukuran dan URL. Gunakan sumber tepercaya, manifest bertanda tangan dengan kunci publik tertanam untuk pembaruan jarak jauh, dan tolak revisi mundur. Pertahankan versi valid terakhir atau bawaan bila offline atau invalid. Kunci privat tidak masuk aplikasi. Siapkan file contoh dan petunjuk penerbitan. Endpoint publik dan kunci penerbit belum diberikan. Sampai keduanya tersedia gunakan katalog bawaan. Pembaruan tanpa rilis mencakup paket yang didukung adaptor terpasang.
- [ ] **3. Terapkan pemilih di domain.** Saring izin, kecocokan platform, bahasa, mode, ruang dan cache. Hubungkan ke `deck_generation_review_step.dart`. Cek kasus Inggris, Piper non-Inggris, natural tersedia/tidak, Indonesia, locale tak dikenal dan offline. Hasilnya satu ID paket atau OS, tanpa permintaan model tambahan.

**Titik cek A** — Tinjau matriks pilihan dan pastikan katalog rusak tidak menggantikan katalog valid. Tidak ada kredensial BYOK atau teks kartu dalam permintaan suara.

#### B. Siapkan klip tanpa memblokir belajar

- [ ] **4. Unduh dan kelola cache.** Gunakan HTTP streaming, direktori dukungan aplikasi privat, batas waktu, pembatalan, satu unduhan per ID/versi dan berkas sementara. Hitung ruang untuk arsip, ekstraksi dan audio. Verifikasi panjang dan SHA-256 sebelum ekstraksi terbatas. Tolak jalur keluar direktori, symlink, entri berlebih dan hasil ekstraksi melebihi batas. Aktifkan paket lengkap dengan rename atomik. Cek unduhan terputus, disk penuh dan cache rusak.
- [ ] **5. Sintesis lokal.** Buat satu pekerja isolate dengan satu sesi Sherpa aktif, proses kartu berurutan dan lepaskan sesi saat selesai, batal atau gagal. Hindari menahan model AI pembuat deck dan model suara besar bersamaan. Batasi panjang input, jumlah sampel dan durasi. Gunakan AAC-LC mono dalam M4A, target 48 kbps, melalui encoder platform Android dan iOS. Buang PCM setelah tiap klip. Cek file bisa dibaca, memiliki durasi dan tidak kosong sebelum dipublikasikan.
- [ ] **6. Simpan dan lanjutkan.** Gunakan kolom nullable `cards.audioPath` di `deck_db_loader.dart` dan folder privat `deck_audio/<id-deck-tervalidasi>/`. Simpan nama relatif hasil hash ID kartu, teks, bahasa dan versi suara, tanpa memakai nama dari luar sebagai jalur. Tulis ke file sementara, rename lalu perbarui SQLite hanya jika kartu masih sama. Simpan status antrean tanpa teks atau kunci, lanjutkan hanya kartu yang belum siap. Bersihkan file yatim jika proses putus. Verifikasi penggantian teks, pembatalan dan pemulihan setelah restart.

**Titik cek B** — Satu deck menggunakan satu model aktif. Klip selesai dapat diputar tanpa model. Gangguan di satu kartu tidak merusak kartu lain.

#### C. Hubungkan alur aplikasi

- [ ] **7. Antrean dan dialog.** Hubungkan hasil penyimpanan sukses di `generate_deck_bloc.dart` dan `generate_deck_repository_impl.dart`, termasuk lokal, online, lanjut draf, pemulihan dan simpan parsial. Deduplicasi berdasarkan deck dan revisi. Jangan menunggu render di transaksi `saveDeck`. Tampilkan progres dan pertanyaan hapus/simpan satu kali setelah seluruh klip berhasil, termasuk jika halaman sempat ditutup. Cek pekerjaan yang belum selesai bisa diakses dari Detail Deck.
- [ ] **8. Speaker Flashcard.** Ganti ikon pasif di `flashcard_card_view.dart` dengan tombol berlabel. Hubungkan `flashcard_page.dart` ke pemutar lokal dan fallback OS. Baca referensi audio berdasarkan ID deck/kartu saat diketuk agar klip baru langsung ditemukan. Hentikan pemutaran sebelumnya saat mengetuk ulang, mengganti kartu, meninggalkan sesi atau masuk latar belakang. Cek ketukan tidak membalik kartu, posisi kartu dan tombol bawah tetap terjaga.
- [ ] **9. Pengaturan dan pembersihan.** Tambahkan daftar cache di Settings dan hapus aman saat tidak digunakan. Integrasikan `deck_local_data_source.dart`, `data_storage_local_data_source.dart` dan alur reset/pemulihan profil. Batalkan pekerjaan terkait sebelum menghapus. Hapus deck membersihkan klip deck itu saja. Reset data membersihkan seluruh klip, cache, antrean dan file sementara. Cek penghapusan satu model tidak menghilangkan audio deck lain.

**Titik cek C** — Periksa alur speaker dari deck lama tanpa audio, deck baru saat render parsial, dan deck lengkap setelah model dihapus. Dukungan suara tetap independen dari pilihan AI pembuat deck.

#### D. Pertukaran .euy

- [ ] **10. Kontrak berkas.** Pertahankan JSON UTF-8 beserta field wajib lama. Usulan versi audio menambah `audioVersion: 1` di root dan properti opsional `listCards[].audio` dengan `mime` bernilai `audio/mp4`, `bytes`, `sha256`, `dataBase64` dan atribusi bila diperlukan. Tanpa audio gunakan bentuk lama. Batas total tetap 8 MiB termasuk Base64 dan metadata, usulan maksimum 256 KiB dan 30 detik per klip. Validasi sebelum alokasi, batasi akumulasi byte hasil dekode. Cek format lama, campuran dan nilai tepat di batas.
- [ ] **11. Ekspor per deck.** Tambahkan aksi di `deck_details_page.dart` dan penulis JSON bertahap ke file sementara. Gunakan daftar eksplisit field deck dan kartu. Sertakan semua klip valid yang tersedia secara default, tampilkan jumlah dan perkiraan ukuran, sertakan atribusi yang diperlukan. Jangan sertakan path, bobot, kunci, pengaturan, log atau data profil. Hitung ukuran UTF-8 akhir termasuk pembengkakan Base64. Jika terlalu besar, tawarkan ekspor teks saja dengan persetujuan. Bila teks saja melebihi batas, jelaskan alasannya. Jangan potong diam-diam. Cek hasil ekspor bisa dibuka kembali.
- [ ] **12. Impor aman.** Perluas `euy_file_data_source.dart`, model/entity kartu, `import_deck_repository_impl.dart` dan `save_deck.dart`. Pertahankan batas saat membaca stream. Verifikasi ID unik, versi, Base64, ukuran, hash dan isi audio AAC lokal yang dapat didekode dengan batas durasi, tanpa referensi eksternal. Tolak audio rusak sebelum menyimpan dan tawarkan impor teks saja secara eksplisit. Jangan menerima jalur atau URL berkas dari JSON. Cek impor tidak mengunduh model.
- [ ] **13. Konsistensi impor.** Gunakan staging privat dan nama baru, lalu simpan referensi relatif dalam transaksi metadata/kartu yang ada. Jika ID deck sudah ada, tawarkan salinan ber-ID baru agar data lama aman. Bersihkan staging saat gagal dan file tanpa referensi setelah pemulihan. Cek impor ulang, kegagalan commit dan audio berfungsi dalam mode pesawat. Skema transfer profil di `transfer_payload.dart` tetap terpisah.
- [ ] **14. Dokumentasi dan tinjauan akhir.** Perbarui README, peta penyimpanan, panduan katalog/lisensi dan keamanan impor. Periksa perubahan file, penggunaan memori per kartu dan konsistensi label ID/EN. Catat model yang benar-benar tersedia, hasil pemeriksaan dan hal yang belum diuji. Jangan menyatakan dukungan perangkat, ukuran APK atau kualitas suara terverifikasi tanpa pengukuran.

**Titik cek D** — Skenario penerimaan pemilik setelah integrasi native adalah buat deck → putar → hapus model → putar lagi secara offline → ekspor → impor di perangkat kedua tanpa model → putar. Bandingkan isi kartu dan klip, buka juga berkas lama, lalu coba versi rusak dan terlalu besar.

### Batas pelaksanaan

Setelah disetujui, cukup simpan perubahan sumber dan konfigurasi. Jangan menjalankan build atau menjalankan aplikasi. Daftar cek di atas memandu peninjauan dan uji perangkat oleh pemilik. Untuk perubahan Dart, gunakan hot reload/restart sesuai kebutuhan. Penambahan plugin dan kode native pertama kali memerlukan aplikasi dihentikan lalu dijalankan kembali dengan dependensi native baru sesuai [panduan Flutter](https://docs.flutter.dev/tools/hot-reload). Aktivasi pembaruan katalog jarak jauh membutuhkan sumber publik yang dikelola pemilik dan konfigurasi verifikasi yang cocok.

## Baseline — Micro-animation UI Basa (v4.1.0)

Bagian ini mencatat implementasi dasar yang sudah ada pada sumber v4.1.0. T0–T7 telah diimplementasikan; titik cek perangkat A–C masih terbuka. Rencana perluasan lintas halaman di bagian akhir dokumen menambahkan efek yang belum ada dan menjadi acuan baru setelah disetujui.

### Hasil dan pemeriksaan

- Efek berulang dan efek sekali jalan memakai `lib/core/widgets/motion_scope.dart`. Pengaturan minim gerak menampilkan hasil akhir langsung. Swipe horizontal hanya menggerakkan tumpukan kartu, sedangkan penilaian tetap lewat tombol. Aturan membuka Quiz dan bypass tetap mengikuti data deck.
- Label model mengikuti `onModelAttempt` dan hitungan mengikuti progres setelah penyimpanan. Konfirmasi akhir ada di listener bersama `lib/main.dart` agar hasil dari wizard dan proses latar belakang memakai jalur yang sama. Jumlah pada konfirmasi mengikuti kartu yang berhasil disimpan, termasuk hasil parsial.
- Pemeriksaan statis selesai dengan `dart analyze lib test`, format pada sumber Dart yang diedit, `git diff --check` dan pemeriksaan sintaks Swift. Seluruh 191 tes lulus dengan `flutter test --no-pub --concurrency=2`. Kompilasi aplikasi Android dan iOS serta uji perangkat belum dijalankan.
- Saat menguji audio lokal, hentikan sesi debug lalu jalankan lagi dari proyek agar perubahan Kotlin atau Swift ikut dikompilasi. Hot reload dan hot restart Dart saja tidak memperbarui channel native. Coba satu klip lokal dan satu kartu dengan suara perangkat, ketuk berulang, lalu ganti kartu sebelum suara selesai. Pastikan equalizer kembali ke ikon speaker.
- Untuk verifikasi visual, mulai dengan titik cek A, B dan C di bawah. Ulangi dengan opsi kurangi gerakan dan periksa ketika aplikasi kembali dari latar belakang.

### Batas desain dan perilaku bersama

- Gunakan animasi bawaan Flutter dan `HapticFeedback` dari `flutter/services.dart`. Gunakan kembali `SlideFadeSwitcher` dan warna tema yang sesuai. Ganti penggunaan `flip_card` di permukaan Flashcard dan efek `flutter_animate` yang bertumpuk di komponen sasaran dengan animasi bawaan. Jangan mencopot dependensi atau merombak layar lain.
- Gunakan `MediaQuery.disableAnimationsOf(context)` saat membangun widget dan saat preferensi berubah. Jika aktif, hentikan ticker, tampilkan sisi, angka, ikon dan status akhir langsung. Gunakan indikator diam beserta label untuk proses yang masih berjalan. Pertahankan pesan error, kontras, fokus, area sentuh dan akses pembaca layar. Lewati haptic tambahan pada mode ini.
- Satu controller per kelompok efek yang benar-benar sinkron. Untuk loop, syaratnya kondisi bisnis aktif, aplikasi `resumed`, rute terdepan, `TickerMode` aktif, komponen terlihat dan animasi diizinkan. Pantau perubahan lewat `didChangeDependencies`, `didUpdateWidget` dan `AppLifecycleListener`. Untuk konten yang dapat tergulir keluar, ukur visibilitas relatif ke viewport saat layout atau scroll berubah, maksimal sekali per frame. Jangan mengandalkan `TickerMode` saja.
- Mulai `repeat` hanya ketika kondisi berubah menjadi aktif. Saat tidak aktif, panggil `stop`, kembalikan nilai netral dan jangan memutar ulang efek satu kali yang terlewat. Saat dilepas, putus listener, batalkan langganan dan timer, lalu `dispose` controller sebelum `super.dispose()`. Abaikan callback lama berdasarkan ID sesi atau permintaan dan `mounted`. Hindari `Future.delayed` untuk menentukan keberhasilan.
- Gunakan `AnimatedBuilder` dengan anak statis, `Transform` dan `RepaintBoundary` lokal untuk efek berulang. Jangan memperbarui BLoC setiap frame. Elemen dekoratif memakai `IgnorePointer` dan `ExcludeSemantics`. Picu haptic sekali lewat perubahan status yang diterima, di luar `build`. Perangkat tanpa getaran tetap berfungsi.
- Semua jalur di tabel relatif terhadap `lib/` kecuali jalur native. **S** = `features/decks/study/presentation/`, **D** = `features/decks/deck_details/presentation/`, **G** = `features/decks/generate_deck/`, **L** = `features/decks/presentation/`, **V** = `features/voice/`, **A** = `features/settings/presentation/`, **H** = `features/home/`. File baru ditandai “baru”.

### 1. Loop saat kondisi aktif

| ID dan komponen | File yang direncanakan | Gerak, waktu dan kurva | Pemicu, penghentian dan kriteria penerimaan |
| --- | --- | --- | --- |
| L1 · Speaker Flashcard | V `speaker.dart`, `voice_catalog.dart` untuk channel, `playback_status.dart` (baru), dua file native di bawah | Tiga batang dalam kotak ikon yang ukurannya tetap. Satu controller 320 ms per siklus, `Curves.linear` dengan tinggi sinus beda fase 120°, rentang 25–95%. | Mulai saat audio benar-benar mulai diputar. Berhenti saat selesai, stop, error, interupsi, kartu berganti, keluar atau aplikasi tidak aktif. Ketuk ulang mengganti sesi. Tidak ada loop saat mencari klip, menyiapkan TTS, atau jika suara tidak tersedia. |
| L2 · Api Streak | H `data/datasources/home_local_data_source.dart`, `domain/entities/home_dashboard.dart`, `presentation/pages/home_page.dart`, `presentation/widgets/streak_section.dart`. S `pages/flashcard_page.dart`, D `widgets/progress_hero_header.dart`. Bersama di `core/widgets/streak_glow.dart` (baru) | Halo warna api beropasitas 0,08–0,22, radius tetap, 2.400 ms per arah, `repeat(reverse: true)`, `easeInOutSine`. Ikon dan angka tidak bergerak. | Streak harus positif dan ada aktivitas hari ini. Beranda dapat menghitung streak sampai kemarin, jadi turunkan flag hari ini dari baris aktivitas yang sudah dimuat. Untuk deck gunakan `dayStat(referenceDate).hasActivity`. Perbarui saat kembali aktif atau berganti tanggal lokal. Stop saat tidak memenuhi syarat. Ikon kalender kecil dan ilustrasi hasil tetap statis. |
| L3 · Chunk Generate Deck | G `presentation/widgets/deck_generation_progress_view.dart`, `presentation/widgets/chunk_progress_card.dart` (baru), L `widgets/generating_deck_placeholder_card.dart` | Satu kilau diagonal tipis di dalam batas kartu dengan `ClipRRect` dan gradien transparan, sorotan maksimal 12%. Sapu 350 ms `easeInOutCubic`, tahan diam 300 ms lewat urutan tween. Satu sapuan 300 ms setelah commit. | Tambahkan kartu ringkas untuk bagian yang sedang dibuat. Hanya bagian aktif berulang. Konfirmasi simpan sekali per commit sukses, termasuk bila bagian berikut segera mulai. Ganti loop placeholder lama, hindari dua loop serentak. Stop saat jeda, error, selesai atau keluar dari tampilan. Draf yang baru dipulihkan tidak berkedip. |
| L4 · Hubungkan / Cek API Key | A `pages/online_ai_page.dart`, `bloc/online_ai_cubit.dart` | Ring tipis di slot ikon tombol. Opasitas 0,45–1 dan skala 0,94–1, 320 ms per arah, `easeInOutSine`, reverse. | Bedakan operasi pemeriksaan kunci dari `busy` umum dengan jenis aksi dan revisi permintaan. Nonaktifkan pengiriman ganda. Stop setelah hasil yang cocok, batal, ganti penyedia atau keluar. Inisialisasi, simpan, reorder dan refresh katalog tidak memicu pulse. Hindari dua indikator untuk operasi sama. |

**Kontrak pemutaran L1.** Berkas native yang terlibat adalah `android/app/src/main/kotlin/com/example/bahasa/MainActivity.kt` dan `ios/Runner/AppDelegate.swift`. Saat ini `play` selesai saat pemutaran dimulai. Tambahkan notifikasi ber-ID pada channel `basa/voice` untuk mulai, selesai, berhenti dan gagal. Gunakan listener MediaPlayer serta delegate AVAudioPlayer. Untuk suara perangkat, pakai callback start, completion, cancel dan error dari `flutter_tts`. Satu pemilik callback aktif, serialkan stop sebelum play dan abaikan hasil sesi lama. Jangan menebak durasi dari panjang teks. Jika klip gagal lalu OS mengambil alih, tunggu sinyal mulai OS. Tidak mengubah encoder, arsip atau urutan fallback. Perubahan native perlu penghentian dan peluncuran ulang aplikasi oleh pemilik.

### 2. Fade dan cross-fade

| ID dan komponen | File yang direncanakan | Gerak, waktu dan kurva | Pemicu, penghentian dan kriteria penerimaan |
| --- | --- | --- | --- |
| F1 · Model Auto-Fallback | G `presentation/widgets/chunk_progress_card.dart`, `presentation/pages/generate_deck_page.dart`, L `widgets/generating_deck_placeholder_card.dart` dan jalur data di bawah | `AnimatedSwitcher` vertikal 220 ms. Nama lama naik 6 px dan memudar dengan `easeInCubic`. Nama baru dari 6 px di bawah naik ke posisi asal dengan `easeOutCubic`. | Kunci berdasarkan ID model aktual dalam satu pekerjaan. Kemunculan pertama dan retry model sama tetap diam. Batasi nama panjang dengan elipsis dan pertahankan tinggi label. Saat ada beberapa fallback cepat, hanya label terbaru yang dapat dibaca pembaca layar. |
| F2 · Status audio dan speaker | V `voice_ui.dart`, `speaker.dart`, `playback_status.dart` | Status audio memakai `AnimatedSwitcher` + `FadeTransition` 200 ms `easeInOut`. Ikon speaker ↔ equalizer 160 ms `easeOut` pada satu `IconButton`. | Gunakan kunci fase semantik persiapan, unduh, render, jeda, gagal, selesai atau perangkat. Angka progres tetap terpisah. Tampilkan selesai setelah klip siap. Perubahan persen tidak memicu ulang fade. Matikan loop L1 segera saat keluar meskipun ikon lama masih memudar. |
| F3 · Detail tanggal Accuracy | D `pages/deck_progress_page.dart`, `widgets/period_detail_bottom_sheet.dart` | Pertahankan bottom sheet kalender. Konten masuk 200 ms `easeOutCubic`, keluar 160 ms `easeInCubic` memakai `FadeTransition` berdasarkan animasi rute. `AnimatedSize` 220 ms `easeInOutCubic` saat ukuran data berubah. | Terapkan untuk detail harian Accuracy. Kaitkan ke animasi modal yang sama agar gestur tutup mengikuti jari. Pertahankan SafeArea, scroll, tanggal kosong dan muat kartu lemah sekali per tanggal. Abaikan data yang datang setelah panel ditutup. |
| F4 · Pergantian soal Quiz | S `pages/quiz_page.dart`, `core/widgets/slide_fade_switcher.dart` | Gunakan `SlideFadeSwitcher` yang ada, 230 ms `easeInOut`, jarak 8% lebar. Soal lama keluar ke kiri sambil memudar, soal baru masuk dari kanan. | Kunci `(sessionId, currentIndex)`. Hanya badan soal yang berganti setelah Lanjut. Header, tombol dan lembar hasil tetap stabil. Pemilihan opsi atau susun ulang kata tidak memulai transisi. Nonaktifkan interaksi dan semantik soal lama hingga dilepas. |

**Jalur data untuk L3, F1 dan D3.** Progres saat ini hanya membawa jumlah kartu. Gunakan `onAttempt(modelId)` dan `onChunkCommitted` yang sudah tersedia di G `data/datasources/generate_deck_chunks.dart` sebagai acuan. Di G `data/repositories/generate_deck_repository_impl.dart`, teruskan sinyal presentasi setelah penulisan draf sukses melalui `domain/repositories/generate_deck_repository.dart`, `domain/usecases/generate_deck_usecase.dart`, `presentation/bloc/generate_deck_bloc.dart` dan `presentation/bloc/generate_deck_state.dart`. Sertakan identitas pekerjaan, model yang sedang dicoba, fase dan urutan commit. Pertahankan callback jumlah kartu untuk jalur lokal dan lanjut draf. Lindungi dari hasil lama, `emit.isDone` dan job berbeda. Jangan mengirim kunci, prompt atau isi kartu ke metadata animasi. Tidak ada request, retry, penulisan draf atau pergantian Primary tambahan.

### 3. Scale, bounce, shake dan haptic

| ID dan komponen | File yang direncanakan | Gerak, waktu dan kurva | Pemicu, penghentian dan kriteria penerimaan |
| --- | --- | --- | --- |
| B1 · Tekan dan sukses API | A `pages/online_ai_page.dart`, `bloc/online_ai_cubit.dart`, `widgets/connection_feedback.dart` (baru) | `AnimatedScale` 1 → 0,96 saat ditekan dan kembali ke 1 saat lepas atau batal, 150 ms `easeOutCubic`. Border hijau sekali 280 ms `easeInOut`, centang masuk 180 ms `easeOutBack`. | Gunakan status pressed tombol Material, termasuk aktivasi keyboard. Pertahankan area sentuh dan tinggi. Form diganti katalog setelah sukses, jadi letakkan konfirmasi di wadah stabil di luar subtree berkunci katalog. Efek hanya untuk hasil verifikasi terbaru dan tidak menunda akses katalog. |
| B2 · Kunci ditolak atau Quiz salah | A `pages/online_ai_page.dart`, `widgets/connection_feedback.dart`, S `pages/quiz_page.dart`, `widgets/quiz_feedback_sheet.dart`, `core/widgets/answer_feedback.dart` (baru) | `TweenSequence<double>` + `Transform.translate` horizontal 300 ms, 0 → −6 → 5 → −3 → 2 → 0 px, `easeInOut` tiap segmen. Border merah 250 ms dan satu `HapticFeedback.mediumImpact()`. | Untuk API gunakan `AiFailure.invalidKey` pada pemeriksaan yang sesuai, termasuk 401. Kesalahan jaringan, kuota dan waktu tunggu hanya menampilkan pesan. Untuk Quiz gunakan transisi `none → wrong`. Goyangkan area jawaban yang terlihat, hindari gerakan seluruh layar. Reset offset ketika soal berganti. |
| B3 · Quiz benar dan badge Primary | S `pages/quiz_page.dart`, `widgets/quiz_feedback_sheet.dart`, A `pages/online_ai_page.dart`, `bloc/online_ai_cubit.dart`, `core/widgets/answer_feedback.dart` | Pop 1 → 1,06 → 1 selama 260 ms, 40% `easeOutCubic` lalu 60% `easeInOut`. Ripple hijau lokal membesar dan memudar dalam 320 ms `easeOut`, dipotong pada batas komponen. | Quiz hanya saat `none → correct`. Untuk Multi-Key pisahkan Primary dari teks subtitle menjadi badge. Bandingkan ID Primary lama dan baru setelah penyimpanan berhasil. Hanya badge tujuan yang bergerak. Muat awal, reorder tanpa pergantian, refresh dan gagal simpan tidak memicu efek. |
| B4 · Gembok Quiz | D `pages/deck_details_page.dart`, `widgets/deck_game_buttons_row.dart` | Tampilkan ikon gembok saat terkunci. Saat terbuka, ikon menyusut 1 → 0,65 dan memudar 200 ms `easeInCubic`, ikon main masuk 180 ms `easeOutCubic`. | Simpan status terkunci terakhir per deck di atas cabang Loading. Deteksi terkunci → tersedia sesudah data batch dimuat ulang. Saat ini layout berubah dari Column ke Row dan ikon awal masih play. Jalankan efek di slot ikon tombol tujuan, tanpa menduplikasi tombol aktif. Jangan memutar saat pertama membuka deck yang sudah tersedia, pada deck kosong atau setelah refresh berulang. |

**Aturan hasil.** Gunakan event bisnis yang sudah ada, termasuk `QuizFeedbackStatus`, tombol Lanjut dan `AnswerFlashcardEvent`. Untuk tiga jenis Quiz, gunakan wadah feedback bersama yang tetap terlihat ketika sheet terbuka. Hilangkan efek masuk lama yang bertumpuk pada target tersebut. Jangan mengubah skor, waktu pencatatan, log, akses bypass atau aturan unlock. Detail Deck saat ini mengunci ketika `learnedCount == 0 && cards.isNotEmpty`. Periksa secara khusus sesi satu batch, batch singkat dan bypass. Jika ada jalur lain yang membuka Quiz, tampilkan status sebenarnya tanpa mengklaim satu batch selesai.

### 4. Sweep, count-up dan kedalaman 3D

| ID dan komponen | File yang direncanakan | Gerak, waktu dan kurva | Pemicu, penghentian dan kriteria penerimaan |
| --- | --- | --- | --- |
| D1 · Flip Flashcard | S `widgets/flashcard_card_view.dart`, `pages/flashcard_page.dart` | Ganti flip paket pada kartu dengan satu `AnimationController`, `AnimatedBuilder` dan `Matrix4` berperspektif 0,001. Rotasi Y 0 → π, 320 ms `easeInOutCubic`. Ganti sisi di π/2 dan koreksi sisi belakang agar teks tegak. | `isFlipped` menjadi sumber kebenaran untuk ketukan kartu maupun tombol Balik. Satu `HapticFeedback.selectionClick()` saat flip diterima. Kartu baru diinisialisasi langsung ke sisi benar. Tangani ketuk cepat dari sudut saat ini. Sisi tersembunyi tidak menerima sentuhan, fokus atau semantik. Speaker tidak memicu flip. |
| D2 · Parallax tumpukan | S `pages/flashcard_page.dart` pada `_CardStack`, `widgets/flashcard_card_view.dart`, `widgets/flashcard_assessment_row.dart` bila perlu | Geser depan mengikuti drag horizontal secara linear dengan batas 12% lebar. Dua lapis belakang bergerak menuju posisi depan hingga 9 dan 5 px, skala relatif 1 → 1,035 dan 1 → 1,018. Kembali netral 180 ms `easeOutCubic`. Untuk perpindahan lewat tombol, gunakan transisi masuk 220 ms `easeOutCubic`. | Saat ini kartu berganti lewat penilaian. Swipe hanya memberi respons kedalaman lalu kembali, tanpa memberi nilai otomatis. Pertahankan scroll vertikal, tap, tombol dan cancel. Jangan memulai drag dari speaker atau saat flip berlangsung. Reset saat ID berubah. Mode minim gerak mempertahankan tumpukan diam. |
| D3 · Angka chunk dan hasil Generate Deck | G `presentation/widgets/chunk_progress_card.dart`, `presentation/widgets/deck_generation_progress_view.dart`, `presentation/pages/generate_deck_page.dart`, L `pages/deck_page.dart`, `widgets/generating_deck_placeholder_card.dart` | `TweenAnimationBuilder<double>` 260 ms `easeOutCubic`. Angka bergerak dari nilai terakhir yang terlihat ke jumlah kartu tersimpan. Indikator dan angka menggunakan progres yang sama. Hasil akhir 300 ms. | Animasi hanya setelah commit nyata. Draf dipulihkan langsung pada jumlah tersimpan. Saat sukses wizard segera menuju daftar deck, tampilkan hitungan akhir sekali dalam konfirmasi ringan di halaman tujuan dengan ID deck dan jumlah aktual. Teruskan data presentasi melalui navigasi atau listener daftar untuk proses latar belakang, deduplikasi per hasil. Jangan menahan navigasi, memulai ulang TTS atau menghitung sukses parsial sebagai 100%. |
| D4 · Angka Accuracy | D `widgets/progress_hero_header.dart`, `pages/deck_progress_page.dart` | Satukan ring yang saat ini berdurasi 650 ms dan label persentase dalam satu tween 0 → akurasi aktual, 350 ms `easeOutCubic`. Gunakan pembulatan yang sama dengan `accuracyPercent`. | Sekali saat data pertama siap per halaman dan deck. Jika nilai berubah, mulai dari posisi sekarang. Pergantian tema atau buka-tutup panel tidak mengulang. Tanpa data tetap “—”. Pembaca layar mendapat nilai akhir sekali. |
| D5 · Bar batch Flashcard dan Quiz | S `pages/flashcard_page.dart`, `pages/quiz_page.dart`, `core/widgets/step_progress_header.dart` | Pertahankan segmen dan celah. Tambahkan isian `AnimatedFractionallySizedBox` dari sisi awal dalam `ClipRRect`, 220 ms `easeOutCubic`. Jadikan sweep opsi pada `StepProgressBar` agar wizard lain tetap sama. | Gunakan panjang batch aktual, biasanya 10. Normalisasi indeks Flashcard yang sudah ditambah satu dan Quiz berbasis nol. Animasikan hanya segmen baru. `SingleChildScrollView` Flashcard dikunci per indeks, jadi simpan progres sebelumnya di luar subtree itu. Tidak mengulang dari nol saat membalik kartu. Tangani total nol, batch pendek dan sesi berikutnya. |
| D6 · Bar New / Learning / Mastered | D `widgets/deck_learning_status_card.dart`, `pages/deck_details_page.dart` | Satu tween 320 ms `easeOutCubic` untuk pengungkapan awal dan interpolasi batas kumulatif antarstatus. Gunakan `LayoutBuilder` dan satu bidang terpotong. | Hitung fraksi dari jumlah sebenarnya, jaga urutan dan lebar total. Saat data berubah mulai dari posisi sebelumnya. Jangan menjalankan tiga animasi lebar independen. Segmen nol tidak mengambil ruang. Deck kosong memakai track netral. Label, warna dan hitungan final tetap sinkron. |

**Batas layout Flashcard.** Pertahankan `SafeArea`, `LayoutBuilder`, area scroll pada layar pendek, batas tinggi minimum, distribusi `spaceBetween`, padding tumpukan dan ruang kontrol bawah. Titik tengah kartu serta posisi tombol harus sama sebelum dan sesudah setiap animasi. Gerakkan lapisan cat, bukan tinggi atau margin induk. Jangan membuat kartu kedua dengan speaker dan listener tersendiri untuk efek tumpukan.

### Implementasi dan cek perangkat

Tanda centang T0–T7 mencatat perubahan kode yang sudah disimpan. Skenario pemeriksaan di tiap langkah dan titik cek A–C masih menunggu verifikasi perangkat.

- [x] **T0 · Dasar gerak.** Tambah `lib/core/widgets/motion_scope.dart` hanya untuk kebijakan loop bersama dan visibilitas. Gunakan tema serta label yang ada. Perbarui `lib/l10n/app_id.arb` dan `app_en.arb` bila perlu label baru. Cek perubahan preferensi gerak ketika loop sedang aktif.
- [x] **T1 · Pemutaran.** Setelah T0, tambahkan sinyal native dan OS L1, lalu L1 dan F2. Cek klip lokal, fallback OS, gagal total, tekan ulang cepat, ganti kartu dan keluar. Equalizer harus kembali menjadi speaker tanpa ticker tersisa.
- [x] **T2 · Flashcard.** Setelah T1, kerjakan D1, D2 dan D5 bertahap. Cek ketuk speaker, tap kartu, tombol Balik, drag batal, scroll dan kedua tombol penilaian. Satu tindakan menghasilkan paling banyak satu perubahan kartu.
- [ ] **Titik cek A.** Bandingkan posisi kartu dan kontrol pada lebar 320 px, ponsel tinggi, lanskap, skala teks besar dan tema gelap. Ulangi dengan animasi dimatikan di tengah flip.
- [x] **T3 · Streak.** Setelah T0, siapkan flag harian Beranda lalu terapkan L2 pada tiga lokasi. Cek aktivitas hari ini, kemarin saja, pergantian hari, tab tersembunyi dan aplikasi kembali aktif.
- [x] **T4 · Koneksi.** Setelah T0, tambahkan identitas operasi L4, B1, B2 untuk autentikasi dan B3 untuk Primary. Cek sukses, 401, 429, timeout, pembatalan, ganti penyedia dan reorder. Tidak ada kunci di widget key, log atau teks animasi.
- [x] **T5 · Generate Deck.** Setelah T0, teruskan data F1 untuk generate dan resume, lalu pasang L3, F1 serta D3. Periksa fallback A → B, retry B → B, chunk baru, draf tersimpan, simpan parsial, gagal simpan, hasil lokal dan hasil saat berada di daftar deck.
- [ ] **Titik cek B.** Bandingkan jumlah panggilan AI, urutan penyimpanan, notifikasi sukses dan jumlah pekerjaan audio dengan alur lama. Pastikan tidak ada efek sukses palsu atau animasi berulang saat layar tidak terlihat.
- [x] **T6 · Quiz.** Setelah T2 dan T4, terapkan F4, B2 dan B3 pada tiga jenis soal. Cek salah, benar, Lanjut cepat dan akhir sesi. Satu jawaban hanya menghasilkan satu feedback dan satu pencatatan.
- [x] **T7 · Detail dan Accuracy.** Setelah T2 dan T3, kerjakan B4 dan D6, kemudian F3 dan D4. Cek kunci sebelum dan sesudah sesi, kembali dari Quiz, progres kosong, sebagian dan penuh, serta tutup panel saat data masih dimuat.
- [ ] **Titik cek C.** Tinjau perubahan sumber lokal, format dan analisis statis tanpa build APK. Siapkan pemeriksaan widget dengan waktu terukur, hindari `pumpAndSettle` saat loop sengaja aktif. Periksa navigasi berulang, penghentian ticker, callback setelah dispose, haptic ganda, fokus, tema dan teks panjang. Pemilik memeriksa perangkat setelah perubahan disimpan.

**Berkas uji sasaran** di `test/features/` meliputi `voice/playback_motion_test.dart` dan `decks/study/study_motion_test.dart` (baru), `home/data/home_local_data_source_test.dart`, `home/presentation/home_page_test.dart`, `settings/online_ai_page_test.dart`, `decks/generate_deck/generate_deck_bloc_test.dart`, `decks/generate_deck/generate_deck_page_test.dart`, `decks/generate_deck/online_generation_test.dart`, `decks/presentation/deck_page_test.dart`, `decks/study/flashcard_and_quiz_bloc_test.dart`, `decks/deck_details/deck_learning_flow_widgets_test.dart` dan `decks/deck_details/deck_progress_page_test.dart`. Gunakan fake untuk suara, haptic dan koneksi. Jangan mengirim request autentikasi sungguhan.


## Rencana perluasan v2 — Micro-animation di seluruh Basa

**Status: draft, menunggu persetujuan pemilik.** Bagian ini memperluas baseline v4.1.0. Belum ada perubahan kode. Setelah disetujui, implementasi cukup disimpan untuk hot reload/restart; jangan build APK.

### Tujuan dan prinsip

Beri animasi hanya saat ada perubahan yang pantas dirasakan: pencapaian, umpan balik atas tindakan, atau progres yang membantu pengguna memahami proses. Durasi pendek, gerak terlokalisasi, bahasa visual mengikuti tema Basa. Tidak memakai maskot, Lottie/Rive, atau paket animasi eksternal; gunakan CustomPainter, API animasi bawaan Flutter, dan HapticFeedback.

Intensitas:
- **Tinggi:** satu kali pada pencapaian besar; ada fokus visual yang jelas, tetapi tidak menahan alur.
- **Sedang:** respons singkat untuk tindakan langsung seperti flip, cek koneksi, atau membuka kunci.
- **Tenang:** gerak lambat dan terbatas untuk progres/data; tidak menarik perhatian dari konten.

### Peta seluruh rute dan momen animasi

| Halaman/area | Elemen | Momen pemicu | Gerak yang direncanakan | Intensitas | Alasan UX |
| --- | --- | --- | --- | --- | --- |
| Home — Beranda | Api streak aktif dan bara | Aktivitas belajar hari ini sudah tercatat dan streak > 0 | Api berlapis bernafas sangat halus; 4–6 bara naik sebentar. Tanpa gerak saat tanggal ini belum belajar. | Tenang | Menandai status harian tanpa mengganggu rekomendasi dan aktivitas. |
| Home — Beranda | Ignition overlay dan angka streak | Transisi nyata hari ini dari belum belajar menjadi belajar; maksimal sekali per profil per tanggal lokal | Layar diredupkan, api diperbesar, shockwave, angka lama berganti angka baru dengan squash/bounce, lalu overlay menghilang. Heavy impact tepat di puncak shockwave. | Tinggi | Membuat kenaikan streak terasa sebagai pencapaian, bukan animasi yang berulang setiap membuka Home. |
| Home — Beranda | Kartu rekomendasi dan aktivitas terakhir | Data baru tersimpan atau daftar berubah | Cross-fade pendek pada isi yang berubah; tap kartu memakai pressed scale kecil. | Tenang | Menjelaskan perubahan data tanpa menggeser layout beranda. |
| Daftar Deck | Kartu deck dan badge progres | Deck dibuka, dibuat, atau progres kembali diperbarui | Press scale 0,98; angka progres tween dari nilai sebelumnya. Tidak ada loop pada kartu diam. | Tenang | Memberi respons tap dan perubahan progres dengan gerak minimal. |
| Detail Deck | Bar New/Learning/Mastered dan statistik | Data deck selesai dimuat atau berubah setelah belajar | Isi segmen dan count-up dari nilai lama; semua nilai berbagi satu sumber tween. | Tenang | Memperjelas dampak satu batch dan menjaga angka tetap sinkron. |
| Detail Deck | Gembok Quiz → tombol Quiz | Deck benar-benar berpindah dari terkunci ke terbuka setelah batch belajar tersimpan | Ikon gembok menyusut/memudar, ikon main muncul; satu haptic selection. Hanya saat transisi terkunci → terbuka. | Tinggi | Menunjukkan prasyarat belajar terpenuhi tanpa membuka Quiz secara palsu atau berulang saat refresh. |
| Flashcard | Kartu utama dan tumpukan | Pengguna membalik, berpindah kartu, atau menggeser | Flip 3D Y 320 ms; tumpukan bergerak tipis mengikuti drag; satu selection haptic untuk flip yang diterima. | Sedang | Menguatkan hubungan antara gestur dan sisi kartu tanpa mengubah posisi tombol/layout. |
| Flashcard | Ikon speaker/equalizer | Audio kartu benar-benar mulai diputar | Ikon speaker beralih ke tiga bar equalizer; loop hanya selama playback dan berhenti pada selesai, gagal, jeda, interupsi, atau kartu berganti. | Tenang | Memberi status audio yang nyata, bukan animasi palsu saat TTS masih menyiapkan file. |
| Flashcard | Selesai 1 batch | Semua kartu batch sudah dinilai dan tersimpan sebagai learning | Kilau/burst kecil pada badge batch, label jumlah selesai masuk singkat, satu medium impact. Tidak menutup kartu atau menahan tombol Lanjut Quiz / batch berikutnya. | Tinggi | Mengakui satu batch tuntas sambil mempertahankan alur pilihan berikutnya. |
| Quiz | Jawaban benar | Status berubah menjadi correct setelah pengguna menekan cek jawaban | Semburan 4–6 bintang mini dari area ikon jawaban; satu selection haptic. Burst satu kali dan tidak menutupi jawaban/konteks. | Tinggi | Memberi konfirmasi yang jelas ketika jawaban benar. |
| Quiz | Jawaban salah dan pindah soal | Status berubah menjadi wrong atau pengguna menekan Lanjut | Goyang ringan hanya pada area jawaban salah; soal baru slide/fade. Tidak menggoyang seluruh halaman. | Sedang | Menunjukkan koreksi dan perubahan soal tanpa mengganggu orientasi. |
| Quiz — Hasil | Ringkasan bintang | Hasil Quiz pertama kali terbuka | Tampilkan 1–3 bintang ringkasan satu per satu, jeda sekitar 220 ms, overshoot, shimmer singkat, maksimum tiga selection haptic. Grid benar/salah per soal yang sudah ada tetap terpisah. | Tinggi | Mengubah akurasi menjadi rangkuman yang cepat dipahami dan layak dirayakan. |
| Generate Deck | Chunk aktif dan hitungan kartu | Chunk mulai, model fallback berubah, atau chunk berhasil commit ke draft | Shimmer tipis hanya pada chunk aktif; count-up dari jumlah yang sudah tersimpan. Model baru cross-fade; chunk tersimpan tidak berkedip ulang. | Tenang | Memisahkan “sedang dibuat” dari “sudah aman tersimpan” dan memberi kepastian saat menunggu. |
| Generate Deck | Hasil akhir/parsial | Deck berhasil disimpan atau kartu parsial disimpan atas pilihan pengguna | Konfirmasi jumlah aktual dengan check/pop pendek; tidak menyebut selesai 100% bila hanya parsial. | Sedang | Menjelaskan hasil transaksi nyata tanpa mengulang request atau memberi sukses palsu. |
| TTS/Suara AI | Progres unduh, render, jeda, gagal, siap dan ikon speaker | Fase pekerjaan berubah atau playback mulai/berakhir | Progress fill/count-up; cross-fade ikon/status; equalizer hanya ketika playback aktif. Tidak shimmer saat pause/offline. | Tenang | Status pekerjaan mudah dibaca dan tidak menyamakan unduh, render, dan pemutaran. |
| Accuracy/Streak Deck | Ring akurasi dan angka | Statistik pertama kali siap atau berubah setelah sesi | Ring menyapu ke nilai aktual dan angka count-up dengan durasi/kurva yang sama. | Tenang | Menghubungkan angka dengan visual, tanpa mengulang saat tema atau panel berubah. |
| Accuracy/Streak Deck | Sel kalender dan detail tanggal | Pengguna memilih tanggal atau berpindah bulan/tahun | Sel terpilih scale kecil; detail tanggal fade/slide sesuai gestur modal; angka detail berubah lembut. Haptic selection satu kali pada tanggal baru. | Tenang | Memperjelas tanggal aktif dan menjaga interaksi kalender terasa langsung. |
| Settings/BYOK | Tombol cek API key | Pemeriksaan dimulai, key ditolak, atau koneksi sukses | Indikator tenang saat checking; shake + border merah untuk invalid key; check/border hijau untuk sukses. Offline, 429 dan timeout hanya pesan/status, tidak memakai shake invalid key. | Sedang | Mengaitkan feedback dengan sebab yang benar tanpa menakuti pengguna saat jaringan bermasalah. |
| Settings/BYOK | Badge Primary dan label model fallback | Primary berubah setelah penyimpanan sukses atau model fallback aktif untuk chunk baru | Badge tujuan bounce sekali; label model cross-fade. Tidak bergerak saat reorder yang tidak mengubah Primary atau saat gagal simpan. | Sedang | Membuat koneksi aktif mudah dikenali dan perubahan model dapat dilacak. |
| Onboarding/Login | Welcome, profil, pilihan AI, unduh model, transfer | Berpindah langkah, unduhan berjalan, atau transfer selesai/gagal | Transisi halaman singkat; progress/status tenang; centang sukses lokal. Tidak ada selebrasi sebelum profil/transfer benar-benar tersimpan. | Tenang | Membantu pemula memahami tahapan tanpa memperpanjang onboarding. |
| Impor Deck/.euy | Validasi, impor, audio dan hasil | File dibaca, progres impor berubah, impor sukses/gagal | Progress determinate bila total diketahui; status fade; check kecil setelah transaksi selesai. Error tidak memakai haptic sukses. | Tenang | Membedakan pembacaan file, validasi dan penyimpanan. |
| Riwayat Deck | Filter, periode, dan daftar sesi | Filter/tanggal berubah atau data baru siap | Cross-fade/AnimatedSize pada isi daftar; posisi scroll dipertahankan bila filter sepadan. | Tenang | Membantu pengguna memahami data yang berubah tanpa efek gamifikasi tambahan. |
| Multiplayer — lobby, room, pilih deck, game | Pemilihan, koneksi pemain, pergantian giliran | Pemain bergabung/siap atau giliran berubah | Selection pulse kecil dan status pemain cross-fade; jangan menjalankan loop dekoratif pada koneksi diam. | Sedang | Menegaskan status pertandingan tanpa mengalihkan perhatian dari pertanyaan atau jaringan. |
| Multiplayer — hasil/riwayat | Pemenang dan hasil pertandingan | Hasil akhir tersimpan | Satu badge/check pop; tanpa konfeti penuh layar. Hasil seri memakai status netral. | Sedang | Mengakui akhir pertandingan dengan adil dan tetap menjaga keterbacaan statistik. |
| Settings lain dan navigasi utama | Tema, bahasa, akun, penyimpanan, tab aktif | Pilihan tersimpan atau tab berubah | AnimatedSwitcher/pressed scale singkat pada indikator yang berubah; dialog konfirmasi tetap stabil. Tidak memberi haptic pada aksi destruktif. | Tenang | Menjaga konsistensi feedback tanpa animasi pada setiap baris pengaturan. |
| Splash dan loading bersama | Splash, skeleton, waiting dots dan loading shape | Startup atau request menunggu | Gunakan animasi Flutter bawaan; loop hanya saat terlihat dan sedang menunggu. Hormati durasi singkat dan lewati bila minim gerak aktif. | Tenang | Memberi status tunggu tanpa menambah dependency atau membuat layar terasa ramai. |

### Spesifikasi efek wajib

#### Api streak hidup — CustomPainter

- Buat satu painter api yang menggambar tiga lapisan siluet (amber, oranye, emas) dalam koordinat ternormalisasi. Bentuk tiap lapisan bergeser dengan fungsi sinus pada frekuensi dan fase berbeda agar lidah api tampak hidup, tetapi kontur tetap lembut dan stabil.
- Gambar 4–6 bara dari posisi awal deterministik. Bara naik, mengecil dan memudar dalam siklus pendek; hindari random baru pada setiap frame.
- Api berwarna hanya saat ada aktivitas belajar hari ini dan streak positif. Jika belum belajar hari ini, gambar api abu-abu diam tanpa percikan. Jika animasi dimatikan tetapi api aktif, tampilkan bentuk berwarna pada pose statis.
- Letakkan seluruh painter dalam RepaintBoundary lokal. shouldRepaint hanya benar saat fase atau state visual berubah. Painter tidak mengubah ukuran widget dan tidak memiliki controller sendiri.

#### Ignition Celebration — Home

- Trigger hanya dari event transisi aktivitas hari ini: nilai lama belum aktif → aktivitas tersimpan → nilai baru aktif. Jangan trigger dari hydration awal, membuka Home ulang, refresh data, atau membaca histori.
- Kunci deduplikasi memakai ID profil dan tanggal lokal. Tandai event sebelum menjalankan overlay supaya resume/rebuild tidak mengulang selebrasi. Reset hanya saat tanggal lokal berubah.
- Urutan satu kali: redupkan konten Home dan fokuskan api; perbesar api; gambar shockwave radial; panggil HapticFeedback.heavyImpact tepat di puncak; ganti angka streak lama ke angka baru dengan AnimatedSwitcher plus squash/bounce; pulihkan Home.
- Total target 900–1.200 ms. Tap/back boleh melewati sisa overlay. Jangan menahan navigasi lebih dari durasi pendek dan jangan mengubah perhitungan streak/aktivitas.
- Dengan disableAnimations aktif: langsung tampilkan angka akhir dan api berwarna statis, tanpa overlay, shockwave, controller, atau haptic.

#### Selebrasi bintang — Quiz

- Saat satu jawaban menjadi benar, CustomPainter menggambar 4–6 bintang mini dari pusat feedback ke radius pendek, opacity turun sampai selesai dalam 350–450 ms. Painter dibatasi pada area feedback. Tidak ada burst pada opsi yang baru dipilih atau saat feedback lama dibangun ulang.
- Di layar hasil, hitung bintang ringkasan dari akurasi sesi; usulan ambang awal: 3 bintang untuk ≥90%, 2 untuk ≥70%, 1 untuk >0%, dan 0 untuk 0%/tanpa soal. Pertahankan grid per soal benar/salah saat ini. Ambang ini bagian dari rencana dan menunggu persetujuan.
- Bintang masuk bergiliran dengan stagger sekitar 220 ms. Gunakan scale overshoot bawaan Flutter, shimmer gradien singkat pada tiap bintang, lalu diam. Haptic satu kali per bintang yang muncul, maksimal tiga; matikan haptic/gerak tambahan ketika minim gerak aktif.
- Hasil dihitung dari StudySessionResult yang sudah ada. Tidak mengubah skor, penyimpanan jawaban, durasi atau aturan reward.

### Arsitektur dan batas teknis

- Semua micro-animation baru memakai CustomPainter, AnimationController/AnimatedBuilder, TweenAnimationBuilder, AnimatedSwitcher, AnimatedScale/Size, CurvedAnimation dan HapticFeedback. Jangan menambah paket.
- Migrasikan penggunaan flutter_animate yang berada pada efek/loading dalam cakupan ini: QuizCompleteView, FlashcardCompleteView, MultiplayerCompletePage, ShapeLoading dan WaitingDots. Setelah tidak ada import aktif, hapus dependency flutter_animate dari pubspec.yaml dan lockfile. Pertahankan perilaku dan aksesibilitas setiap loading/result.
- Gunakan MediaQuery.disableAnimationsOf(context) untuk tiap efek; cek juga saat preferensi berubah. Loop hanya bila kondisi bisnis aktif, route terdepan, lifecycle resumed, TickerMode aktif dan komponen terlihat. Saat kondisi mati, stop dan reset controller. Lepas listener/timer dan dispose pada dispose.
- Gunakan RepaintBoundary hanya pada painter/area animasi. Jangan setState seluruh halaman setiap frame, jangan kirim event BLoC per frame, dan jangan memulai loop dari build.
- Haptic dipicu sekali dari perubahan status bisnis yang diterima, bukan dari build atau callback animasi berulang. Deduplikasi berdasarkan ID sesi/event aman; tidak menyertakan teks, key API, prompt atau data rahasia.
- Flashcard harus mempertahankan center, ukuran kartu, tinggi minimum, ruang kontrol, scroll vertikal, fokus dan area sentuh. Animasi memakai Transform di lapisan cat, bukan perubahan margin/tinggi induk.
- Jika disableAnimations aktif, tampilkan status final yang jelas. Hentikan controller aktif ketika user mengaktifkan minim gerak, keluar halaman, menggulir elemen dari viewport, aplikasi ke background, atau sesi selesai.

### Tahap implementasi setelah disetujui

1. **Audit event dan kontrak gerak.** Petakan route aktual di app_router.dart ke daftar cakupan di atas. Temukan state event lama/baru untuk streak, batch, unlock, jawaban, Primary, pekerjaan TTS dan progres. Tentukan owner controller, ID deduplikasi, tanggal lokal dan haptic tiap event. Tidak mengubah aturan bisnis.
2. **Fondasi painter dan dependency.** Tambahkan painter api, bara, burst bintang dan widget reveal/reusable transition. Perbarui motion scope untuk mengamati perubahan disableAnimations dan lifecycle. Ganti penggunaan flutter_animate yang tercantum dengan API Flutter bawaan; hapus dependency hanya setelah pencarian memastikan tidak ada import tersisa.
3. **Home dan Deck.** Terapkan api streak statis/aktif, ignition yang hanya dipicu event hari ini, progress Deck yang tenang, dan selebrasi satu kali saat Quiz unlock. Pastikan route re-entry tidak mengulang efek.
4. **Flashcard dan Quiz.** Pertahankan flip/parallax, aktifkan equalizer hanya saat playback, tambahkan selesai-batch, burst jawaban benar, feedback salah, pergantian soal dan bintang hasil bertahap.
5. **Progress dan Settings/BYOK.** Tambahkan count-up/shimmer chunk berbasis commit, status TTS yang berbasis fase, sweep ring/kalender, invalid-key feedback serta Primary/model transition.
6. **Rute sisa dan pembersihan.** Terapkan transisi yang sesuai pada Login/onboarding/transfer, Impor Deck, Riwayat, Multiplayer, pengaturan lain, navigasi utama dan loading bersama. Tinjau agar tidak ada layar dengan loop dekoratif tanpa alasan.
7. **Verifikasi tanpa APK.** Jalankan tes terfokus lalu tes widget/regresi yang relevan, dart format dan flutter analyze. Jangan build APK. Pemilik mencoba lewat hot reload/restart dan memeriksa animasi perangkat.

### Kriteria penerimaan dan risiko

- Setiap halaman/area rute pada peta punya satu keputusan gerak yang eksplisit; halaman baca/data tidak diberi selebrasi tambahan.
- Ignition hanya jalan sekali setelah perubahan aktivitas hari ini yang nyata. Resume/refresh/re-entry tidak memicu ulang.
- Jawaban benar menghasilkan satu burst; hasil memberi 0–3 bintang sesuai akurasi dan tidak menggandakan pencatatan/haptic.
- Tidak ada painter, shimmer atau equalizer yang berjalan saat tidak terlihat, paused, route tertutup, playback berhenti atau minim gerak aktif. Semua controller/listener/timer berakhir setelah dispose.
- Tidak ada dependency animasi eksternal atau import flutter_animate tersisa setelah migrasi. Tidak ada mascot.
- Tidak ada perubahan posisi/ukuran Flashcard pada 320 px, layar pendek, lanskap atau skala teks besar. Fokus, semantik, kontras dan status akhir tetap tersedia.
- Pada perangkat rujukan, painter hanya merepaint area lokal dan gerak yang terlihat tetap mulus mendekati 60 fps. Bila performa rendah, kurangi bara dan layer aktif sebelum menambah durasi atau efek global.
- Verifikasi mencakup enable/disable reduced motion saat animasi berjalan, lifecycle background/resume, hasil kosong, batch pendek, error API/offline, playback gagal, navigasi cepat dan rebuild.
- **Checkpoint A:** painter dan penghentian controller lulus tes widget; Home tidak memicu ignition saat hydration.
- **Checkpoint B:** Flashcard/Quiz tetap stabil dan tiap event menghasilkan maksimal satu efek/haptic.
- **Checkpoint C:** seluruh route di peta sudah ditinjau, import dependency dibersihkan, analyze/tes lulus. Setelah itu perubahan sumber siap ditinjau pemilik melalui hot reload/restart.
