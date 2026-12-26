# Audit struktur dan hasil Fase 1

**Kerapian berkas naik dari 85,13% menjadi 94,44%** atau 9,31 poin persentase. Pada commit awal `cbf8305`, sebanyak 47 dari 316 berkas terkena setidaknya satu penanda, setara dengan 14,87%. Setelah perubahan, 18 dari 324 berkas masih perlu ditinjau.

Struktur per fitur dan pola BLoC sudah konsisten di sebagian besar aplikasi. Masalah yang paling berdampak berada di jalur transfer, penghapusan data dan konfigurasi kunci. Temuan tersebut ditangani terpisah dari skor kerapian. Lihat [catatan keamanan](KEAMANAN.md).

## Cara membaca angka

| Pemeriksaan terhadap berkas Dart di `lib/` | Awal | Sesudah |
|---|---:|---:|
| Format berbeda dari `dart format` | 20 | 0 |
| Domain mengimpor UI, data, lokalisasi, I/O atau plugin yang diperiksa | 4 | 0 |
| Data mengimpor presentation | 2 | 0 |
| Blok `catch` kosong tanpa keterangan | 6 | 0 |
| Memiliki 20 baris kode sama berurutan dengan berkas lain | 23 | 15 |
| Lebih dari 400 baris fisik | 6 | 6 |
| Berkas unik dengan minimal satu penanda | 47 | 18 |
| Berkas yang lolos seluruh pemeriksaan | 269/316 | 306/324 |

Skor = 100 × jumlah berkas tanpa penanda ÷ jumlah berkas yang diperiksa. Satu berkas bisa muncul pada beberapa baris dan hanya mengurangi skor sekali. Tiga berkas lokalisasi hasil generator serta berkas `.g.dart` dikecualikan. Tes dinilai melalui eksekusi terpisah.

Saya memilih batas 400 baris dan 20 baris identik sebagai petunjuk untuk peninjauan. Skrip mengabaikan baris kosong, spasi tepi dan baris komentar `//` saat membandingkan blok. Tanda tangan metode atau susunan widget yang kebetulan sama bisa ikut terhitung. Pemeriksaan impor langsung belum melacak semua dependensi tidak langsung. Persentase ini mengukur enam indikator lokal, sehingga tidak menunjukkan cakupan tes, mutu visual atau ketahanan terhadap serangan.

## Perubahan utama

- Memindahkan model dashboard ke domain Home. Terjemahan, ikon dan warna dipilih di presentation. Mengeluarkan layanan unduhan dari domain Login dan memisahkan event transfer dari implementasi Shelf.
- Menyatukan penulisan deck dari AI dan impor memakai satu transaksi. Menyatukan pengaturan kelompok kartu, percobaan ulang dan pembacaan JSON untuk kedua model. Menggunakan komponen pilihan periode yang sama pada statistik dan riwayat.
- Membatasi operasi penghapusan pada berkas milik aplikasi, memvalidasi berkas yang masuk, dan menghilangkan jalur sukses semu dari nama berkas serta unduhan model.
- Menambahkan TLS dengan pin sertifikat dari QR, kode sekali pakai, kedaluwarsa transfer, validasi IP dan ukuran payload. Mengaktifkan tombol kirim hanya untuk alamat valid. Membedakan berkas terkirim dari pemulihan selesai.
- Menghapus keharusan membuat `.env` untuk menjalankan aplikasi. Konfigurasi Gemini hanya tersedia saat debug. Mengurangi dependensi langsung aplikasi dari 31 menjadi 25 serta paket terkunci dari 159 menjadi 129. Memperbarui dua versi yang ditarik, yaitu `cupertino_ui` 1.1.0 → 1.1.8 dan `material_ui` 1.3.0 → 1.14.0. Pemeriksaan akhir melaporkan 63 paket dengan versi lebih baru di luar batas resolusi saat ini.
- Memisahkan pilihan “Lanjut tanpa AI” dari pilihan Gemini. Saat pemrosesan belum tersedia, aplikasi menawarkan pengaturan AI sebelum pengguna mengisi formulir deck. Layar pembuatan dan ringkasan berbagi satu penghitung batas harian.
- Melengkapi 16 kunci bahasa Inggris yang sebelumnya menggunakan teks Indonesia. Kedua berkas ARB sekarang memiliki 414 kunci pesan yang sama. Audit ini belum memeriksa setiap string literal di seluruh UI.
- Memasang [13 modul skill](SKILLS.md) dari enam sumber pilihan dan satu sumber keamanan tambahan. Graphify kini memindai 329 berkas di `lib/`, sedangkan skor dihitung langsung dari sumber. Data grafik hanya ada secara lokal dan diabaikan Git.

