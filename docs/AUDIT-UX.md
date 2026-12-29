# Audit pengalaman pengguna Basa

## Alur saat ini

- [x] Login dan onboarding menyediakan pilihan bahasa ID/EN. Pengguna dapat memilih pengaturan AI atau melewatinya.
- [x] Beranda menampilkan streak, progres dan aksi belajar. Tur membantu pengguna mengenali kontrol utama dan dapat diulang.
- [x] Detail deck menampilkan aksi Flashcard dan Quiz, status kartu, audio serta pencarian kosakata. Quiz memiliki soft lock dan pilihan bypass.
- [x] Flashcard memakai kartu bertumpuk, indikator batch dan tombol balik. Quiz memberi umpan balik jawaban dan ringkasan hasil.
- [x] Statistik menampilkan streak, akurasi, pilihan bulan/tahun dan kalender. Pemilihan tanggal menampilkan detail aktivitas.
- [x] Laga menyediakan pilihan membuat atau bergabung dengan ruangan lokal. Pengaturan mengelola koneksi AI dan suara.

## Desain dan aksesibilitas

Tema gelap memakai latar `#0B1520`, kartu `#142230`, border `#243648` dan aksen `#38C9B5`. Nunito Sans dipakai melalui tema. Komponen gerak mengikuti pengaturan pengurangan animasi. Tema terang tetap tersedia melalui pengaturan.

## Verifikasi

- [~] Verifikasi tata letak layar pendek, teks panjang, pembesaran teks, pembaca layar dan kontras pada perangkat nyata.
- [~] Ukur frame rate dan respons haptic di perangkat kelas rendah.
- [ ] Lakukan uji kegunaan dengan pengguna baru. Hasil tes otomatis saat ini dicatat di [audit kode](AUDIT.md).
