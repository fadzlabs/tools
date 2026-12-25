# ANALISA.md — Audit Webapp Cargo Tally & Warehouse OS

Tanggal uji: 2026-12-24 · Build UI: `F79-20261222-256-MODE_PADAT` · Backend live saat uji: `F79-20261222-253-MODE_LOKAL` (repo belum di-deploy, sesuai arahan)

## Cara pengujian

| Alat | Keterangan |
|---|---|
| Server statis lokal | `index.html` disajikan di `http://localhost:8899` (port 8899) |
| Chrome headless + CDP | Emulasi Android 412×900 (dan 320/360 px), user-agent Pixel 7, touch aktif |
| Uji API langsung | POST ke URL `/exec` Apps Script (login, validasi, hak akses) |
| Uji jaringan lambat | Emulasi Slow 4G: 1,6 Mbps / 150 ms RTT |

Skema status:
- **TERBUKTI** = sudah diukur/dijalankan, ada angka + file/baris.
- **DUGAAN** = dari baca kode, belum dijalankan.

Semua pengujian bersifat **baca saja** (login, buka tab, ukur). Tidak ada data yang diubah, ditambah, atau dihapus.

---

## Tabel temuan (urut dari yang paling penting)

| No | Kategori | Masalah | File | Status | Dampak | Solusi | Risiko |
|---|---|---|---|---|---|---|---|
| 1 | Kecepatan | `index.html` 1.114.536 byte (1,11 MB) satu file; JS inline 870 KB + CSS 141 KB. Di Slow 4G layar login baru siap **5.759 ms** (DCL 5.662 ms); di lokal 295 ms | `index.html` (blok `<script>` di baris 7, 1708, 4070, 12686, 25089) | TERBUKTI | Tinggi — semua user HP ikut kena setiap buka app (tidak ada cache karena HTML selalu diunduh ulang) | Pisah JS jadi beberapa file `.html` yang di-include, atau minimal buang blok duplikat; jangan ubah isi logika | Sedang (perlu deploy penuh + uji tetangga) |
| 2 | Kecepatan | `getInitialData` butuh **6.614–8.446 ms** dan mengirim **874 KB** per muat. Rincian: activities 231 KB, masterMarkDetails 211 KB, tracking 134 KB, master 123 KB | `Code.js:595` | TERBUKTI | Tinggi — layar kosong/sinkron lama setelah login; di HP lambat bisa 15× lebih lama lagi | Kurangi payload (mis. `activities` dipotong + fields yang tak dipakai dibuang), atau cache per-tanggal | Sedang (bisa memotong data yang dipakai tab lain) |
| 3 | Keamanan | Kunci login **global**: 10× salah PIN dari siapa pun → semua user terkunci 5 menit (`CARGO_LOGIN_LOCK_KEY` di Script Cache, `MAX_FAILS=10`, `LOCK_SECS=300`) | `Code.js:434-461`, `Code.js:120-122` | TERBUKTI | Sedang — orang luar bisa sengaja bikin tim tidak bisa login | Batasi kunci per perangkat/PIN (tambah kunci ber-basis hash PIN) | Sedang (menyentuh alur login) |
| 4 | Kecepatan | Setiap kali masuk tab Peta, `peta_getPlan` dipanggil ulang walau baru dimuat (1.560–1.815 ms); `peta_getTujuan` 3.767 ms / 127 KB saat pertama buka | `index.html:11465-11477` | **SELESAI — commit `2a878f9`** | Sedang — peta terasa lambat tiap pindah tab (budget kuota Google tidak naik, jadi ini murni waktu tunggu) | Simpan hasil `peta_getPlan` di memori per tanggal + TTL 60 detik | Kecil |
| 5 | UI/UX | Tombol `#peta-modal-rencana` **tidak bisa ditutup** dengan klik latar gelap maupun tombol Esc — hanya tombol ✕ | `index.html:7286-7293` | **SELESAI — commit `4dcf197`** | Sedang — kebiasaan HP (ketuk luar / back untuk menutup) tidak jalan, user merasa nyangkut | Tambah handler klik backdrop + Esc di modal rencana | Kecil |
| 6 | UI/UX | Tombol FAB AI (`#aiFabBtn` 48×48 di x=350,y=728) **menimpa** kartu aktivitas dashboard (teks "Ketuk rincian ›" tertutup) | `index.html:1481`, skrip baru sebelum `</body>` | **SELESAI — commit `31acef2`** | Kecil — satu baris teks tertutup, tidak menghalangi klik kartu | Naikkan `padding-bottom` daftar aktivitas, atau geser FAB saat bar bawah tampil | Sangat kecil |
| 7 | UI/UX | Target sentuh tombol header **36×38 px** (sync, kas, logout, tutup filter) — di bawah standar 44 px | `index.html:25013-25026` | **SELESAI — commit `31acef2`** | Kecil–sedang — mudah salah tekan di HP | Naikkan `min-height`/`min-width` jadi 44 px pada media query HP | Kecil |
| 8 | Bug | `favicon.ico` 404 → 1 error di console setiap kali app dibuka (`Failed to load resource: 404 .../favicon.ico`), karena tidak ada `<link rel="icon">` | `index.html` baris 7 (`<head>`) | **SELESAI — commit `7a0e862`** | Sangat kecil — rasa kurang rapi, tab browser tanpa ikon | Tambah `<link rel="icon" href="data:image/svg+xml,...">` | Nol |
| 9 | Keamanan | Token sesi = HMAC(PIN, secret) yang **tidak pernah kedaluwarsa** (tidak ada waktu/salt sesi); disimpan di `localStorage`. Ganti PIN = token lama mati | `Code.js:499-504`, `Code.js:420-432` | TERBUKTI (dari kode) | Sedang — token yang bocor berlaku selamanya sampai PIN diganti | Tambah masa berlaku/tanggal sesi di token (perlu ubah format) | Tinggi (semua sesi terdampak, harus di-deploy serentak) |
| 10 | UI/UX | Chip alamat gudang yang panjang ("Gudang: WJ4R+C23, Teluknaga…") **merusak baris chip**: tinggi baris jadi beda-beda dan chip kuota turun ke baris berikutnya | `index.html:3786-3826` (komponen `peta-head`) | TERBUKTI (screenshot) | Kecil–sedang — header peta makan 2 baris ekstra, peta jadi pendek (±189 px) | Batasi `max-width` chip alamat + ellipsis, atau tampilkan hanya nama gudang | Kecil |
| 11 | Pemeliharaan | **9 fungsi terdefinisi dua kali** di `index.html`: `fallback`, `cariArmada`, `setMapBadge`, `setMapDirty`, `scheduleMapAutoSave`, `mapAutoSaveNow`, `renderWarehouseMap`, `initMobileFloorplanInteractions`, `quickOutFromMap`. Definisi terakhir yang menang; salah satunya pernah berbeda isi (`setMapBadge` "Menyimpan…" vs "Menyimpan...") | `index.html` baris 4755/11186/23561, 8490/11291, 13038/25092, 13081/25135, 13112/25166, 13120/25182, 18671/25626, 18672/25773, 18768/25997 | TERBUKTI | Kecil sekarang, **besar saat edit** — orang bisa mengubah definisi yang tidak terpakai dan mengira sudah berubah | Hapus definisi lama setelah pastikan yang dipakai, satu per satu | Sedang (kalau salah hapus, fungsi hilang) |
| 12 | Info | Badge build menampilkan **"v256!"** karena UI v256 vs backend live v253 — bukan bug, akan hilang setelah `clasp push` | `index.html` `updateCargoBuildBadge` | TERBUKTI | Nol | Tidak perlu tindakan di repo; cukup deploy | Nol |
| 13 | Kecepatan | Data sheet dibaca berulang: `getInitialData` memanggil 12 pembaca (master, activities, tracking, floorplan, dimensi, POD, summary, customers, petty cash…). `CacheService` ada tapi hanya dipakai untuk token & counter | `Code.js:595-720` | DUGAAN (belum diukur per fungsi) | Sedang — kemungkinan penyebab no. 2 | Ukur per fungsi dulu sebelum optimasi | Sedang |
| 14 | UI/UX | Tinggi peta tidak proporsional antar HP: dipatok `max-height: 190px` sehingga peta hanya 25% (HP kecil) sampai 20% (HP besar) layar | `index.html:25025` | **SELESAI — commit `e64cf2a`** | Kecil–sedang — peta terasa sempit & beda rasa antar device | `height: clamp(160px, 26vh, 300px)` + `max-height: none` | Kecil |
| 15 | Keamanan/UX | "Izin mikrofon ditolak" muncul otomatis saat panel Bantuan dibuka (app langsung minta izin mikrofon tanpa user menekan tombol) | `index.html` `startAiVoice`, pemanggil saat `openAiPanel` | TERBUKTI di headless (permission ditolak → pesan tampil tanpa aksi user) | Kecil — di HP asli akan muncul popup izin mendadak, terasa memaksa | Jadikan izin mikrofon hanya setelah user menekan tombol Bicara | Kecil |
| 16 | UI/UX | Di layar 320 px label bawah jadi pendek: "Dashb…", "Summ…" | `index.html:25023-25028` | **SELESAI — commit `e64cf2a`** | Kecil — hanya HP tua ≤320 px | Perkecil font label nav pada `max-width:340px` | Kecil |

