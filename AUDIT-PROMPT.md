# PROMPT AUDIT PENUH — Cargo Tally & Warehouse OS

Tempel prompt ini ke sesi agent di folder `C:/Users/DELL/Documents/Projects/tools`.
Ganti bagian **FOKUS** sesuai kebutuhan (mis. "khusus modul Peta" atau "semua modul").

---

## PROMPT (salin mulai baris di bawah ini)

Audit penuh aplikasi Cargo Tally (`Code.js` backend 14,9 rb baris, `index.html` 33,5 rb baris).
Kerjakan **semua** langkah A–J, jangan lompat. Setiap temuan wajib disertai bukti
(nama fungsi + nomor baris + potongan kode atau hasil panggilan live).

**Aturan kerja**
- Bahasa Indonesia. Jangan mengubah data produksi tanpa izin; uji tulis harus bisa dikembalikan.
- Akses live hanya lewat web app endpoint + `login(PIN)`; PIN di `%TEMP%\adm-pin.txt` dan
  `cli-pin.txt`, jangan dicetak ke transkrip.
- Setiap perbaikan: tambah `.freepi/uji-<build>.js`, naikkan versi build di `Code.js` + `index.html`,
  jalankan SEMUA suite `.freepi/uji-*.js`, commit, `bash deploy.sh "..."`, lalu uji ulang live.
- Alat sementara (profiler/endpoint debug) wajib dihapus dan dibuktikan mati
  (`FORBIDDEN: Fungsi tidak tersedia.`) sebelum laporan ditutup.

**A. Peta fungsi (statis)**
1. Daftar semua `function` di Code.js, semua kunci `CARGO_API_ALLOWED_`, semua `CARGO_AUTH_POLICY_`.
2. Bandingkan: endpoint tanpa kebijakan peran, kebijakan tanpa endpoint, endpoint tanpa pemanggil
   di `index.html`, fungsi yang tak dirujuk siapa pun.
3. Pindai `Code.js`: **setiap nama fungsi yang dipanggil tapi tak punya definisi**
   (perhatikan yang ada di dalam `try/catch` — kegagalannya diam-diam).
4. Pindai `index.html`: semua handler inline `onclick=`/`onchange=`/`window.__*` →
   pastikan ada definisinya.

**B. Kontrak data (server ↔ klien)**
1. Kumpulkan semua kunci payload dari `getInitialData` (admin + client) dan semua respons mutasi.
2. Kumpulkan semua field yang dibaca klien (`APP_DATA.x`, `res.x`, `d.x`).
3. Laporkan: field dibaca tapi tak dikirim, field dikirim tapi tak dibaca, tipe berubah
   (array ↔ objek padat `{__padat}`), field yang dihapus tapi masih dirujuk.

**C. Alur tulis & mutasi**
Untuk setiap endpoint tulis: cek sesi+peran, validasi masukan, lock, idempotensi
(`requestId`), audit log, dan **apakah cache yang terkait dibatalkan**
(klop set, versi alamat, cache payload, cache halaman Alamat, cache rute).

**D. Siklus hidup state (INI YANG SERING TERLEWAT)**
1. Setiap nilai yang disimpan (dispatch, KIRIM/jadwal, catatan, kontak, konfirmasi harian,
   rencana, nota, POD): cari **kapan dihapus/kedaluwarsa**.
2. Bila tidak pernah kedaluwarsa → tandai sebagai temuan "state yatim".
3. Setiap nilai yang disimpan di satu tempat tapi dibaca di tempat lain (mis. store Peta vs
   `APP_DATA` di tab Muat): pastikan perubahan langsung terlihat atau ada sinkronisasi.
4. Cari label/tanda yang bisa bertahan selamanya: "(lewat)", "hari ini", "di antrean", "pending".

**E. Konsistensi antar-modul**
1. Normalisasi kunci (`peta_contactsKey_`, `peta_normMarkKey_`, `markKey` klien) — harus sama
   di server dan klien untuk data yang sama.
2. Dua sumber untuk hal yang sama (mis. `peta_stokKlopSet_` vs `peta_klopMarkSet_`,
   `getMarkTrackingData_` vs rumus sheet): pastikan hasilnya sama atau salah satu dibuang.
3. Hitung ulang vs cache: apakah ada jalur yang memakai cache basi setelah mutasi.

**F. Rumus & sheet**
Cek sheet berumus array (`=LET(...)`) tetap utuh: `sheetSpillRusak_` untuk Mark Tracking &
Summary; pastikan penulisan tidak menabrak area spill.

**G. Otorisasi & keamanan**
1. Peran tiap endpoint: admin-only vs admin+client; apakah endpoint client memfilter data
   milik client lain (marking, catatan, kontak, foto, log).
2. Kebocoran: cari respons yang memuat data marking/customer lain.
3. Rate limit, lockout login, redaksi rahasia (`redactAiSecrets_`).

**H. Uji live**
1. Panggil SEMUA endpoint baca sebagai admin dan client; catat waktu + ukuran + hasil.
2. Uji tulis yang bisa dikembalikan (tambah lalu hapus).
3. Periksa data: `stockCheck`, `balanceMinus`, `trackingBroken`, `summaryBroken`.
4. Periksa data yatim: jadwal kedaluwarsa, dispatch tanpa marking, catatan tanpa alamat,
   marking tanpa alamat, alamat ganda.

**I. Performa**
Ukur `getInitialData` (admin+client) dan endpoint Peta (dingin + hangat) beserta ukuran payload;
bila perlu pasang profiler sementara per langkah lalu cabut.

**J. Laporan**
Tulis tabel temuan: `No | Tinggi | Fungsi/baris | Bukti | Dampak | Status`.
Tinggi: KRITIS / TINGGI / SEDANG / RENDAH / DATA / INFO.
Tutup dengan: apa yang sudah diuji, apa yang belum, dan daftar perbaikan yang diusulkan.
Simpan ke `AUDIT-LIVE-535.md` + Agent Drive.

**FOKUS SESI INI:** (isi sendiri, mis. "semua modul" / "modul Peta & Alamat" / "tab Muat")

---

## Kenapa audit sebelumnya bisa melewatkan hal-hal itu

| Temuan | Kenapa lolos | Pemeriksaan yang menangkapnya |
|---|---|---|
| `peta_normAlamat_` tak ada | Dipanggil di dalam `try/catch` → gagal diam-diam, uji endpoint tetap hijau | **A3** pindai nama fungsi tanpa definisi |
| `adminTrackingJaga_` tanpa tombol | Audit hanya arah "klien → server", tidak arah sebaliknya | **A2** endpoint tanpa pemanggil klien |
| Pil jadwal tak hilang | Uji hanya memeriksa respons server, tidak siklus hidup nilai + tampilan modul lain | **D1–D4** state yatim & lintas-modul |
| Cache payload bentuk lama setelah deploy | Kunci cache tidak memuat versi build | **C** invalidasi cache saat deploy |
| Klop dihitung dua kali | Tidak ada pemeriksaan "dua sumber untuk hal yang sama" | **E2** |
