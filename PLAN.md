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
| Pembuatan deck | Pakai ulang `generateDeckChunks`, `AiDeckJsonParser`, progres dan `saveDeck`. Pertahankan target online 4 × 25 kartu. Sesuaikan ukuran bagian jika batas keluaran model diketahui lebih kecil. Kunci pilihan koneksi selama satu proses. |

**Kebijakan yang dipertahankan.** Batas aplikasi saat ini satu deck online per hari untuk seluruh penyedia, tercatat setelah penyimpanan berhasil. Memeriksa kunci atau memuat katalog tidak menghabiskan jatah deck. Batas API dan biaya dari penyedia tetap terpisah. Pilihan `disabled` dan Gemma lokal tetap berjalan tanpa kunci. Kunci debug pengembang tidak pernah menjadi cadangan untuk BYOK.

## Perlindungan data dan biaya

- Kunci hanya di memori secara default. Opsi **Ingat di perangkat ini** memakai [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) dengan penyimpanan terlindungi Android dan Keychain iOS. Kecualikan rahasia dari cadangan dan sinkronisasi. Bila penyimpanan gagal, tawarkan mode sesi. Jelaskan risiko perangkat yang telah disusupi. Jangan membundel kunci pengembang di aplikasi.
- Jangan menaruh kunci di URL, log, exception mentah, state yang dapat dicatat, analitik, `SharedPreferences`, SQLite, ekspor `.euy`, atau transfer profil. Hanya ID penyedia dan model yang boleh disimpan sebagai preferensi biasa. Bersihkan isian dan batalkan permintaan tertunda saat koneksi dihapus. Putuskan koneksi saat menghapus data, menghapus atau mengganti profil. Pertahankan pembersihan kunci Gemini lama.
- Gunakan HTTPS ke host terdaftar, autentikasi lewat header, tanpa mengikuti redirect. Perlakukan ID model sebagai data, validasi dan enkode sebelum dipakai pada path. Hindari membocorkan isi respons galat. Tidak ada server perantara milik Basa pada rancangan ini.
- Pisahkan percobaan ulang katalog dari inferensi. Perbaiki perilaku lama yang mencoba ulang semua galat hingga tiga kali. Untuk BYOK hentikan permintaan saat autentikasi, izin, model atau kuota ditolak. Hormati `Retry-After`. Jika status permintaan berbayar tidak jelas, minta konfirmasi sebelum mengulang. Beri tahu jumlah kartu yang berhasil bila hasil sebagian. Jangan ubah perilaku Gemma lokal.

## Tahap implementasi

| Tahap | Lingkup dan ketergantungan | Kriteria selesai dan verifikasi |
|---|---|---|
| 1 | Deteksi, konfigurasi domain dan penyimpanan kunci | [x] Tes dengan kunci contoh membuktikan input ambigu tidak memicu jaringan, data sensitif tidak tercatat, serta simpan, ganti, hapus dan reset berfungsi. |
| 2 | Koneksi Groq sampai pemilihan model di `ai_settings_page.dart`, setelah 1 | [x] Dengan HTTP tiruan, satu klik hanya menghubungi host yang dipilih. Model baru muncul setelah refresh. Kunci gagal tidak merusak pilihan aktif. |
| 3 | Integrasi pembuatan deck di repository dan `generate_deck_page.dart`, setelah 2 | [x] Uji dari pilihan model hingga kartu tersimpan, progres, batas harian, pembatalan, hasil sebagian dan kegagalan tanpa pengulangan berbayar otomatis. |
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
