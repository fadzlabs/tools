# ANALISA PENUH — KODE LIVE (build F79-20261225-533)

Tanggal analisa: 2027-01-01
Sumber: hasil `clasp pull` dari script `1ZnheknLZdm7OM8opyRE9v6icbtFBezf-HuCt7NZZk35DxaKaXtit-Vsr`
Salinan kerja: `.freepi/audit-live/Code.js` (13.980 baris) + `.freepi/audit-live/index.html` (33.113 baris)
Live = HEAD `56dcf8f` (tidak ada beda, kecuali 2 perbaikan lokal yang belum di-deploy).

Metode: 8 audit paralel (4 server, 4 klien) + verifikasi ulang manual baris per baris untuk semua temuan BERAT.

Status: **TERBUKTI** = saya baca sendiri di kode live · **DUGAAN** = mekanisme masuk akal, butuh uji jalan

---

## A. BERAT (perbaiki lebih dulu)

| No | Temuan | Lokasi | Status |
|---|---|---|---|
| A-1 | **Role `client` menerima seluruh Address Book, kontak & dispatch.** Di `peta_getTujuan`, filter lingkup client hanya menyaring `destinations`; `addressBook`, `contacts`, `dispatches` dikirim utuh ke semua client | `Code.js:11312-11484` (filter 11454-11465, return 11471-11484) | TERBUKTI |
| A-2 | **Request_Log `PENDING_*` dianggap selesai.** `reqLogMulai_` menulis PENDING sebelum validasi; cek duplikat hanya melihat kolom 1 (tanpa status). Percobaan yang gagal menyisakan PENDING → retry dengan requestId sama dibalas `{success:true, duplicate:true, savedCount:0}` padahal tidak ada yang tersimpan | `Code.js:2281-2290`, cek duplikat 3671 / 4286 / 4548 / 4875 / 5084 / 5920 / 6016 | TERBUKTI |
| A-3 | **`syncFloorplanItems` selalu AUTH_REQUIRED.** Klien mengirim 2 argumen, server minta 3 `(items, deviceInfo, token)` → `token = undefined` → autosave denah selalu gagal | `index.html:28253` vs `Code.js:5235` | TERBUKTI |
| A-4 | **Re-Del mode ARM tanpa batas qty & lolos validasi stok.** Tidak ada perbandingan qty Re-Del dengan `parent.actualPackages`; item `mode === 'ARM'` di-`return` sebelum cek stok → baris PENYEIMBANG tidak dihitung sebagai stok masuk → stok mark bisa minus | `Code.js:3775-3799`, `3829-3834` | TERBUKTI |
| A-5 | **`peta_clientPilihAlamat` memanggil fungsi yang tidak ada.** `peta_normalAlamat(...)` (tanpa garis bawah) → `ReferenceError` terjadi SETELAH baris sheet diubah → client melihat "gagal" padahal tersimpan | `Code.js:12846` (definisi ada: `peta_normalAlamat_` 12234) | TERBUKTI |
| A-6 | **ROUTE_PLAN besar dihapus tanpa peringatan.** `peta_storeWrite_` membuang semua baris bertipe sama lalu `return` untuk record >48k → rencana/rute tanggal itu hilang, pemanggil tetap menerima sukses | `Code.js:10660-10673`, dipanggil `13582-13583` | TERBUKTI |
| A-7 | **`peta_savePlan` baca-tulis di luar lock.** `peta_readRoutePlanMap_()` dipanggil sebelum `waitLock(15000)` → simpan bersamaan antar admin saling menimpa | `Code.js:13507` vs `13551` | TERBUKTI |
| A-8 | **Kuota geocode bocor.** Maks 3 variasi alamat = 3 slot diambil, refund hanya 1; jalur `invalid` dan `OVER_QUERY_LIMIT` tanpa refund | `Code.js:11035`, `11047-11054`, `11070`, `11088-11091` | TERBUKTI |
| A-9 | **Halaman Alamat client: state closure `A`.** (a) callback async membaca `A.cur` yang bisa sudah berganti marking / null → alamat-PIC tersimpan ke marking yang salah atau dilaporkan gagal; (b) `A.items/A.loaded` tidak pernah di-reset saat logout → client berikutnya di tab yang sama melihat data client sebelumnya; (c) sekaligus data tidak pernah disegarkan sepanjang sesi | `index.html:32980-32990`, `33050-33056`, `32293`, `33085-33093`, logout `~31000` | TERBUKTI |
| A-10 | **`CARGO_PETA_CACHE_V1` tanpa namespace.** Cache seluruh data Peta di localStorage memakai satu kunci global dan tidak dihapus saat logout | `index.html:4512`, `4929`, daftar hapus logout `31060-31066` | TERBUKTI |
| A-11 | **`toggleDoStatus_` tanpa cek batas baris** (`rowNumber` bisa 1 → menimpa header, atau di luar data) | `Code.js:5315-5348` | TERBUKTI — **sudah saya perbaiki lokal, belum deploy** |
| A-12 | **Foto POD:** dibagikan `ANYONE_WITH_LINK` permanen (tidak dicabut saat void); idempotensi `requestId` mengembalikan foto baris lain yang sudah `[VOID]`; file Drive yatim bila `appendRow` gagal | `Code.js:5797`, `5762-5776`, `5793-5813` | TERBUKTI |

