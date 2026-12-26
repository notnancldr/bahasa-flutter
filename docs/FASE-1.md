# Fase 1 · Menjaga data pengguna dan merapikan batas fitur

Target fase ini adalah agar proyek bisa diuji dari checkout bersih, data yang masuk diperiksa sebelum disimpan, dan kode yang menangani data tidak perlu tahu bentuk layar.

```mermaid
flowchart TD
  A[Catat kondisi commit awal] --> B[Periksa dependensi dan arah impor]
  B --> C[Batasi akses berkas dan transfer]
  C --> D[Satukan penyimpanan deck]
  D --> E[Pisahkan tampilan Home dan data]
  E --> F[Uji otomatis dan ukur ulang]
  F --> G{Lolos pemeriksaan?}
  G -- Tidak --> C
  G -- Ya --> H[Catat batas pengujian dan serahkan panduan]
```

| Urutan | Pekerjaan | Syarat selesai |
|---|---|---|
| 1 | Ukur commit awal dengan SDK yang sesuai | Ada hitungan berkas, hasil analisis dan status tes |
| 2 | Pisahkan konfigurasi lokal dari rilis, batasi penghapusan dan berkas masuk | Tanpa aset rahasia, dokumen lain tetap ada, input salah ditolak |
| 3 | Perkuat transfer lokal dari QR sampai pemulihan | Server TLS memeriksa pin QR, kode sekali pakai, ukuran dan format. Tes lokal memakai soket loopback |
| 4 | Rapikan Home dan penulisan deck | Domain bebas UI dan I/O langsung, impor dan AI memakai satu jalur tulis |
| 5 | Periksa teks, layar sempit dan interaksi | Pesan tersedia dalam bahasa Indonesia dan Inggris. Input kosong tidak mengirim data |
| 6 | Jalankan pemeriksaan ulang | Hasil, catatan rilis dan sisa risiko tersedia di [audit](AUDIT.md) |

**Hasil lokal** · Analisis bersih dan 117 tes lulus. Build web berhasil memakai SQLite WASM dan IndexedDB. [Laporan hasil dan batas pengujian](AUDIT.md) memuat rincian.

Perubahan protokol TLS, batas jaringan browser, dan kompatibilitas IndexedDB sudah diterapkan. Uji sertifikat dan pemulihan tetap perlu dilakukan pada dua perangkat dengan versi aplikasi sama sebelum rilis. Pemeriksaan terhadap situs yang ditautkan dari README memerlukan kode dan konfigurasi hosting situs tersebut.
