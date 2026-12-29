# Status dan rencana Basa

Status memakai `[x]` untuk implementasi di kode, `[~]` untuk parsial atau perlu verifikasi perangkat, dan `[ ]` untuk backlog. Status implementasi tidak menjamin semua perangkat telah diuji.

## Belajar dan deck

- [x] Flashcard memprioritaskan 10 kartu baru per batch dan menawarkan kuis atau batch berikutnya setelah selesai.
- [x] Status kartu disimpan per deck. Kuis menggunakan kartu Belajar atau Dikuasai. Detail deck menyediakan penjelasan soft lock dan jalur bypass.
- [x] Kuis membagi pilihan kartu Belajar dan Dikuasai sekitar 70/30 ketika jumlah memungkinkan. Hasil kuis memperbarui statistik dan status kartu.
- [x] Impor dan ekspor `.euy` mendukung deck teks serta klip audio opsional.
- [~] Uji alur belajar dan impor pada berbagai ukuran layar serta perangkat fisik.

## AI dan suara

- [x] Generator mendukung Gemma lokal dan BYOK dengan katalog model penyedia, pilihan manual serta beberapa koneksi.
- [x] Auto-Fallback mati secara default. Kesalahan autentikasi mengarahkan pengguna ke pilihan kunci. Kondisi offline menghentikan percobaan lanjutan.
- [x] Draf hasil bagian yang berhasil disimpan lokal. Generator dapat melanjutkan sisa kartu dengan menyertakan kartu yang sudah dibuat.
- [x] Suara lokal memakai katalog bawaan, validasi paket dan klip, serta TTS perangkat sebagai alternatif.
- [~] Verifikasi unduhan, sintesis, pemutaran offline dan transfer klip di Android/iOS fisik.

## UI dan gerakan

- [x] Tema navy solid, aksen teal, tipografi Nunito Sans dan komponen bersama diterapkan pada layar utama.
- [x] Beranda, detail deck, flashcard, statistik dan Laga memiliki tampilan khusus yang mengikuti tema.
- [x] Gerakan mencakup streak, transisi kartu, umpan balik kuis, progres generator dan pengaturan AI. Komponen gerak bersama menghormati pengurangan animasi.
- [~] Periksa keterbacaan, aksesibilitas, frame rate dan gerakan pada perangkat kelas rendah serta layar pendek.

| Halaman | Momen dan elemen | Gerakan | Intensitas | Tujuan |
|---|---|---|---|---|
| Beranda | Streak aktif dan naik | Api dan overlay perayaan | Tinggi saat naik | Menandai pencapaian |
| Detail Deck | Kuis terbuka | Umpan balik perubahan status | Sedang | Menjelaskan aksi tersedia |
| Flashcard | Balik kartu dan speaker | Flip, indikator audio | Sedang | Menunjukkan respons |
| Quiz | Jawaban benar dan hasil | Bintang dan haptic | Tinggi | Menguatkan hasil |
| Generate Deck | Bagian selesai | Progres dan shimmer | Tenang | Menjelaskan pekerjaan berjalan |
| Suara | Sintesis | Indikator progres | Tenang | Menunjukkan status |
| Accuracy | Ring dan kalender | Transisi data | Tenang | Membantu membaca statistik |
| Settings/BYOK | Pemeriksaan dan pilihan kunci | Umpan balik tombol dan badge | Sedang | Mengonfirmasi tindakan |

## Audit dan tindak lanjut

- [x] Sinkronkan dokumentasi dengan struktur dan kontrak sumber. Lihat [hasil audit](docs/AUDIT.md).
- [~] Jalankan pemeriksaan otomatis setiap perubahan dan validasi perangkat sebelum rilis.
- [ ] Ukur performa animasi dan penggunaan memori pada perangkat nyata.
- [ ] Tinjau kembali dependensi dan lisensi model sebelum rilis berikutnya.