---

## Papan status temuan

| No | Kategori | Status |
|---|---|---|
| 1 | Kecepatan (ukuran HTML 1,11 MB) | BELUM |
| 2 | Kecepatan (getInitialData 6–8 dtk / 874 KB) | SELESAI `28b9134` + `53e7803` + `17502f1`: dataRevision beres, payload di-cache per revisi (CacheService), plus salinan Drive → muat pertama dingin 8,3-9,1 dtk jadi 5,2 dtk, selanjutnya 2,7 dtk. Detail lama: `28b9134` — `dataRevision` dulu selalu kosong (`ss.getLastUpdated()` tidak ada), jadi jalur "tidak berubah" tak pernah jalan. Kini pakai DriveApp → sinkron ulang tanpa perubahan ±2,2 dtk ("Data sudah terbaru"), deploy @225. Sisa: potong payload muat-pertama |
| 3 | Keamanan (kunci login global) | **DI-SKIP** atas permintaan |
| 4 | Kecepatan (peta_getPlan berulang) | SELESAI `2a878f9` |
| 5 | UI/UX (modal Rencana tak bisa ditutup Esc) | SELESAI `4dcf197` |
| 6 | UI/UX (FAB menimpa kartu) | SELESAI sebagian `31acef2` |
| 7 | UI/UX (target sentuh 36×38) | SELESAI `31acef2` |
| 8 | Bug (favicon 404) | SELESAI `7a0e862` |
| 9 | Keamanan (token tanpa kedaluwarsa) | **DI-SKIP** atas permintaan |
| 10 | UI/UX (chip alamat gudang panjang) | SELESAI `e3d4aa8` (header peta jadi 1 baris, 117→77 px) |
| 11 | Pemeliharaan (9 fungsi ganda) | SELESAI `269f075` + periksa ulang: 4 fungsi mati dihapus; 5 "ganda" sisanya ternyata fungsi lokal di dalam fungsi berbeda (bukan bentrok) — tidak perlu diubah |
| 12 | Info (badge v256!) | Bukan masalah — hilang setelah deploy |
| 13 | Kecepatan (sheet dibaca berulang di server) | SELESAI `53e7803` — profil waktu: master 1,27 dtk + activities 1,27 dtk dari total 3,8 dtk. Payload utuh kini di-cache per revisi (CacheService, potong 60 KB, TTL 6 jam) → revisi sama ±2,5 dtk, deploy @227 |
| 14 | UI/UX (tinggi peta tidak proporsional) | SELESAI `e64cf2a` |
| 15 | UX (izin mikrofon diminta otomatis) | SELESAI `ab23e8d` |
| 16 | UI/UX (label nav terpotong di 320 px) | SELESAI `e64cf2a` |
| 17 | UI/UX (scrollbar chip SIN menutupi) | SELESAI `4f24c1b` |
| 18 | Bug (TN manual hilang saat refresh) | SELESAI `4f24c1b` |
| 19 | UI/UX (format tanggal beda-beda) | SELESAI `4f24c1b` |
| 20 | Fitur (laporan per client) | SELESAI `8d62916` |
| 21 | UI/UX (form boros ruang, tidak 1 baris) | SELESAI `93d51e6` |

