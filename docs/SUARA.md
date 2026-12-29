# Suara Flashcard di Android dan iOS

## Cara memakai

1. Saat meninjau deck baru, pilih **Otomatis**, **Suara natural jika tersedia**, atau **Suara perangkat saja**. Lihat bahasa dan ukuran unduhan sebelum membuat deck. Pilihan ini tersimpan di **Pengaturan → Suara AI**. Pilih suara perangkat jika ingin melewati unduhan.
2. Setelah deck tersimpan, langsung mulai belajar. **Detail Deck** menampilkan jumlah klip siap, gagal dan tersisa. Ketuk **Jeda** atau **Lanjutkan** sesuai kebutuhan. Deck lama dan impor dapat memakai **Siapkan audio**. Proses berjalan selama aplikasi aktif dan dilanjutkan dari penanda lokal jika proses aplikasi terputus. Render hanya mengisi klip yang belum siap.
3. Ketuk speaker sisi pertanyaan untuk mendengar teks `translation`. Jika klip belum ada, aplikasi mencoba suara offline OS yang sesuai. Pasang suara dari pengaturan perangkat jika belum tersedia. Tidak ada unduhan paket Basa saat menekan speaker.
4. Setelah audio siap, pilih **Hapus model** untuk menghemat ruang atau **Simpan sementara** untuk deck berikutnya. Menutup dialog menyimpan model sementara. Saat startup, aplikasi menghapus cache yang tidak dipakai selama 7 hari. Hapus manual dari **Pengaturan → Suara AI**. Penghapusan ditunda jika ada pekerjaan yang masih memerlukan model.
5. Gunakan **Detail Deck → Ekspor .euy**. Periksa jumlah klip dan ukuran file sebelum menyimpan. Bila file terlalu besar, pilih **Hanya teks** atau batalkan. Impor tidak mengunduh model. Transfer profil terpisah dan tidak membawa audio. Ekspor deck sebelum mengganti profil atau menghapus data.

## Katalog awal

| Bahasa | Otomatis | Natural | Lisensi yang dicantumkan sumber |
| --- | --- | --- | --- |
| Inggris AS | KittenTTS Nano 0.8 INT8, 31,2 MB | Kokoro 0.19 INT8, 103,2 MB | [KittenML](https://huggingface.co/KittenML/kitten-tts-nano-0.8-int8) dan [Hexgrad](https://huggingface.co/hexgrad/Kokoro-82M), Apache-2.0 |
| Jerman | Piper Thorsten, 20,9 MB | Sama | [Thorsten](https://github.com/thorstenMueller/Thorsten-Voice), dataset CC0 |
| Prancis | Piper SIWIS, 20,9 MB | Sama | [SIWIS](https://datashare.is.ed.ac.uk/handle/10283/2353), dataset [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), atribusi disertakan bersama klip |
| Spanyol | Piper DaveFX, 21,2 MB | Sama | [DaveFX](https://github.com/NabuCasa/voice-datasets), dataset CC0 |
| Bahasa lain termasuk Indonesia, Jepang dan Korea | Suara OS jika tersedia | Sama | Tidak ada unduhan model Basa |

Ukuran di tabel adalah unduhan desimal dari [paket Sherpa](https://github.com/k2-fsa/sherpa-onnx/releases/tag/tts-models). Ekstraksi memerlukan ruang sementara tambahan. Folder terpasang berisi satu jaringan ONNX, token, data eSpeak NG dan, untuk Kitten serta Kokoro, `voices.bin`. APK menyertakan runtime dan manifest. Bobot diunduh sesuai bahasa. Hanya gunakan model dengan izin komersial dan distribusi audio yang sesuai. Periksa terpisah lisensi dataset, bobot, suara dan data pendukung seperti [eSpeak NG](https://github.com/espeak-ng/espeak-ng) sebelum distribusi komersial. Entri Piper mengacu pada dataset di MODEL_CARD paket. Hindari paket BY-NC.

## Memperbarui katalog

1. Gunakan [assets/voices.json](../assets/voices.json) sebagai contoh payload UTF-8. Pertahankan `schemaVersion: 1`, naikkan `revision`, gunakan ID aman unik, URL HTTPS, ukuran byte aktual unduhan dan file terpasang, SHA-256 arsip asli, speaker, locale, versi, aset dan atribusi. Hanya masukkan suara yang sudah ditinjau. Adaptor 1 menerima arsip tar.bz2 dengan satu folder utama dan struktur seperti paket bawaan. Penambahan keluarga runtime atau format lain memerlukan pembaruan aplikasi.
2. Di luar aplikasi, tanda tangani **byte asli payload** menggunakan Ed25519. Publikasikan berkas JSON HTTPS maksimal 512 KiB berbentuk `{"payload":"<Base64 byte JSON>","signature":"<Base64 tanda tangan>"}`. Kunci privat hanya di penerbit. Endpoint harus menyajikan berkas langsung tanpa redirect.
3. Saat menyiapkan aplikasi pertama kali, konfigurasikan `--dart-define=BASA_VOICE_MANIFEST=https://domain-pemilik/voices.json` dan `--dart-define=BASA_VOICE_PUBLIC_KEY=<Base64 kunci publik Ed25519 32 byte>`. Tanpa keduanya, aplikasi menggunakan katalog bawaan. Setelah dikonfigurasi, perubahan paket yang kompatibel cukup diterbitkan di endpoint yang sama. Aplikasi memeriksa pembaruan saat dibuka dan tetap memakai katalog valid terakhir jika pembaruan gagal.

## Penyimpanan dan pemeriksaan

Di Application Support, `basa_voice/` menyimpan katalog bertanda tangan, cache `.model`, penanda `.job` tanpa teks dan `deck_audio/<id-deck>/`. Kolom `cards.audioPath` menyimpan nama klip relatif. Satu isolate Sherpa menghasilkan PCM per kartu, channel `basa/voice` mengodekan AAC-LC mono dalam M4A dengan target 48 kbps. Batas sintesis 300 unit kode UTF-16 dan 29 detik untuk menyediakan ruang bagi padding encoder.

JSON lama tetap berlaku. Jika ada klip, root memuat `audioVersion: 1`. Masing-masing `listCards[].audio` dapat berisi `mime` bernilai `audio/mp4`, `bytes`, `sha256`, `dataBase64` dan `attribution`. Total file 8 MiB termasuk Base64. Lihat [validasi impor](KEAMANAN.md).

Setelah integrasi plugin, hentikan aplikasi dan jalankan ulang dengan kode native baru. Untuk memeriksa hasil, buat deck Inggris, jeda dan lanjutkan, hapus model setelah selesai, lalu putar lagi dalam mode pesawat. Ekspor, impor ke perangkat kedua tanpa model dan bandingkan audio. Coba juga deck tanpa klip, ID ganda, paket rusak, file di atas batas dan ruang penyimpanan rendah. Cek bahwa suara perangkat bekerja saat offline dan tombol speaker tidak membalik kartu.

## Status verifikasi

- [x] Katalog bawaan, validasi klip dan channel `basa/voice` tersedia di sumber.
- [~] Sintesis, pemutaran offline, izin sistem dan pertukaran klip masih perlu diuji pada Android/iOS fisik.
- [ ] Ukur waktu sintesis dan penggunaan ruang pada perangkat kelas rendah.