## B. SEDANG

| No | Temuan | Lokasi | Status |
|---|---|---|---|
| B-1 | Invalidasi cache klop salah kunci: `peta_lupakanCacheKlop_` hanya `remove('PETA_KLOP_SET_V1')`, padahal Peta/Alamat/Hitung-Ulang memakai `PETA_STOK_KLOP_SET_V2` (TTL 600 dtk) | `Code.js:10318`, `10715`, `11436`, `12378`, `13654` | TERBUKTI |
| B-2 | `peta_saringDispatchKadaluarsa_` hitung klop set tanpa syarat (`adaUrgent` jadi variabel mati) → 2× beban terberat tiap buka tab Peta | `Code.js:10763-10771` | TERBUKTI — **sudah saya perbaiki lokal** |
| B-3 | `peta_storeWrite_` menulis ulang SELURUH sheet `Peta_Data` tiap penyimpanan (biaya tumbuh terus) | `Code.js:10645-10693` | TERBUKTI |
| B-4 | `peta_clientSaveKirim`: log riwayat mencatat nilai BARU sebagai "Sebelumnya" (baca ulang setelah menulis) | `Code.js:12572-12578` | TERBUKTI |
| B-5 | Teks bebas client ditulis ke sheet tanpa `escapeSheetText_` → formula injection (`=`, `+`, `-`, `@`) | `Code.js:12157`, `12163`, `12186`, `12714-12723` | TERBUKTI |
| B-6 | CSV formula injection di `peta_clientAlamatLogCsv` (`escCsv` hanya meng-quote) | `Code.js:12796-12804` | TERBUKTI |
| B-7 | Token sesi deterministik tanpa masa berlaku (`hmacHex_(pin, secret)`); cache `USERS_AUTH_MAP_V1` 60 dtk tidak dihapus saat sheet Users diubah | `Code.js:425-444`, `541` | TERBUKTI |
| B-8 | Lock login global (10 PIN salah mengunci semua orang, termasuk admin) | `Code.js:479-508` | TERBUKTI |
| B-9 | `markActivityLostQty` satu-satunya penulis tanpa `verifyActivityExpected_` | `Code.js:5901`, klien `26700` | TERBUKTI |
| B-10 | Tag sistem bisa disuntik lewat remark bebas (`[VOID]`, `[GAGAL:ARM]`, `[HILANG-IN:n]`, `[PENYEIMBANG:#n]`) | `Code.js:4021`, `4365-4373` | TERBUKTI |
| B-11 | qty 0 lolos: `editActivityRow` menerima `qtyBaru = 0`; batch menulis item qty 0 asal ada remark | `Code.js:4313-4317`, `3945-3947` | TERBUKTI |
| B-12 | Audit ditulis setelah `reqLogSelesai_` → retry kena duplicate, entri audit hilang permanen | `Code.js:4143` vs `4149`, dst. | TERBUKTI |
| B-13 | `savePettyCash`: idempotensi ditulis sesudah mutasi; validasi tanggal hanya di jalur tambah; nominal negatif lolos bila pasangan lainnya > 0 | `Code.js:6304`, `6355-6368`, `6229-6239` | TERBUKTI |
| B-14 | `deletePodPhoto` tanpa audit & sukses palsu (nilai balik void diabaikan) | `Code.js:5861-5890` | TERBUKTI |
| B-15 | `getAuditLog`: batas scan 5.000 baris senyap (tanpa flag truncated), tanggal tanpa validasi format | `Code.js:6418-6440` | TERBUKTI |
| B-16 | `setPodStatusBatch`: `slice(0, 50)` membuang sisa tanpa memberi tahu; baca blok `minR..maxR` bisa raksasa | `Code.js:5406`, `5452-5458` | TERBUKTI |
| B-17 | `peta_recalcHarian` menelan kegagalan lock lalu tetap menulis; `peta_takeGeocodeSlot_`/`peta_takeRouteSlot_` `waitLock` di luar try → error mentah ke user | `Code.js:13649`, `10562-10564`, `11525` | TERBUKTI |
| B-18 | Klien: `applyTallyResort` me-render ulang daftar saat `IS_SAVING` → tombol `+1` aktif kembali dan ketukan hilang ditelan handler sukses | `index.html:22127`, `15643-15693`, `23119-23126` | TERBUKTI |
| B-19 | `getStableSaveRequestId` tanpa `tn`/`sinTnMap` → koreksi No. Container setelah retry tidak pernah tersimpan (dibalas duplicate) | `index.html:27265-27276`, `23066`, `24100` | TERBUKTI |
| B-20 | `setDirectCount` menghapus seluruh jejak `steps` (riwayat "Jejak" & trail ke sheet hilang) | `index.html:22813-22844` | TERBUKTI |
| B-21 | `updateHideKlopChip` hanya dipanggil dari `renderTallyList` → chip "Sembunyi (n)" basi setelah `+1`/ketik langsung | `index.html:22579`, `22799`, `22813` | TERBUKTI |
| B-22 | `denganPulang` hilang di 2 jalur ETA rute Google → jam selesai/kembali salah saat urutan stop berubah | `index.html:11389`, `13494-13514` | TERBUKTI |
| B-23 | `peta_clientSaveKirim` & `peta_clientUrgent` tidak `peta_alamatVerBump_()` → cache alamat client basi | `Code.js:12549-12592`, `12595` | TERBUKTI |
| B-24 | `peta_saveNote`/`peta_saveContacts`/form alamat admin tanpa `addressId` → baris alamat duplikat saat teks diedit | `index.html:8175-8187`, `8332-8345`, `Code.js:12134-12157` | DUGAAN |
| B-25 | Shim `fetch` tanpa timeout/AbortController → login bisa menggantung (tombol terkunci) | `index.html:28-44` | TERBUKTI |
| B-26 | `finishLogout` tidak mengosongkan `APP_DATA`/DOM → sisa data admin tampil sesaat ke user berikutnya | `index.html:30974-30986` | TERBUKTI (kode) |