## Log perbaikan

### No. 8 — favicon 404 (SELESAI, commit `7a0e862`)
- Ubah: 1 baris `<link rel="icon" type="image/svg+xml" href="data:image/svg+xml,...">` di `index.html:7`. Ikon SVG inline (kotak biru tua + kubus putih), tanpa file baru, tanpa request tambahan.
- Tes: dibuka di Chrome headless — error console **0** (sebelumnya 1), `link[rel=icon]` ada dan SVG bisa dirender (150×150), login admin OK, 6 tab (Dashboard/Bongkar/Muat/Denah/Summary/Peta) tetap pindah normal.
- Sisa: 0 error di console selama seluruh sesi uji.

### No. 5 — panel Rencana Kirim tidak bisa ditutup dengan Esc (SELESAI, commit `4dcf197`)
- Ubah: `index.html:7286-7293` (6 baris) — listener Escape yang sudah ada untuk `.peta-sheet` diperluas: setelah sheet tertutup, Escape berikutnya menutup modal Rencana. Ditambah satu listener klik latar pada overlay Rencana.
- Tes: buka tab Peta → buka Rencana Kirim → **ESC** = panel tertutup, view tetap di Peta, marker peta tetap 3; buka lagi → tombol ✕ tetap berfungsi; ESC saat tidak ada modal = tidak error; seluruh 6 tab tetap normal (0 error console).
- Catatan: modal Rencana penuh layar sehingga area "latar" memang tidak terlihat di HP — jadi praktisnya yang berguna adalah **Escape** (di HP: tombol back browser/gesture belum ikut menutup, itu perilaku bawaan halaman web).

