# Keamanan Basa · Fase 1

Tinjauan defensif atas kode Dart, konfigurasi Flutter dan halaman pemuat HTML di repo ini. Dasar perbandingan adalah commit `cbf8305`. Prioritas mengacu pada dampak sebelum perbaikan. Hasil ini tidak menilai infrastruktur Vercel atau menjamin aplikasi bebas risiko.

| ID | Prioritas | Temuan awal | Penanganan dan batasnya |
|---|---|---|---|
| K1 | Tinggi | Penghapusan profil menelusuri seluruh folder dokumen | `data_storage_local_data_source.dart` membatasi penghapusan ke basis data Basa dan berkas pendamping SQLite. Folder lain dan berkas tak dikenal dipertahankan. Uji hanya di direktori sementara |
| K2 | Tinggi | Server transfer terbuka di semua antarmuka. Nama berkas dapat memilih jalur simulasi | `transfer_server.dart` mengikat alamat Wi-Fi melalui TLS, QR membawa pin SHA-256 dan token sekali pakai, undangan kedaluwarsa dalam lima menit, serta nama dan ukuran berkas dibatasi. `transfer_repository_impl.dart` memeriksa isi |
| K3 | Tinggi | Aset `.env` dan penyimpanan kunci di preferensi bisa mengekspos kunci pengembang | Aset dan jalur simpan dihapus. Kunci lama dibersihkan saat preferensi dibaca. Jalur kunci pengembang untuk debug sudah dihapus. Jika kunci pernah ikut didistribusikan, cabut dan ganti melalui pemilik proyek |
| K4 | Tinggi | ID deck dan nama berkas dari luar memengaruhi lokasi penyimpanan | `DeckDbLoader.validateId` hanya mengizinkan 1–128 huruf ASCII, angka, garis bawah dan tanda hubung. Nama cache dibuat aplikasi. Impor dan transfer memiliki batas ukuran |
| K5 | Sedang | Model parsial, mirror HTTPS atau identitas E4B/E2B salah bisa dilaporkan siap | `model_download_service.dart` mematok E2B ke revisi Hugging Face, membatasi byte yang diunduh, menulis ke lokasi sementara, memeriksa ukuran dan SHA-256 LFS resmi, lalu memindahkan file hanya jika cocok |
| K6 | Sedang | Multiplayer menerima masukan tanpa autentikasi sesi dan koneksi tidak terenkripsi | Host kini memakai TLS dari pin QR, undangan sekali pakai, token Bearer per pemain, batas pesan 16 KiB, satu sambungan SSE, dan masa sesi satu jam. Kesalahan internal tidak dikembalikan |
| K7 | Sedang | Halaman pemuat web belum menetapkan kebijakan sumber | `web/index.html` membatasi sumber skrip, formulir, objek dan base URL, serta menonaktifkan referrer. Header produksi dan kompatibilitas browser belum diverifikasi |

## Alur transfer yang berlaku

1. Penerima membuka layar transfer. Alamat berbentuk `IPv4:port#kode.pin`. QR berisi kode acak 24 karakter dan pin sertifikat SHA-256 43 karakter. Server membuat kunci P-256 per sesi. Sesi berakhir setelah lima menit jika belum ada transfer.
2. Pengirim menerima sertifikat self-signed hanya bila pin di QR cocok. Kode dipindahkan ke header `x-basa-transfer-code`. Permintaan dan isi multipart berjalan dalam TLS. Pengalihan tidak diikuti.
3. Server mewajibkan panjang permintaan, maksimal 32 MiB termasuk pembungkus multipart. Setelah unggahan diterima, kode tidak bisa digunakan kembali. HTTP 200 berarti berkas sudah diterima. Pastikan hasil pemulihan pada layar penerima.
4. Sebelum menulis, aplikasi memeriksa versi 1, profil, kolom wajib, ID deck, keunikan ID serta hubungan log dengan kartu dan sesi. Jalur foto dan audio perangkat lain diabaikan. Setiap basis data menggunakan transaksi sendiri. Profil disimpan setelah penulisan basis data. Jika proses gagal di tengah, perubahan pada basis data yang sudah selesai belum dapat dibatalkan bersama-sama.

**Gunakan Wi-Fi tepercaya.** Isi transfer dan multiplayer dilindungi TLS serta pin QR. QR dan kode undangan tetap rahasia. Kedua perangkat harus memakai aplikasi protokol baru. Hindari jaringan publik yang memblokir koneksi antarperangkat.

## Kunci AI pengguna (BYOK)