## C. RENDAH (kebersihan & efisiensi)

- `askAssistant` jalur HTTP non-200 tidak lewat `redactAiSecrets_` (Code.js:9946).
- `CARGO_API_ALLOWED_[fn]` tanpa `hasOwnProperty` → nama prototipe lolos penjagaan (tidak exploitable) (10208).
- Rate limit asisten pakai `deviceId` dari klien (9739-9747).
- `verifyOrSetAdminPin_` kode mati tanpa auth (6920-6985).
- `peta_klopMarkSet_` TTL 120 dtk padahal komentar menjanjikan 600; cache `{}` tetap disimpan (10751-10754).
- Mirror cache rute tanpa `hourKey` → ETA basi ≤3 jam (11757-11761).
- `peta_getTujuan` filter client O(destinasi × pasangan) dengan regex di dalam loop (11459-11463).
- `peta_clientAlamat` chip "luar" tidak pernah tampil; `A.filter.luar` tidak ada (32372-32397).
- `setSinLostNotIn` menimpa TotalPackages (kolom 7) bersama ActualPackages (6089, 6095); tidak memanggil `peta_lupakanCacheKlop_`.
- `markGagalKirim` baris RETUR tanpa entri audit sendiri (4952-4966).
- `getAllStuckInEntries` vs `getPendingInSinNums` kriteria beda (note-only dihitung antrean) (16136-16175 vs 16077-16090).
- Draft yatim (mark sudah dihapus dari master) tidak pernah dibersihkan (15550-15576).
- Dua definisi `getAutoBatchForSin`/`getAutoTnForSin` (17007/17035 vs 29349/29356) → implementasi dalam jadi dead code, kasus `'In'` bisa beda hasil.
- `statusLabel` tidak menangani `pickup` (6034-6040).
- `resetFilterStatusDefault` tidak me-reset filter pickup (5268-5277).
- Legend dihitung dari `filteredDests(true,true)` sementara daftar pakai `visibleDests()` (6555-6562 vs 6074-6090).
- Blokir localStorage client murni kosmetik (bisa dimatikan satu baris); keamanan tetap di server (15261-15279).
- Usulan AI `KAS_ADD/KAS_EDIT/KAS_VOID` tidak mengirim `requestId` (27659-27669).
- `__alCari` / `peta_geocode` dari client = kode mati (32956-32972).

---

## Yang sudah bagus (jangan dirusak)