### No. 4 — peta_getPlan dipanggil ulang tiap masuk tab Peta (SELESAI, commit `2a878f9`)
- Ubah: `index.html:11465-11477` — tambah cache memori `RENCANA_CACHE` (per tanggal, TTL 60 detik) di `rencanaMuatTersimpan`. Kalau tanggal sama & belum 60 detik, data cache dipakai (0 request). Cache dihapus saat Simpan Rencana berhasil (`rencanaCacheLupakan()`), dan tanggal berbeda otomatis ambil lagi dari server.
- Tes (Chrome headless, ukur panggilan `fetch`):
  - Masuk tab Peta pertama: `peta_getPlan`, `peta_getTujuan`, `peta_syncInfo` (sama seperti sebelumnya).
  - Keluar–masuk tab Peta ke-2 dan ke-3: **0 panggilan** (sebelumnya 1 `peta_getPlan` tiap kali).
  - Buka panel Rencana Kirim: tampil normal (kandidat, trip), tanpa error.
  - Ganti tanggal ke 26/12: `peta_getPlan` dipanggil lagi (benar, tanggal beda).
  - Kembali ke 25/12: **tidak** memanggil `peta_getPlan` (pakai cache, benar).
  - 6 tab tetap normal, 0 error console.
- Yang tidak berubah: perilaku `peta_getTujuan`, `peta_syncInfo`, `peta_getRoute` (tetap seperti sebelumnya).

### No. 6 — FAB Bantuan menimpa kartu (SELESAI, commit `31acef2`)
- Ubah: CSS `.ai-fab-btn.ai-fab-hidden` (`index.html:1481`) + skrip kecil sebelum `</body>` — FAB turun & transparan saat halaman digulir ke bawah (>120 px), muncul lagi saat digulir ke atas atau kembali ke atas.
- Tes: gulir ke 500 px → FAB `opacity 0` & tidak bisa diklik; gulir ke atas → muncul lagi (`opacity 1`); klik FAB → panel Bantuan terbuka normal; 0 error console.
- Sisa yang belum hilang: pada posisi **paling atas** halaman (sebelum digulir) FAB masih bisa menutupi satu elemen di kanan (mis. tombol "Lihat Semua"). Solusi tuntas butuh penataan ulang tata letak — belum dikerjakan.

