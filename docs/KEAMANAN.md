# Batas keamanan Basa

Dokumen ini menjelaskan kontrol pada kode saat ini. Kontrol aplikasi tidak menjamin perangkat, jaringan atau penyedia bebas risiko.

## Kunci dan AI

- `settings/data/datasources/ai_key_store.dart` menyimpan snapshot koneksi yang dipilih untuk diingat melalui `flutter_secure_storage`. Preferensi biasa hanya menyimpan penanda vault dan pengaturan Auto-Fallback. Kunci sesi yang tidak diingat berada di memori.
- Pengguna dapat menyimpan beberapa koneksi, termasuk beberapa kunci pada penyedia yang sama. Pengaturan mengatur koneksi utama dan cadangan. Kunci tidak ikut ekspor deck atau transfer profil.
- Klien memakai HTTPS ke penyedia yang dipilih. Awalan kunci membantu deteksi, tetapi pilihan manual tetap tersedia. Katalog model dimuat dari API penyedia.
- Auto-Fallback mati secara default. Jika aktif, kesalahan yang dapat dicoba ulang dapat berpindah model pada penyedia yang sama. Kesalahan autentikasi mengarahkan ke kunci lain. Saat offline, proses berhenti.
- Penyedia menerima isi permintaan pembuatan deck. Permintaan dapat dikenai biaya. Tinjau target dan batas permintaan sebelum menjalankan. Draf lokal menyimpan prompt dan kartu hasil, tanpa kunci API. Data draf tidak dienkripsi oleh aplikasi.
- Jika kunci pernah masuk ke riwayat Git atau distribusi, cabut dan ganti di penyedia. Pemeriksaan berkas saat ini tidak menggantikan pemeriksaan riwayat.

## Transfer dan impor

- Transfer profil menggunakan server Wi-Fi lokal dengan TLS, pin sertifikat dari QR dan kode sekali pakai. Undangan memiliki masa berlaku. Batas unggahan transfer 32 MiB. Jangan bagikan QR kepada pihak lain.
- Pemulihan memvalidasi data dan hubungan ID sebelum menulis. Transaksi dilakukan per basis data, sehingga kegagalan di tengah dapat meninggalkan basis data yang sudah selesai ditulis.
- `DeckDbLoader.validateId` membatasi karakter dan panjang ID deck. Impor `.euy` membatasi berkas ke 8 MiB. Klip opsional diperiksa berdasarkan ukuran, SHA-256, format dan dekode native. Hash mendeteksi perubahan data, tetapi tidak mengidentifikasi pembuat.
- Laga menggunakan koneksi lokal dengan autentikasi sesi. Gunakan jaringan tepercaya dan jangan sebarkan kode undangan.

## Suara dan model

- Katalog suara bawaan tersedia di `assets/voices.json`. Pembaruan opsional memerlukan tanda tangan Ed25519 dan revisi yang lebih baru. Paket diperiksa berdasarkan ukuran dan SHA-256, dengan pembatasan ekstraksi.
- Model Gemma lokal diunduh dari revisi yang dipatok dalam `model_download_service.dart`. Layanan memeriksa ukuran dan SHA-256 sebelum memakai berkas.
- Teks kartu dan rekaman dapat ikut dalam `.euy`. Periksa penerima sebelum membagikannya. Lihat [panduan suara](SUARA.md).

## Batas verifikasi

- [~] Uji Keychain, Android Keystore, penghapusan, pencadangan dan pemulihan pada perangkat nyata.
- [~] Uji TLS, pemindaian QR dan pemulihan pada dua perangkat dengan versi aplikasi yang sama.
- [ ] Tinjau keamanan dependensi native dan konfigurasi hosting saat rilis. Audit kode tidak mencakup perangkat yang sudah disusupi atau layanan penyedia.
