# Audit pengalaman pertama Basa

Lingkup audit meliputi pembukaan aplikasi, pembuatan profil, pilihan AI, tur Beranda dan latihan kartu pertama. Bahasa yang didukung adalah Indonesia dan Inggris.

## Alur setelah perbaikan

1. Logo Basa muncul saat aplikasi menyiapkan halaman awal. Animasi 740 milidetik berjalan sekali dan mengikuti pengaturan kurangi animasi.
2. Pengguna bisa mengganti bahasa sejak layar selamat datang. Profil baru memerlukan nama pengguna dan konfirmasi bahasa. Perubahan bahasa sebelum penyimpanan hanya berlaku untuk tampilan.
3. Di web, profil yang tersimpan langsung membuka Beranda. Di aplikasi native, pengguna dapat melewati pilihan AI dan mulai belajar tanpa mengunduh model.
4. Tur menyorot tombol belajar, tab Deck dan riwayat belajar secara bergantian. **Lewati** menutup tur. **Lanjut** berpindah langkah. **OK** mengakhiri tur. Ikon **?** di Beranda mengulang dari awal.
5. Jika koleksi masih kosong, pengguna dapat menyimpan lima kartu percakapan sehari-hari atau menambah deck sendiri. Jika sudah ada deck, tur menyorot tombol ulas.
6. Pengguna menebak arti, membalik kartu, lalu memilih apakah sudah hafal. Setelah kartu terakhir, ringkasan menampilkan jumlah kartu dan waktu belajar.

## Temuan dan perbaikan

| Prioritas | Hambatan | Perbaikan |
|---|---|---|
| Tinggi | Pemula yang belum punya deck harus menyiapkan materi sendiri | Pratinjau dan latihan siap pakai. Penyimpanan hanya terjadi saat tombol belajar dipilih |
| Tinggi | Pilihan AI dan unduhan besar bisa menghambat latihan pertama | Pilihan untuk melewati AI ditampilkan lebih dahulu. Ukuran unduhan terlihat sebelum pengguna memilih |
| Tinggi | Pada 320 × 550, tombol penilaian mengurangi ruang sampai jawaban terpotong | Ukuran kartu mengikuti tinggi layar. Konten panjang dan tombol dapat digulir bersama |
| Sedang | Pengguna baru perlu menebak fungsi ikon dan tab | Tur memakai posisi elemen nyata. Penjelasan dapat diulang dari Beranda |
| Sedang | Status aktif, bahasa, jarak dan waktu latihan kurang konsisten | Pilihan bahasa bertanda centang, label singkat di dua bahasa dan waktu aktivitas hingga hitungan menit |
| Sedang | Tampilan awal berbeda menurut platform | Layar peluncuran dan animasi Flutter memakai identitas Basa dan aset lokal |

## Rujukan implementasi

- Pembukaan dan navigasi ada di `lib/main.dart`, `lib/core/widgets/basa_splash.dart` dan `lib/core/router/app_router.dart`.
- `HomeTourPreference` menjadwalkan tur saat profil pertama disimpan. Saat pengguna melewati atau menyelesaikan tur, penandanya dihapus. Instalasi yang sudah memiliki profil tidak dipaksa mengikuti tur.
- `HomeTourButton` dan `MainScaffold` menghubungkan penanda tur dengan kontrol asli. Jika sasaran tidak tersedia, lapisan ditutup agar navigasi tetap bisa dipakai.
- `StarterDeck` memasangkan frasa Inggris dan Indonesia. `StarterDeckCubit` menyimpan lewat jalur impor deck yang ada. Bahasa antarmuka menentukan arah latihan awal dan tidak mengubah isi deck yang sudah disimpan.
- Seluruh label baru tersimpan di `lib/l10n/app_id.arb` dan `lib/l10n/app_en.arb`. Jalankan `flutter gen-l10n` setelah mengubahnya.

## Hasil pemeriksaan

- Di pratinjau web lokal, alur mengganti bahasa, membuat profil, melewati tur, memuat ulang, mengulang tur dari tombol bantuan dan membuka kartu pertama berhasil. Masalah jawaban terpotong ditemukan dalam pemeriksaan ini.
- Setelah perbaikan, renderer Flutter menampilkan jawaban dan tombol penilaian tanpa tumpang tindih pada 320 × 550. Sesi percobaan memakai lima kartu, empat jawaban hafal dan satu belum hafal. Angka pada ringkasan sesuai.
- Tur juga diperiksa dalam bahasa Inggris pada 686 × 340 dengan tema gelap dan animasi dinonaktifkan. Tes terkait ada di `test/features/home/presentation/first_visit_test.dart` dan `test/features/decks/study/flashcard_and_quiz_bloc_test.dart`.
- Seluruh 120 tes lulus. Analisis statis bersih dan build web berhasil. Flutter memberi peringatan tentang font `CupertinoIcons`. Tidak ada referensi langsung ke font ini di `lib/`.
- Berkas peluncuran Android dan iOS lolos pemeriksaan sintaks. Pembukaan di perangkat fisik, performa saat aplikasi pertama kali dijalankan, dan pengalaman pengguna pemula sungguhan belum diukur.