### No. 7 — target sentuh tombol topbar 36×38 → 44×44 (SELESAI, commit `31acef2`)
- Ubah: `index.html:25013-25026` — `.topbar-actions .btn` min-height 44px (semua HP), min-width 44px hanya pada **lebar ≥340 px**.
- Tes: lebar 340/360/412/600 → tombol 44×44, topbar tinggi 57px (sebelumnya 51px), nama brand tidak pecah, tidak ada scroll horizontal. Lebar 320/339 → tetap 36×44 (nama "Cargo Tally" tidak jadi 2 baris).
- Catatan: di 320 px label bawah sudah terpotong ("Dashb…", "Summ…") — itu kondisi lama, bukan akibat perubahan ini. Catat sebagai temuan baru (No. 16).
- Semua 6 tab + login tetap normal, 0 error console.

### No. 14 — tinggi peta proporsional (SELESAI, commit `e64cf2a`)
- Ubah: `index.html:25025` — `#peta-root .peta-map-wrap`: `height: 21vh; min-height:160px; max-height:190px` → `height: clamp(160px, 26vh, 300px); max-height: none`.
- Tes (persen tinggi peta dibanding tinggi layar): 360×640 = 26% (dulu 25%) · 390×844 = 26% (dulu 21%) · 412×900 = 26% (dulu 21%) · 430×932 = 26% (dulu 20%) · tablet 768×1024 = 29% (dulu 29%).
- Tidak ada scroll halaman baru pada 390/412/430 (halaman tetap 1 layar); di 360×640 halaman sudah sejak awal perlu scroll (dulu 724 px → sekarang 730 px, selisih 6 px).

### No. 16 — label navigasi bawah tidak terpotong di layar kecil (SELESAI, commit `e64cf2a`)
- Ubah: `index.html:25023-25028` — `@media (max-width:340px)`: `body .nav-btn` font-size 8.5px + padding 0, `.bottom-nav` padding 1px.
- Tes 320 px: Dashboard / Bongkar / Muat / Denah / Summary / Peta → **semua terbaca penuh** (sebelumnya Dashboard & Summary jadi "Dashb…", "Summ…").

### No. 15 — izin mikrofon tidak diminta otomatis (SELESAI, commit `ab23e8d`)
- Ubah: `autoStartAiVoiceIfAllowed()` — mikrofon hanya auto-start kalau `navigator.permissions` sudah `granted`.
- Tes: izin belum diberikan → tidak ada permintaan izin otomatis, 0 error; tombol Bicara tetap berfungsi.

### No. 10 — header Peta jadi 1 baris (SELESAI, commit `e3d4aa8`)
- Ubah: `#peta-root #peta-origin-chip{max-width:96px}` + `.peta-counter-num{display:none}` (angka kuota pindah ke tooltip).
- Tes 390×844: tinggi header peta **117 → 77 px**; peta tidak meluber; 6 tab normal, 0 error.

### No. 11 — fungsi ganda mati dihapus (SEBAGIAN, commit `269f075`)
- Dihapus: `setMapBadge`, `setMapDirty`, `scheduleMapAutoSave`, `mapAutoSaveNow` (159 baris; semuanya tertimpa definisi terakhir).
- Sisa duplikat yang belum dihapus: `fallback`, `cariArmada`, `renderWarehouseMap`, `initMobileFloorplanInteractions`, `quickOutFromMap` (perlu cek isi satu per satu).

### No. 17 & 18 — chip SIN & TN manual (SELESAI, commit `4f24c1b`)
- Scrollbar horizontal chip SIN di tab Bongkar disembunyikan (`scrollbar-width:none`, `::-webkit-scrollbar{display:none}`) — chip tetap bisa digeser.
- TN manual disimpan ke `localStorage` key `CARGO_SIN_TN_OVERRIDE_V1` lewat `persistSinTnOverride()`; dipulihkan saat boot; ikut daftar key yang dibersihkan saat logout.
- Tes: isi TN → reload → TN & pill tetap ada; logout membersihkan key.

### No. 19 — semua tanggal seragam dd/mm/yyyy (SELESAI, commit `4f24c1b`)
- Akar masalah: input tanggal asli mengikuti bahasa browser (en-US = MM/DD/YYYY) + beberapa teks memakai ISO `YYYY-MM-DD`.
- Ubah: (a) 9 `<input type="date">` dibungkus `.tgl-id-wrap` dengan label dd/mm/yyyy sendiri (input asli disembunyikan teksnya, kalender tetap native); (b) `fmtDateShort` → tahun 4 digit; (c) `rencanaTanggalTampil` & `fmtTsShort` pakai `/` + tahun 4 digit; (d) teks "Sesi Kirim Hari Ini (…)" dan "Terakhir sinkron: …" ikut diformat.
- Tes (412×900): tidak ada lagi `YYYY-MM-DD`/`dd-mm-yyyy` di teks 6 tab (dashboard 6, bongkar 2, muat 3, summary 16, peta 1, rencana 3 semuanya dd/mm/yyyy); 0 error console.