- Saat mengetik, awalan hanya diperiksa di perangkat. Pastikan nama penyedia dan domain sebelum menghubungkan. Aplikasi memakai HTTPS langsung ke empat host di [PLAN.md](../PLAN.md), autentikasi lewat header dan tidak mengikuti pengalihan. Respons dibatasi per halaman dan galat mentah tidak diteruskan ke UI.
- Kunci sesi hanya berada di memori. Pilihan **Ingat di perangkat ini** menyimpan koneksi dalam satu objek terlindungi dengan flutter_secure_storage. Android mengecualikan berkas penyimpanan dari backup dan pemindahan perangkat. iOS memakai Keychain yang dibatasi ke perangkat ini saat terbuka, tanpa sinkronisasi. Preferensi biasa hanya menyimpan penanda berupa nama penyedia. Penanda ini juga mencegah pembacaan Keychain dari pemasangan lama setelah preferensi dihapus.
- Memutus koneksi menghapus kunci dari Basa. Hapus data, hapus profil, login baru dan pemulihan profil memutus semua koneksi. Kunci tidak disertakan dalam ekspor deck atau transfer. Pencabutan kunci di sisi penyedia dilakukan oleh pemilik kunci.
- Izin katalog dan izin pembuatan dapat berbeda. Tinjauan deck menampilkan tujuan serta jumlah maksimum permintaan. Jika respons valid berisi terlalu sedikit kartu unik, Basa dapat mengirim hingga dua permintaan tambahan dalam jumlah maksimum yang ditampilkan. Galat penyedia menghentikan proses tanpa pengulangan otomatis. Penyedia dapat mengenakan biaya meski deck gagal disimpan. Periksa riwayat penggunaan di penyedia.
- Perangkat yang disusupi dapat membuka data yang sedang dipakai. Sebelum distribusi, uji penyimpanan, penutupan paksa, pemulihan, penghapusan dan pencadangan memakai perangkat nyata. Pengujian tiruan tidak memastikan perilaku Keychain atau Android Keystore.

## Sebelum rilis lebih luas

- Uji verifikasi sertifikat, kedaluwarsa undangan dan akses token pada dua perangkat nyata. Pengetesan lokal memakai loopback dan belum menggantikan tinjauan implementasi TLS di iOS/Android.
- Uji pemulihan ke penyimpanan sementara sebelum mengganti data aktif. Perluas pemeriksaan ke kolom opsional, rentang nilai dan kelengkapan tabel. Uji benturan ID saat impor ulang.
- Jika kelak memakai kunci milik pengembang, kelola di server dengan autentikasi dan pembatasan penggunaan. Jangan sertakan kunci dalam aplikasi. Model lokal dipin ke revisi dan checksum, lalu tetap perlu diuji pada perangkat fisik.
- Website statis terpisah kini membatasi berkas inspeksi 5 MiB, memeriksa ekstensi sebelum dibaca dan menetapkan CSP, HSTS, referrer, MIME dan permission policy melalui `vercel.json`. Aturan itu perlu diuji pada preview Vercel. Deploy dan header produksi belum diverifikasi.
- Jalankan `flutter pub get --enforce-lockfile` dan periksa peringatan dependensi. Audit ini tidak mencakup riwayat semua rahasia Git, sertifikasi keamanan atau pengujian serangan di layanan aktif.

## Rujukan

Batas ukuran, nama acak dan validasi unggahan mengikuti [OWASP File Upload](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html). Kontrol endpoint dan transport mengacu pada [OWASP REST Security](https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html). Pemisahan kunci mengikuti [panduan Flutter](https://docs.flutter.dev/deployment/obfuscate) dan [panduan kunci Gemini](https://ai.google.dev/gemini-api/docs/api-key). Untuk kebijakan di hosting, lihat [OWASP HTTP Headers](https://cheatsheetseries.owasp.org/cheatsheets/HTTP_Headers_Cheat_Sheet.html) dan [MDN frame-ancestors](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/frame-ancestors).

## Audio dan katalog suara

- `.euy` membawa teks kartu dan dapat membawa rekaman. Bagikan hanya ke penerima yang dituju. Ekspor memilih kolom deck dan kartu secara eksplisit. Kredensial penyedia, konfigurasi, jalur berkas, model dan riwayat sesi tidak dibaca oleh pengekspor. Jangan masukkan rahasia sebagai teks kartu.
- Impor membatasi stream JSON hingga 8 MiB, memeriksa keunikan kartu, versi audio, panjang, Base64, SHA-256, struktur M4A, referensi internal dan dekode AAC mono pada perangkat. Batas per klip 256 KiB dan 30 detik. Hash mendeteksi perubahan data, tetapi tidak membuktikan identitas pembuat. Simpan sementara di ruang privat lalu publikasikan bersama referensi SQLite. ID duplikat perlu persetujuan untuk membuat salinan.
- Hanya [katalog suara](SUARA.md) yang menentukan URL model. Pembaruan HTTPS memerlukan tanda tangan Ed25519 dan revisi naik. Aplikasi mengecek ukuran serta SHA-256 arsip, membatasi ekstraksi dan menolak symlink serta jalur keluar. Teks kartu tidak ikut dalam permintaan katalog atau paket. Suara OS bergantung pada mesin terpasang di perangkat. Android menyaring suara yang membutuhkan jaringan.