## Verifikasi

Acuan pengujian Flutter 3.47.4 dan Dart 3.13.3 sesuai revisi `.metadata`. SDK bawaan komputer masih menggunakan Dart 3.9.2. Pengujian memakai SDK terpisah.

| Pemeriksaan | Commit awal | Sesudah |
|---|---|---|
| `flutter analyze --no-pub` | 1 peringatan aset `.env` hilang | 0 masalah |
| `flutter test --no-pub` | Checkout bersih gagal membangun aset. Setelah menyalin contoh tanpa kredensial di salinan sementara, 95 tes lulus | 117 tes lulus tanpa aset `.env` |
| `flutter build web --no-pub --no-wasm-dry-run` | Gagal pada `sqlite3 → dart:ffi` | SQLite WASM dan IndexedDB berhasil dibangun |
| `flutter build apk --no-pub` | — | Terhalang antrean `buildLogic.lock` yang sedang dipakai Gradle Server VS Code; build native belum terkonfirmasi |
| `flutter gen-l10n` | 16 kunci belum diterjemahkan | 0 kunci hilang |

Pemeriksaan format terhadap 366 berkas di `lib/` dan `test/` serta `git diff --check` lulus. Pengujian transfer memakai soket lokal. Plugin notifikasi dan pengunci layar tidak tersedia di lingkungan tes. Fungsi keduanya saat aplikasi berjalan di perangkat masih perlu diuji.

Repo situs yang dirawat terpisah lulus `npm run lint`, `npm run build` dan `npm audit --omit=dev --audit-level=high`; audit npm tidak melaporkan kerentanan produksi. Build dan header Vercel belum diperiksa setelah deploy.

### Menjalankan ulang

Di root proyek dengan SDK yang sesuai, jalankan perintah berikut. Untuk membandingkan commit lama gunakan salinan bersih terpisah dan jalankan skrip audit yang sama dengan direktori aktif di salinan tersebut.

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
python3 tool/audit_structure.py --list
git diff --check
```

### Dampak bagi pengguna

Kedua perangkat harus diperbarui untuk transfer. Pindai QR sesi TLS dan gunakan Wi-Fi tepercaya untuk semua sambungan antarperangkat. Transfer menerima paling banyak 32 MiB termasuk pembungkus multipart. Impor deck `.euy` dibatasi 8 MiB. Situs terpisah membatasi inspeksi file hingga 5 MiB. Aplikasi tidak memindahkan foto profil atau rekaman audio. Fitur belajar biasa dapat dipakai tanpa AI. Gemini memerlukan kunci debug dan dinonaktifkan untuk rilis. Model lokal memakai file E2B yang dipin SHA-256.

## Prioritas lanjutan

1. Uji TLS dan pemulihan transfer pada dua perangkat, verifikasi siklus hidup sesi multiplayer, dan uji IndexedDB browser setelah reload. Pindahkan Gemini ke backend sebelum mengaktifkan cloud di rilis.
2. Uji Flutter Web setelah reload browser untuk memastikan data IndexedDB tetap ada. Header situs terpisah sudah dikonfigurasi di repo hostingnya, tetapi belum diuji pada deployment produksi.
3. Tinjau 15 berkas dengan blok sama, terutama widget kuis dan halaman multiplayer. Enam berkas panjang mencakup sumber data Deck Details dan Study, halaman Deck, QuizBloc, serta halaman Game dan Room multiplayer. Pisahkan sesuai tanggung jawab setelah tes perilakunya tersedia.
4. Verifikasi jalur unduhan dan pemakaian model pada perangkat nyata. Berkas E2B dipatok ke revisi dan SHA-256 serta ukuran tepat, dan sekarang nama UI cocok. Unduhan model multi-GB, panggilan Gemini, kamera dan pengujian perangkat fisik tidak termasuk dalam hasil tes lokal.

Penilaian pemisahan lapisan dan pengujian merujuk pada [rekomendasi arsitektur Flutter](https://docs.flutter.dev/app-architecture/recommendations). Lihat [rencana Fase 1](FASE-1.md) dan [peta arsitektur](ARSITEKTUR.md) untuk konteks perubahan.