### No. 20 — laporan bisa disalin per client (SELESAI, commit `8d62916`)
- Ubah: baris chip client di modal Laporan (`#repClientChips`). Isinya **hanya client yang ada di laporan itu**; "Semua Client" = laporan global seperti sebelumnya.
- Satu klik chip client = laporan client itu langsung tersalin (chip aktif bertanda ✓). Tombol "Salin Laporan" tetap untuk laporan global.
- Tes: 12 chip muncul sesuai data laporan; klik HWC → tersalin `*REKAP BONGKAR* … Client: HWC …`; klik "Semua Client" → tidak menyalin, pratinjau balik global; tombol Salin global tetap jalan; 0 error.

### No. 21 — form padat 1 baris (SELESAI, commit `93d51e6`)
- Ubah: `@media (max-width:640px)` — `#view-bongkar .grid-2`, `#view-muat .grid-2` jadi 2 kolom; `#modalQuickReport .grid-3` jadi 1 baris (Client | SIN | Status).
- Tes 412 px: Tanggal + Batch IN satu baris (`top` sama, tinggi 56 px); Filter SIN + Cari satu baris; 3 filter laporan satu baris. 360 px: tidak meluber (kanan 330 < 360). 0 error.

### Koreksi No. 1 — ukuran HTML di produksi
- Diukur ulang ke URL `/exec` produksi: HTML dikirim **Content-Encoding: gzip**, ukuran unduh **227.570 byte** (setelah dekompresi 1,2 MB), TTFB 1,83 dtk.
- Artinya angka 5,7 dtk (Slow 4G) pada tabel berasal dari server statis lokal tanpa gzip → **dampak No. 1 jauh lebih kecil dari perkiraan**. Prioritas turun.

### No. 22 — laporan: chip client ikut di Update/Sesi + filter dirapikan + pratinjau tanpa gulir ganda (SELESAI, commit `37af6bb`, `0d81964`, `7280f2d`)
- Chip client sekarang dipakai di **kedua** mode laporan (Update/Sesi dan Filter & Rekap); daftar chip hanya client yang ada di data laporan itu, chip aktif bertanda ✓, sekali klik langsung menyalin laporan client itu (test: klik HWC → `*REKAP BONGKAR* … Client: HWC …`).
- Dropdown Client di Filter & Rekap dihapus (diganti chip) → tinggal SIN + Status satu baris.
- Kotak pratinjau tidak lagi punya gulir sendiri (`max-height: 320px; overflow-y: auto` dibuang) — modal yang menggulir.
- Rekap Muat hanya memuat yang sudah dikirim (`outQty > 0`, sebelumnya ikut stok belum kirim); pilihan SIN ikut data; `(Sisa 0 Koli)` hanya tampil kalau memang ada sisa.
- Uji: Semantic 412 px — 0 error, semua tab normal.

### No. 23 — pencarian mark menempel saat digulir (SELESAI, commit `7280f2d`, `6866ddb`)
- `html, body { overflow-x: hidden; overflow-x: clip }` (baris ~519) — `hidden` membuat `position: sticky` mati; `clip` tidak.
- Tab Muat: baris Filter SIN + Cari Mark dipindah keluar dari kartu (ke atas `#outCardList`) dan diberi kelas `.muat-sticky-filters` (sticky, top 51px di HP); baris chip Stok/Siap Kirim/Antrean/Re-Del ikut masuk kotak sticky.
- Tab Bongkar: kotak `.tally-sticky-filters` (cari + chip status) sudah menempel sejak awal, sekarang benar-benar bekerja setelah perbaikan `overflow-x`.
- Saat mengetik di kolom cari, daftar digulir ke bawah baris sticky (skrip kecil sebelum `</body>`) → hasil tidak lagi terpotong.
- Judul `Filter SIN` / `Cari Mark / TN` di kotak sticky Muat dihapus (placeholder sudah menjelaskan) dan `top` sticky dinaikkan 51 → **57 px** = tinggi topbar sebenarnya, jadi tidak kepotong lagi (uji: input top 60 px ≥ topbar bawah 57 px).
- Uji (412 px): gulir 1200 px → kolom cari tetap terlihat (Bongkar top 55, Muat top 51–156 termasuk chip); ketik `C99` → `scrollY` turun otomatis, `listTop` 4 px di bawah baris sticky (tidak tertutup), 19 kartu tampil, 0 error.

