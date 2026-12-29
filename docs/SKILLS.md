# Memakai skill seperlunya

Instalasi berlaku di profil Codex lokal. Folder skill berada di `~/.codex/skills/<nama>/SKILL.md` atau `$CODEX_HOME/skills`. Repo ini hanya menyimpan panduannya dan tidak memiliki folder `.skills/`. Revisi pendek di bawah menunjuk sumber saat audit.

| Sumber dan revisi | Modul terpasang | Kapan dipakai |
|---|---|---|
| [Bergside](https://github.com/bergside/awesome-design-skills/tree/f631a09b4fcc0166f2e2c1a8c81906ef680c57e8/skills/material) · f631a09 | `material` | Fokus, kontras, warna semantik dan hierarki Material |
| [Anti-Slop](https://github.com/miqdadbadjuber/anti-slop/tree/98bad5634f84b5f3f3bcc6fefaca6aa318982e51/skills) · 98bad56 | `antislop`, `antislop-code`, `antislop-layoutmobile` | Komentar yang menjelaskan alasan, teks singkat dan layar sempit |
| [Hallmark](https://github.com/Nutlope/hallmark/tree/04977e15f3dfd6ee4b74c887dac3eb52665d6c92/skills/hallmark) · 04977e1 | `hallmark` | Tinjau formulir, fokus, status nonaktif dan pesan kesalahan. Pakai padanan Flutter |
| [Ponytail](https://github.com/DietrichGebert/ponytail/tree/c01848810e995f356b91dfcf5d1d24fa8c5dda67/skills/ponytail) · c018488 | `ponytail` | Perubahan terkecil yang menyelesaikan masalah termasuk tes |
| [Addy Osmani](https://github.com/addyosmani/agent-skills/tree/702dac3bb2282d8c88c003acb15070e21331cd08/skills) · 702dac3 | `planning-and-task-breakdown`, `context-engineering`, `code-review-and-quality`, `code-simplification`, `security-and-hardening` | Pilih modul sesuai tugas. Untuk audit mulai dari batas data masuk dan tes |
| [Graphify](https://github.com/Graphify-Labs/graphify/tree/93060102f482ff4c757344187fe51b0192bdc3ad/skills/graphify) · 9306010 | `graphify` dan CLI 0.9.133 | Relasi lintas fitur dan jalur pemanggil |
| [GitHub](https://github.com/github/awesome-copilot/tree/72b50b3a8e3730d0d4f715cb8202740894414f74/skills/security-review) · 72b50b3 | `security-review` | Ikuti input dari antarmuka ke penyimpanan. Konfirmasi temuan dengan kode dan tes Dart |

## Menghemat konteks

1. Mulai di `agent.md`. Untuk satu simbol gunakan `rg -n 'NamaKelas' lib test`. Untuk tugas biasa cukup buka satu fitur dan tes yang relevan.
2. Untuk pertanyaan lintas fitur buat indeks struktur lokal dari root, lalu ambil secukupnya.

   ```sh
   graphify update lib
   (cd lib && graphify query "TransferRepositoryImpl" --budget 350)
   ```

   Hasil dibuat di `lib/graphify-out/`. Ekstraksi ini tidak memakai LLM. Periksa hubungan di berkas sumber karena dukungan Dart berbasis pola dan ARB dilewati. Bangun ulang setelah perubahan struktur.
3. Baca bagian referensi skill yang dibutuhkan. Saat mengubah UI pertahankan NunitoSans dan tema Basa. Uji teks panjang, tema gelap, fokus, tombol nonaktif dan pesan kesalahan. Jangan menyalin aturan CSS atau contoh warna web secara langsung.
4. Saat pindah mesin, pasang hanya subfolder yang dipakai dari tautan tersebut dengan `skill-installer` dan periksa revisinya. CLI dapat dipasang terpisah dengan `uv tool install graphifyy==0.9.133`. Proyek tetap bisa dianalisis memakai Dart dan `rg` tanpa skill.

## Hasil penerapan audit

- [x] Tinjau struktur, batas data, keamanan dan tes dengan panduan review, penyederhanaan, serta keamanan.
- [x] Tinjau komponen UI terhadap tema solid dan pengurangan animasi dengan panduan desain.
- [x] Periksa relasi kode dari sumber dan pencarian simbol. Indeks Graphify lokal yang lama tidak dipakai sebagai bukti perubahan terbaru.
- [~] Skill dan CLI terpasang per mesin. Periksa ketersediaannya ketika berpindah komputer. Panduan sumber di atas tidak berarti semua skill harus dimuat untuk setiap tugas.