- `node --check Code.js` lolos; 9 blok `<script>` index.html lolos semua.
- 51 endpoint di `CARGO_API_ALLOWED_` semuanya punya `CARGO_AUTH_POLICY_` (`login` satu-satunya publik).
- Semua nama fungsi yang dipanggil klien ada di allowlist + policy; argumen posisional cocok **kecuali** `syncFloorplanItems` (A-3).
- Escaping klien konsisten: `escapeHtml`, `jsKeyArg`, `showToast` pakai `textContent`, tidak ada `eval`/`new Function`; tidak ditemukan XSS yang bisa dieksploitasi.
- Tidak ada fungsi klien yang benar-benar bertabrakan (9 nama kembar semuanya di scope berbeda).
- Semua penulis aktivitas memakai lock + verifikasi identitas baris, kecuali `markActivityLostQty` (B-9).

## Status perbaikan — build F79-20261225-534 (sudah live, deploy 2027-01-01)

Diperbaiki dan diverifikasi ada di live (clasp pull ulang):

| Kode | Perbaikan |
|---|---|
| A-1 | `peta_getTujuan`: himpunan marking milik client dibangun sekali (`markMilikClient`), lalu `destinations`, `byMarking`, `dispatchData`, `contactsData` disaring (`saringPetaClient_`) |
| A-2 | Helper `reqLogSudahSelesai_` — baris `PENDING_*` tidak lagi dianggap selesai; dipakai di 7 fungsi tulis |
| A-3 | `syncFloorplanItems(snapshot, 'Cargo Warehouse WebApp', getAuthToken())` |
| A-4 | Qty Re-Del wajib `0 ≤ qty ≤ actualPackages` baris gagal kirim induk |
| A-5 | `peta_normalAlamat_(teks)` (garis bawah) |
| A-11 | `toggleDoStatus_`: `Number.isInteger` + batas `2..lastRow` |
| B-2 | `peta_saringDispatchKadaluarsa_`: klop set hanya dihitung bila ada dispatch urgent/ready/siap/pickup |

Catatan: baris `PENDING` dari percobaan gagal kini tidak memblokir retry, tetapi belum ditandai `FAILED` (masih dibersihkan `cleanupOldRequestLogs_`).

### Build F79-20261225-535 (live)

| Kode | Perbaikan |
|---|---|
| A-6 | ROUTE_PLAN disimpan per trip (kunci `tanggal|tripId`) supaya tidak menembus 48.000 karakter sel; kunci format lama tetap dibaca; record lama dipertahankan bila record baru kegedean |
| A-7 | `peta_savePlan`: `peta_readRoutePlanMap_()` dipindah ke dalam lock |
| A-8 | Kuota geocode: semua slot yang terpakai dihitung (`slotDipakai`) dan dikembalikan penuh saat gagal/invalid/outside/mismatch/quota |
| A-9 | Halaman Alamat client: `curMulai` ditangkap sebelum request (alamat/PIC masuk marking yang benar, UI tidak salah lapor), `__cargoAlamatReset()` dipanggil saat logout, data dimuat ulang bila >60 dtk |
| A-10 | Cache Peta memakai kunci per-user (`CARGO_PETA_CACHE_V1_<uid>_<role>`) dan ikut dihapus saat logout |

Uji: `node --check` + 9 blok script lolos; harness Node membuktikan `reqLogSudahSelesai_` (PENDING → false, DONE → true), parsing ROUTE_PLAN format lama+baru, dan refund kuota geocode (3 slot diambil → 3 dikembalikan).

Belum dikerjakan: A-12 (foto POD), dan seluruh B/C.

## Urutan perbaikan yang disarankan

1. **A-1** (kebocoran alamat/kontak semua client) — 1 blok filter.
2. **A-2** (PENDING dianggap selesai) — cek status di jalur duplikat + tandai `FAILED` di `catch`.
3. **A-3** (`syncFloorplanItems`) — 1 baris argumen.
4. **A-5** (`peta_normalAlamat`) — 1 underscore.
5. **A-4** (Re-Del ARM) — batas qty + ikut validasi stok.
6. **A-9 + A-10** (state halaman Alamat + cache Peta) — reset saat logout, tangkap identitas marking di awal, namespace cache.
7. **A-6 + A-7 + A-8** (peta: ROUTE_PLAN, lock, kuota) — satu paket.
8. **A-11 + A-12** (`toggleDoStatus_` — sudah diperbaiki lokal; foto POD).
9. **B-1 + B-2** (cache klop V1/V2, hitung ulang) — B-2 sudah diperbaiki lokal.
10. Sisanya bertahap (klien: B-18/B-19/B-20/B-21; server: B-9 s/d B-17).
