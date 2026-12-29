# Audit kode Basa

## Cakupan

Audit meninjau struktur `lib/`, `test/`, panduan skill, konfigurasi dan seluruh Markdown sumber. Hasil Graphify yang diabaikan Git tidak dipakai sebagai sumber kebenaran. Perubahan redesain yang sudah ada dipertahankan.

## Temuan dan tindakan

| Area | Temuan | Tindakan |
|---|---|---|
| UI dan gerak | Api streak memiliki batas repaint berlapis dan membuat shader tiap lapisan. Pembaruan tanggal dapat memicu rebuild yang tidak perlu | Gunakan warna solid, satu batas repaint dari `MotionLoop` dan perbarui state hanya saat status berubah |
| Widget | Dua widget lama tidak memiliki pemanggil di kode atau tes | Hapus `streak_glow.dart` dan `review_recommendation_card.dart` |
| Suara | Beberapa penanganan kegagalan best effort tidak menjelaskan alasan | Tambahkan penjelasan pada jalur pemutaran, katalog, sintesis dan pembersihan. Perilaku tetap sama |
| Tes | Perubahan siklus hidup api perlu perlindungan regresi | Tambahkan tes status aktif dan animasi dikurangi |
| Alat audit | Deskripsi alat masih merujuk Fase 1 | Jelaskan cakupan dan batas indikator struktur |
| Dokumentasi | Versi, palet, batas AI dan jumlah koneksi pada panduan lama tidak sesuai sumber | Sinkronkan README, rencana, peta kode, keamanan dan panduan lain dengan implementasi |
| Keamanan | Pola kunci umum perlu diperiksa tanpa mencetak nilai | Pemindaian pola pada berkas terlacak tidak menemukan kecocokan. Pemeriksaan ini tidak mencakup riwayat Git atau semua jenis rahasia |

## Ukuran struktur

`python3 tool/audit_structure.py --list` memberi indikator sederhana berdasarkan format, arah impor, catch kosong, blok identik dan panjang berkas.

| Indikator | Sebelum | Sesudah |
|---|---:|---:|
| Berkas tanpa flag | 330/356 (92,70%) | 332/354 (93,79%) |
| Berkas dengan flag | 26 | 22 |
| Format dan arah impor | — | 0 |
| Catch kosong menurut pola | 5 | 0 |

Sesudah audit, 12 berkas memiliki blok 20 baris identik dan 13 berkas melebihi 400 baris. Sebagian beririsan. Ukuran ini membantu menentukan prioritas, tanpa mengukur kebenaran perilaku atau keamanan. Komentar pada penanganan best effort menjelaskan kegagalan yang tetap mungkin terjadi.

## Keamanan dependensi

Pemeriksaan OSV melalui `querybatch` untuk 141 paket hosted di `pubspec.lock` tidak mengembalikan advisory pada versi yang diperiksa. Cakupan bergantung pada basis data OSV. SDK, seluruh pustaka native dan konfigurasi distribusi belum tercakup. Lihat [dokumentasi OSV](https://google.github.io/osv.dev/post-v1-querybatch/).

## Verifikasi

- [x] `dart format` pada berkas Dart yang berubah.
- [x] `flutter analyze --no-pub` bersih pada Flutter 3.47.4 dan Dart 3.13.3.
- [x] `flutter test --no-pub` lulus 196 tes, termasuk tes regresi api.
- [x] `git diff --check` lulus.
- [~] Pengujian perangkat nyata untuk frame rate, audio, Keystore, Keychain dan transfer dua perangkat.
- [ ] Tinjau berkas besar dan blok berulang secara bertahap saat fitur terkait berubah.

Tidak ada build APK. Perilaku bisnis, skema dan migrasi SQLite, format `.euy`, penyimpanan BYOK serta kontrak `basa/voice` dipertahankan.