### Cara verifikasi manual (HP)
1. Buka app → tab browser sekarang menampilkan ikon kubus (sebelumnya kosong).
2. Cek console (kalau bisa): tidak ada lagi `favicon.ico 404`.
3. Pastikan login dan semua tab tetap jalan seperti biasa.

---

## Yang sudah jalan dan aman (hasil uji — jangan sampai rusak)

| Fitur | Hasil |
|---|---|
| Login PIN benar (admin & client) | OK — dashboard tampil, data terisi |
| Login PIN kosong | Menampilkan "PIN wajib diisi." |
| Login PIN salah | Menampilkan "PIN tidak dikenal atau akun nonaktif." |
| Klik tombol login 2× cepat | Tombol langsung `disabled` — tidak dobel kirim |
| Token kosong / token palsu ke API | Ditolak: `AUTH_REQUIRED` |
| Client buka menu admin | Ditolak `FORBIDDEN` (server) + menu admin/bongkar/muat/peta disembunyikan di UI |
| Client lihat data | Payload dipangkas per client (`summary`, `customers`, `pettyCash` dikosongkan) — tidak bocor |
| Pindah tab cepat 72× (spam `switchTab`) | Tidak ada error / tidak crash |
| 6 tab (Dashboard, Bongkar, Muat, Denah, Summary, Peta) | Semua tampil, tidak ada error JS |
| Overflow horizontal di 320/360/412 px | Tidak ada scroll horizontal di halaman (chips SIN memang bisa digeser, sengaja) |
| Validasi tanggal `peta_getPlan` | Pesan jelas: "Tanggal rencana tidak valid (format YYYY-MM-DD)…" |
| Panel Rencana Kirim terbuka | OK, modal tampil penuh |
| Idempotensi simpan (klik ganda) | Ada `requestId` + cek duplikat di server (`Code.js:3327`) |
| Aksesibilitas tombol peta | 89 tombol, semua punya `aria-label`/`title` |
| Error JS di console | Hanya `favicon.ico` 404 — tidak ada exception |

## Yang belum bisa saya uji otomatis (harus manual di HP asli)

1. Simpan bongkar/muat (IN/OUT) ke sheet — sengaja tidak dijalankan agar data produksi tidak berubah.
2. Upload foto POD ke Google Drive (butuh kamera + izin).
3. Simpan denah (drag & drop) — ini menulis posisi ke sheet.
4. Hitung rute Google & simpan rencana — memakai kuota Google harian (900/hari).
5. Perilaku izin mikrofon & suara di HP asli.
6. Tampilan saat offline / sinyal putus di tengah simpan.
7. Mode gelap / font sistem HP berbeda.

## Rekomendasi urutan perbaikan

1. ~~**No. 8** (favicon)~~ — selesai.
2. ~~**No. 5** (tutup modal dengan Esc)~~ — selesai.
3. ~~**No. 4** (cache `peta_getPlan`)~~ — selesai.
4. ~~**No. 6** (FAB) & **No. 7** (target sentuh)~~ — selesai.
2. **No. 5** (tutup modal dengan backdrop/Esc) dan **No. 4** (cache `peta_getPlan`) — kecil, cepat, terasa.
3. **No. 1** (ukuran HTML) → dampak terbesar untuk HP, tapi perlu uji deploy penuh.
4. **No. 3** (kunci login global) — keamanan, tapi menyentuh alur login jadi harus hati-hati.

---

*Skrip uji tersimpan di `.freepi/t*.js` dan screenshot di `.freepi/screenshots/`. Server lokal masih jalan di port 8899.*
