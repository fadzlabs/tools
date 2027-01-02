# ANALISA PENUH BUG — REPO TERBARU (build F79-20261225-535)

Tanggal analisa: 2027-01-01
Repo: `C:/Users/DELL/Documents/Projects/tools` · HEAD `c20680e` · working tree bersih (kecuali `AUDIT-LIVE-533.md` belum di-commit)
Berkas: `Code.js` **14.077 baris** (259 fungsi top-level, 455 `function`) · `index.html` **33.171 baris**

## Metode

1. 8 audit paralel (4 server, 4 klien) membaca baris per baris area berbeda.
2. **Semua temuan BERAT saya verifikasi ulang sendiri** dengan membaca potongan kode aslinya (bukan percaya laporan).
3. Pemeriksaan statis otomatis:
   - Semua simbol `peta_*` yang dipanggil vs yang didefinisikan → **0 hilang** (kelas bug A-5 lama sudah bersih).
   - `escapeSheetText_` dipakai hanya **13×** di seluruh 14.077 baris.
   - **118** blok `catch (e) {}` kosong (kegagalan ditelan tanpa jejak).
   - 1 lokasi `ANYONE_WITH_LINK` (`Code.js:5828`).

Legenda status:
- **TERBUKTI** = saya baca sendiri kode live, mekanisme bug jelas.
- **TERBUKTI-BACA** = auditor subagen membaca kode & menunjukkan baris; saya belum cek baris itu sendiri.
- **PERLU UJI** = mekanisme masuk akal, dampak perlu dibuktikan di runtime.

---

## 0. RINGKASAN EKSEKUTIF

| Tingkat | Baru di build 535 | Sisa dari audit 533 | Total terbuka |
|---|---|---|---|
| BERAT | 13 | 3 | **16** |
| SEDANG | 21 | 16 | **37** |
| RENDAH | 26 | 7 | **33** |
| **Jumlah** | **60** | **26** | **86** |

Tiga hal yang paling mendesak hari ini:

1. **Kebocoran data antar client masih ada.** Perbaikan A-1 (audit 533) menyaring `destinations`, `byMarking`, `dispatch`, `contacts` — tetapi **`notes` tidak disaring** (`Code.js:11567`). Satu PIN client bisa membaca catatan + kendaraan semua marking customer lain.
2. **Sesi masih bisa dibajak permanen.** Token = `HMAC(PIN)` tanpa masa berlaku (`Code.js:545-547`), dan `maskPin_` membocorkan 2 digit terakhir PIN pemilik akun (`Code.js:555-561`).
3. **Penyimpanan bisa mengunci aplikasi selamanya.** `runSaveBatchWithLockRetry` (`index.html:27297`) tidak punya timeout; bila server menggantung, `IS_SAVING` tetap `true` dan semua kontrol di-disable sampai halaman di-reload.

---

## 1. STATUS TEMUAN AUDIT 533 (yang belum selesai)

Commit `c20680e` (535) menutup A-6…A-10 dan commit `776ff7f` (534) menutup A-1…A-5, B-7, C-1. Sisanya masih terbuka:

| No 533 | Isi | Status di build 535 | Bukti |
|---|---|---|---|
| A-11 | `toggleDoStatus_` tanpa cek batas baris | **SUDAH** (guard `rNum < 2` ada di `5349-5352`) | TERBUKTI — tapi lihat **B-3 baru** di bawah |
| A-12 | Foto POD `ANYONE_WITH_LINK` permanen + idempoten salah baris | **MASIH TERBUKA** | TERBUKTI `Code.js:5828` |
| B-1 | Invalidasi cache klop salah kunci | **MASIH TERBUKA** | TERBUKTI `10762-10764` hapus `PETA_KLOP_SET_V1`, sedangkan `peta_stokKlopSet_` memakai `PETA_STOK_KLOP_SET_V2` (`10347`) |
| B-5 | Teks bebas client tanpa `escapeSheetText_` | **MASIH TERBUKA** | TERBUKTI (hanya 13 pemakaian di seluruh file) |
| B-6 | CSV formula injection | **MASIH TERBUKA** | TERBUKTI `12879-12884` — `escCsv` hanya meng-quote |
| B-7 | Token tanpa masa berlaku + cache Users 60 dtk | **MASIH TERBUKA** | TERBUKTI `545-547`, `425-444` |
| B-8 | Lock login global (semua user terkunci) | **MASIH TERBUKA** | TERBUKTI `490-503` |
| B-12 | Audit ditulis setelah `reqLogSelesai_` | **MASIH TERBUKA** | TERBUKTI `4172` → `4178` (polanya sama di 4460/4740/5014/5196) |
| B-13 | `savePettyCash` idempotensi setelah mutasi | **MASIH TERBUKA** | TERBUKTI-BACA `6345-6397` |
| B-14 | `deletePodPhoto` tanpa audit & sukses palsu | **MASIH TERBUKA** | TERBUKTI-BACA `5892-5922` |
| B-15 | `getAuditLog` scan 5.000 baris senyap | **MASIH TERBUKA** | TERBUKTI-BACA `6437-6441` |
| B-16 | `setPodStatusBatch` `slice(0,50)` senyap | **MASIH TERBUKA** | TERBUKTI-BACA `5437` |
| B-18…B-21 | Klien: resort saat `IS_SAVING`, `getStableSaveRequestId` tanpa `tn`, `setDirectCount` hapus jejak, chip sembunyi basi | **MASIH TERBUKA** | TERBUKTI `index.html:27276`, `22824-22850`, `22590` |
| B-25 | Shim `fetch` tanpa timeout | **MASIH TERBUKA** | TERBUKTI `index.html:23-38` (tidak ada `AbortController`) |
| B-26 | `finishLogout` tidak mengosongkan `APP_DATA`/DOM | **MASIH TERBUKA** | TERBUKTI `index.html:30985-30997` |

---

## 2. TEMUAN BERAT (BARU)

### B-1 · `notes` semua customer bocor ke role client — **TERBUKTI**
`Code.js:11567` · `peta_buildNotesMap_` di `10907-10926`

Blok penyaring client (baris `11524-11547`) menyaring empat objek:
```js
byMarking      = saringPetaClient_(byMarking);
dispatchData   = saringPetaClient_(dispatchData);
contactsData   = saringPetaClient_(contactsData);
```
lalu mengembalikan:
```js
notes: peta_buildNotesMap_(destinations, notesData)   // ← notesData TIDAK disaring
```
`notesData = peta_readNotes_(storeRows)` (`11420`) = **seluruh** isi store. Dan `peta_buildNotesMap_` menyalin **semua kunci `base`** ke output sebelum menambah/menghapus kunci milik `destinations`:
```js
Object.keys(src).forEach(function (k) {
  ... if (k && (note || vehicle)) out[k] = { note: note, vehicle: vehicle };
});
```
**Dampak:** client menerima `note` (catatan alamat, s/d 200 karakter) + `vehicle` untuk **semua** marking customer lain. Ini persis kelas kebocoran yang diklaim sudah ditutup A-1.
**Perbaikan:** `notes: peta_buildNotesMap_(destinations, saringPetaClient_(notesData))` — atau untuk role client, bangun notes hanya dari `destinations`.

### B-2 · Baris VOID & KLAIM ikut terkirim ke daftar aktivitas client — **TERBUKTI**
`Code.js:1231-1237` · dipakai `Code.js:298-300`

```js
function isNeutralActivityRow_(a) {
  const activity = safeStr_(a && a.activity).toUpperCase();
  const remark   = safeStr_(a && a.remark);
  if (activity === 'OUT') return isGagalRowRemark_(remark);
  if (activity === 'IN')  return isReturRowRemark_(remark) || isPenyeimbangRowRemark_(remark);
  return false;   // ← [VOID] / KLAIM jatuh ke sini = dianggap BUKAN netral
}
```
`isGagalRowRemark_` (`1218`) punya guard `!isVoidedRemark_(remark)` → baris OUT yang di-void mengembalikan `false` → lolos filter `!isNeutralActivityRow_(a)` di `298`. Remark-nya lalu dikosongkan (`303`) sehingga baris batal tampak seperti transaksi sah.
**Dampak:** daftar aktivitas client memuat transaksi yang sudah dibatalkan → double count di UI/ekspor, tidak cocok dengan `activityAggregates` (yang sudah membuang baris ini di `1061` dan `1310`).
**Perbaikan:** tambahkan di awal fungsi:
```js
if (isVoidedRemark_(remark)) return true;
if (isLostInClaimRow_(remark)) return true;
if (activity === 'KLAIM') return true;
```

### B-3 · `toggleDoStatus_` bisa dipanggil tanpa autentikasi (bypass policy admin) — **TERBUKTI**
`Code.js:5340-5410` · pembungkus ber-auth: `togglePodStatus` `5412`

```js
function toggleDoStatus_(rowNumber, newStatus, deviceInfo) {   // ← tanpa requireAuth_ , tanpa parameter token
  ...
  const valBool = Boolean(newStatus);
  sheet.getRange(rNum, 9).setValue(valBool);
  appendAuditRow_(ss, tz, { aksi: 'POD', perangkat: deviceInfo || 'GAS/WebApp' });
```
Apps Script tidak menyembunyikan fungsi berawalan/berakhiran `_` — semua fungsi top-level bisa dipanggil lewat `google.script.run.toggleDoStatus_(row, true, 'x')`. `CARGO_AUTH_POLICY_` (`136`) menyatakan `togglePodStatus: ['admin']`, tetapi policy tidak pernah dicek karena `requireAuth_` tidak dijalankan. Audit pun mencatat perangkat `'GAS/WebApp'` (menyamar sebagai aksi server).
**Dampak:** siapa pun yang bisa membuka web app (termasuk role client atau anonim bila deployment "anyone with link") dapat mengubah status POD semua baris, tanpa jejak pelaku.
**Perbaikan:** jadikan internal (`function toggleDoStatusInternal_`) atau tambahkan `requireAuth_(token,'togglePodStatus')` dan teruskan token dari `togglePodStatus`.

### B-4 · `setBounds` geocoder: argumen tertukar → bias area tidak pernah aktif — **TERBUKTI**
`Code.js:11126`

```js
try { geo = geo.setBounds(-6.05, -6.65, 107.15, 106.30); } catch (eBounds) {}
```
Signature Google: `setBounds(southWestLat, southWestLng, northEastLat, northEastLng)`. Kode mengirim swLat=-6.05, **swLng=-6.65**, **neLat=107.15** (lintang mustahil), neLng=106.30. Rentangnya mustahil, jadi bias yang diniatkan F79-…-460 ("Tubagus Angke 190c" → Balaraja/Cikupa) tidak pernah terbentuk, dan error-nya ditelan `catch` kosong.
**Dampak:** alamat panjang tetap bisa dipetakan ke luar kota; setiap panggilan tetap membuang kuota geocode.
**Perbaikan:** `geo.setBounds(-6.65, 106.30, -6.05, 107.15)`.

### B-5 · Kuota geocode bocor saat error berisi kata "quota" — **TERBUKTI**
`Code.js:11130` (bandingkan refund benar di `11135-11140`, `11155-11157`)

```js
if (/too many|quota|limit|exceed/i.test(msg)) return { status: 'quota', message: msg };  // ← TANPA refundSlotSemua_()
```
`slotDipakai` sudah bertambah untuk tiap variasi alamat di `11118`. Jalur `OVER_QUERY_LIMIT` (`11135`) dan jalur error lain (`11141`) sudah me-refund; jalur ini tidak. Catatan: perbaikan A-8 (535) hanya menambah refund di tempat lain.
**Dampak:** tepat saat kuota kritis, 1–3 slot hilang tanpa hasil → kuota habis lebih cepat, user melihat "titik belum bisa ditentukan".
**Perbaikan:** panggil `refundSlotSemua_()` sebelum `return` di baris 11130.

### B-6 · `requestId` simpan IN tidak memuat TN/SIN primer → koreksi TN hilang ditelan dedupe — **TERBUKTI**
`index.html:23077` (signature) vs `23064-23091` (payload)

```js
const requestId = getStableSaveRequestId('IN', { date, targetSinList, vehicleInfo, items: itemsToSave });
const inSavePayload = { requestId, date, sin: primarySin, batch: ..., tn: sinTnMap[primarySin]||'',
                        sinTnMap, sinBatchMap, activity:'IN', items: itemsToSave };
```
`tn`, `sinTnMap`, `sinBatchMap`, `primarySin` **tidak** ada di signature, padahal dikirim.
**Dampak:** simpan gagal (lock/timeout) → user memperbaiki No. Container di `#tallyTn` → tekan Simpan lagi → signature identik → `requestId` sama → server membalas `duplicate:true` → TN baru **tidak pernah tertulis**, sementara UI menganggap sukses (`clearStableSaveRequestId` + draft dibuang di `23113`). Ini sisa B-19 audit 533.
**Perbaikan:** bangun signature dari payload final: `JSON.stringify(inSavePayload)` (tanpa field `requestId`).

### B-7 · `getStableSaveRequestId` hanya satu slot per scope + fallback acak — **TERBUKTI**
`index.html:27276-27288`

```js
const key = 'CARGO_SAVE_REQUEST_' + scope;      // ← satu kunci tunggal
...
} catch (e) { return generateRequestId(scope); } // ← tiap panggilan id baru bila localStorage error
```
(a) Simpan SIN-1 gagal (server mungkin sudah menulis, respons hilang) → user mengerjakan SIN-2 → slot tertimpa → SIN-1 disimpan ulang dengan id baru → dobel.
(b) Bila `localStorage` error (private mode/kuota penuh), `catch` mengembalikan **id acak baru setiap panggilan** → seluruh proteksi idempotensi mati, justru pada kondisi jaringan buruk yang ingin dicegah.
**Dampak:** baris IN/OUT/KAS tercatat dua kali; draft hilang setelah sukses sehingga tidak bisa dipulihkan.
**Perbaikan:** simpan map `{hash(signature) → id}` per scope, dan fallback `catch` memakai `Map` di memori (id stabil dalam satu sesi).

### B-8 · Penyimpanan aktivitas tanpa timeout → `IS_SAVING` macet permanen — **TERBUKTI**
`index.html:27297-27322` · pengunci `15654-15686`

```js
google.script.run.withSuccessHandler(...).withFailureHandler(err => {
  if (isLockTimeout(err) && attempt < MAX_LOCK_RETRY) { ...return; }
  onFinalFailure(err);
}).saveActivityBatch(payload, token);
```
Hanya bereaksi pada success/failure. Apps Script yang menggantung (cold start, tab di-throttle, jaringan putus) tidak pernah memanggil keduanya. Bandingkan POD yang sudah punya `POD_REQ_TIMEOUT_MS` (`24260`) justru karena masalah ini.
`beginSave` (`15654`) men-set `IS_SAVING = true` dan men-disable **semua** `input, select, textarea, button` di halaman (`15673-15681`).
**Dampak:** seluruh aplikasi terkunci dari penyimpanan sampai reload; tiap klik user hanya memunculkan toast "Proses simpan masih berjalan" lalu hilang.
**Perbaikan:** bungkus dengan timer (`AbortController` di shim + watchdog 90 dtk di sini) → `endSave()` + tawarkan coba lagi dengan `requestId` yang sama; tambahkan `beforeunload` saat `IS_SAVING`.

### B-9 · Antrean POD membuang baris yang gagal → hilang permanen — **TERBUKTI**
`index.html:24768` dan `24772`

```js
} else { failCount += 1; }          // r.ok === false
delete POD_FLYING[k];               // ← tidak dikembalikan ke POD_PENDING
...
keys.forEach(k => { if (!seen[k]) { delete POD_FLYING[k]; failCount += 1; } });  // ← idem
persistPodPending();
```
**Dampak:** centang POD user lenyap dari antrean, checkbox kembali ke status lama, hanya disertai toast "POD gagal tersimpan untuk N baris". Tidak ada percobaan ulang — kebalikan dari klaim komentar F79-…-523.
**Perbaikan:** untuk `r.ok === false` dan `!seen[k]`, kembalikan ke `POD_PENDING` (bukan dibuang), dan catat error permanen per baris agar tidak jadi loop.

### B-10 · Tiga jalur keluar sesi tidak mem-purge data — **TERBUKTI**
`index.html:30925-30932` (`handleAuthFailure`), `30985-30997` (`finishLogout`), `31019-31037` (login ambil-alih)

| Jalur | Yang dibersihkan |
|---|---|
| Tombol Keluar (`31089-31112`) | `CARGO_LAST_DATA_V2_*`, IndexedDB, `CARGO_AI_CHAT_V1`, semua `CARGO_PETA_CACHE_V1*`, `__cargoAlamatReset()` |
| `AUTH_REQUIRED` (`handleAuthFailure`) | **hanya `SESSION_KEY`** |
| Login user lain (tanpa logout) | hanya `CARGO_LAST_DATA_V2_*` + IndexedDB |

`finishLogout` juga **tidak menyentuh state memori**: `APP_DATA` (`15313`), `DRAFT_COUNTS`, `OUT_QUEUE`, `OUT_STEPS_MAP`, `SIN_TN_OVERRIDE`, `CUSTOM_MARKS`, `S.data` Peta (`4474`), `A.items` Alamat (`32323`) semuanya tetap hidup.
**Dampak:**
- Sesi kedaluwarsa / PIN diganti → cache berisi alamat, kontak, PIC client tetap di localStorage perangkat bersama.
- Login user lain di tab yang sama → `A.items` + snapshot client sebelumnya masih tampil (lihat B-11).
- Dashboard user sebelumnya masih terlihat di belakang gerbang PIN.

**Perbaikan:** satu fungsi `purgeSessionData(uid)` + `resetAllState()`, dipanggil di ketiga jalur dan di awal `finishLogin`.

### B-11 · Halaman Alamat: snapshot & cache dikunci dengan **label client**, bukan uid — **TERBUKTI**
`index.html:33114`, `32704`

```js
function snapAlamatKey() { return 'CARGO_ALAMAT_SNAP_V1_' + String(window.__cargoClientLabel || 'client'); }
function uiAlamatKey()   { return 'CARGO_ALAMAT_UI_V1_'   + String(window.__cargoClientLabel || 'client'); }
```
Label kosong → **semua** client memakai kunci `..._client`. Dua akun dengan nama client sama (atau nama yang dinormalkan sama) berbagi snapshot `A.items` = daftar alamat lengkap + nomor HP PIC. Snapshot juga tanpa TTL (`bacaSnapshotAlamat` `33115` tidak memeriksa `t`) dan `simpanSnapshotAlamat` menelan kegagalan kuota (`catch (e) {}`).
**Dampak:** client B melihat data client A; data client tersimpan selamanya di perangkat.
**Perbaikan:** kunci dari `uid` (seperti `petaCacheKey()` `4514-4520`), tambahkan TTL 12 jam + batas ukuran.

### B-12 · Callback Alamat masih memakai `A.cur` yang bisa berganti (A-9 sisa) — **TERBUKTI**
`index.html:32969-32975`

Perbaikan A-9 (535) memasang pola `var curMulai = A.cur` di `__alSimpanAlamat` (`33002`) dan `__alSimpanPIC` (`33078`) — tetapi **tidak** di `__alSimpanKirim`:
```js
callApi('peta_clientSaveKirim', { marking: A.cur.marking, ... }).then(function (d) {
  A.busy = false;
  A.cur.metode = (d && d.metode) || A.metode;   // ← A.cur bisa sudah marking lain
  A.cur.tanggal = (d && d.tanggal) || '';
```
`A.geo` di `__alCari` (`32987`) dan `A.cur` di `__alHapusAlamat`/`__alUrgent` juga belum diguard.
**Dampak:** cara kirim / hasil geocode marking A diterapkan ke kartu marking B — UI berkata "tersimpan" padahal yang berubah objek lain.
**Perbaikan:** pakai pola `curMulai` + `A.reqSeq` di tiga handler yang tersisa.

### B-13 · Audit hilang permanen: `reqLogSelesai_` ditulis sebelum `appendAuditRow_` — **TERBUKTI**
`Code.js:4172` vs `4178` (juga `4460/4466`, `4740/4746`, `5014/5018`, `5196/5200`)

```js
reqLogSelesai_(reqSheet, rowLogB9_, requestId, 'SAVE_' + actType, leftCols.length);
...
auditEntries.forEach(ae => appendAuditRow_(ss, tz, ae));
```
**Dampak:** bila audit gagal (kuota/exception) atau eksekusi terputus, retry dengan `requestId` sama dibalas `duplicate:true` → entri audit aksi itu **hilang selamanya**. Ini sisa B-12 audit 533.
**Perbaikan:** tulis audit lebih dulu, `reqLogSelesai_` paling akhir setelah `flush()`.

### B-14 · Multi-client: qty aktivitas dibagi dengan pembulatan terpisah → stok & status palsu — **TERBUKTI**
`Code.js:1596-1620`

```js
const shareRatio = clientCount > 1 ? (totalSmManifest > 0 ? (manifestQty / totalSmManifest) : (1 / clientCount)) : 1;
const inQty  = clientCount > 1 ? Math.round(rawInQty  * shareRatio) : rawInQty;
const outQty = clientCount > 1 ? Math.round(rawOutQty * shareRatio) : rawOutQty;
```
Jumlah hasil pembulatan ≠ qty sebenarnya; client dengan `manifestQty = 0` di dalam grup mendapat `shareRatio = 0` → `inQty = 0` padahal barangnya ada; `isKlop` (`inQty === manifestQty`, `1636`) hampir tidak pernah benar.
**Dampak:** status "Stock Mismatch"/"Lebih +N" palsu, `balanceQty` tidak bermakna per client, validasi Siap Kirim bisa menolak marking yang sebenarnya klop.
**Perbaikan:** jangan memecah qty aktivitas per baris; simpan qty di level `SIN||MARK` dan tampilkan porsi manifest sebagai field terpisah, atau pakai pembagian sisa-terbesar (largest remainder) lalu hitung `isKlop` dari total pasangan.

### B-15 · `peta_backfillWilayah` baca-tulis Address Book di luar lock — **TERBUKTI**
`Code.js:12060-12135` (`peta_run_` `10302` tidak mengambil lock; 0 pemakaian `LockService` di fungsi ini)

Fungsi membaca `last` lalu `target.push({ row: i + 2 })`, menjalankan reverse-geocode puluhan detik (batas 50 baris), lalu menulis `sh.getRange(t.row, 12, 1, 3).setValues(...)`. Sementara itu `peta_deleteAddress` (`13896`) atau `peta_rapikanAlamatCore_` (`14003`) bisa menghapus baris → indeks bergeser.
**Dampak:** kecamatan/kota/provinsi tertulis ke baris marking **lain** (data lama tertimpa). Tidak ada `peta_alamatVerBump_()` sesudahnya → cache halaman Alamat tetap menyajikan wilayah kosong.
**Perbaikan:** ambil lock, tulis berdasarkan kunci (marking+alamat) bukan indeks baris, lalu bump versi alamat.

### B-16 · `peta_saveAddress` menjalankan AI/geocode **sebelum** otorisasi & validasi — **TERBUKTI**
`Code.js:12163-12168` (AI) vs `12171-12175` (validasi & cek milik client)

```js
if (!kecamatan && !kota && !provinsi && sumber !== 'manual') {
  var wIsi = peta_lengkapiWilayah_({}, address, sumber);   // ← bisa memanggil Gemini
}
if (!marking) throw new Error('MARKING wajib diisi.');
if (session.role === 'client' && !peta_markMilikClient_(session, marking)) throw ...
```
**Dampak:** siapa pun yang login (termasuk client) bisa memicu panggilan AI berbayar dengan teks sembarang tanpa validasi panjang alamat maupun kepemilikan marking.
**Perbaikan:** pindahkan kedua `throw` ke atas blok pengisian wilayah.

---

## 3. TEMUAN SEDANG

### Server — sesi & keamanan

| No | Temuan | Lokasi | Status |
|---|---|---|---|
| S-1 | `maskPin_` membocorkan 2 digit terakhir PIN (PIN ≤2 karakter: digit pertama terbuka). PIN 6 digit tinggal 10⁴ kemungkinan | `Code.js:555-561` | TERBUKTI |
| S-2 | Counter gagal login **global** + baca-tambah-tulis tanpa lock → N permintaan paralel semuanya membaca 1 → batas 10 tak pernah tercapai | `Code.js:490-503` | TERBUKTI |
| S-3 | Login sukses **siapa pun** me-reset counter gagal global → penyerang pemegang akun client dapat jatah 10 percobaan baru | `Code.js:504` | TERBUKTI |
| S-4 | Cache token `USERS_AUTH_MAP_V1` 60 dtk tidak diinvalidasi saat sheet Users diubah → user nonaktif/PIN diganti masih bisa baca data | `Code.js:425-444` | TERBUKTI |
| S-5 | `loginCore_` menjalankan `getMasterSummary_` penuh pada endpoint login publik → amplifikasi beban, login lambat | `Code.js:527-531` | TERBUKTI |
| S-6 | `cacheSetChunks_` melampaui kuota CacheService dan gagal diam-diam (60.000 × 24 = 1,44 MB vs batas ±500 KB) → cache payload admin praktis tak pernah terisi | `Code.js:653-655`, `798-817` | TERBUKTI |
| S-7 | `peta_clientAlamat` cache key memakai `peta_normMarkKey_(session.client)` → "PT. Maju" dan "PT Maju" bertabrakan → data client lain tersaji | `Code.js:12404` | TERBUKTI |

### Server — aktivitas & stok

| No | Temuan | Lokasi | Status |
|---|---|---|---|
| S-8 | `requestId` tidak di-scope ke jenis aksi: baris `Request_Log` mana pun dengan id sama → aksi berbeda dibalas `duplicate:true` dan hilang tanpa error | `Code.js:2297-2309`, dipakai `3687/4314/4575/4901/5109` | TERBUKTI |
| S-9 | Tag sistem bisa disuntik lewat remark bebas (`[GAGAL:GDG]`, `[PENYEIMBANG:#n]`, `[REDEL:#n]`, `[HILANG-IN:n]`, `[VOID]`) → stok naik/turun palsu, baris hilang dari daftar outstanding | `Code.js:4050`, `4448`; `stripSystemRemarkTags_` ada tapi tidak dipakai di pintu masuk | TERBUKTI-BACA |
| S-10 | Tulis dua tahap tanpa rollback (kolom 1-6 lalu 8-13) → baris setengah jadi permanen bila tahap kedua gagal | `Code.js:4154-4158` | TERBUKTI |
| S-11 | Rumus stok OUT di `saveActivityBatch` berbeda dari semua jalur lain (GAGAL dihitung mengurangi stok; RETUR/PENYEIMBANG dihitung menambah) → Re-Del mode ARM diblokir walau stok cukup | `Code.js:3844-3846` vs `4426-4428`, `4666-4668` | TERBUKTI-BACA |
| S-12 | qty 0 / spasi lolos: `editActivityRow` menerima `qtyBaru = 0`; batch menulis item qty 0 asal ada remark; tanpa batas atas | `Code.js:3734-3752`, `3976`, `4336-4341` | TERBUKTI-BACA |
| S-13 | Tanpa `requestId` = tanpa proteksi apa pun; klik ganda menulis dobel | `Code.js:2282` + guard di 5 fungsi | TERBUKTI-BACA |
| S-14 | Duplikasi baris master (client+mark sama, customer beda) → `shareRatio = 1` untuk kedua baris → qty dihitung 2× | `Code.js:1560-1578` vs dedupe `2925` | TERBUKTI-BACA |
| S-15 | `buildStockDiscrepancyCheck_` last-client-wins + key tak diketahui dipaksa 0 → `stockCheck` penuh false positive | `Code.js:1794-1806`, `1826-1841` | TERBUKTI-BACA |
| S-16 | Nilai "terakhir" (TN/Partai/tanggal) ditentukan urutan array, bukan tanggal → input backdate merusak state | `Code.js:1107-1112`, `1135-1146`, `1399-1413` | TERBUKTI-BACA |
| S-17 | `computeFloorplan_` memaksa tulis ulang seluruh sheet tiap sync & mereset `Updated_At` semua pintu; tanpa lock → dua sync bersamaan saling menimpa | `Code.js:1992-1998`, `2200-2235` | TERBUKTI-BACA |
| S-18 | `stripSystemRemarkTags_` tidak membersihkan `[HILANG:n]`/`[HILANG-IN:n]` → markup internal bocor ke laporan | `Code.js:1239-1247` | TERBUKTI |

### Server — Peta

| No | Temuan | Lokasi | Status |
|---|---|---|---|
| S-19 | Formula injection: teks alamat client ditulis mentah ke `Address Book`, `Customer Database`, `Alamat_Log` | `Code.js:12240`, `12246`, `12269`, `12798-12808`, `13298-13302`, `13352`, `12762`, `12115`, `13397` | TERBUKTI |
| S-20 | CSV injection pada unduhan riwayat alamat (`escCsv` hanya meng-quote, tidak menetralkan `= + - @`) | `Code.js:12879-12884` | TERBUKTI |
| S-21 | `peta_saveAddress` menghapus titik yang sudah valid bila geocode gagal (`lat=''` ditulis ke baris lama) → alamat yang bisa dirutekan jadi tanpa titik | `Code.js:12180-12200` | TERBUKTI |
| S-22 | `peta_getTujuan` menulis balik snapshot `dispatchData` lama di dalam blok urgensi → status Siap/Urgent user lain hilang (lost update) | `Code.js:11503-11516` | TERBUKTI-BACA |
| S-23 | `peta_getTujuan` (role **client** boleh) memicu `peta_rapikanAlamatOnce_()` → `deleteRows` massal Address Book tanpa konfirmasi/backup | `Code.js:11386` → `14039-14049` → `13981` | TERBUKTI-BACA |
| S-24 | `peta_savePlan` menghapus seluruh rencana tanggal itu bila `trips`/`pool` kosong (payload rusak) — tanpa flag konfirmasi | `Code.js:13588-13589`, `13682-13690` | TERBUKTI-BACA |
| S-25 | `peta_confirmToday` menyimpan seluruh map konfirmasi ke satu Script Property (±9 KB) dan menelan error → setelah ~150 marking, konfirmasi hilang tapi respons `ok:true` | `Code.js:12772-12774` | TERBUKTI-BACA |
| S-26 | `peta_clientSaveKirim`: tanggal `2026-02-31` diterima (`peta_tanggalSah_` ada tapi tidak dipakai) + log "Sebelumnya" mencatat nilai BARU | `Code.js:12643`, `12658-12662` | TERBUKTI-BACA |
| S-27 | `peta_clientUrgent` memakai cache klop tanpa `paksa` → marking yang baru klop ditolak "belum klop" | `Code.js:12689-12692` | TERBUKTI-BACA |
| S-28 | `peta_recalcHarian` menimpa seluruh store HARIAN (map 1 kunci) + payload tak dibatasi → bisa melempar di `peta_storeWrite_` | `Code.js:13842-13844` | TERBUKTI-BACA |
| S-29 | Kegagalan `peta_writeCounter_` ditelan → limit geocode bisa ditembus; `peta_readCounter_` bisa reset kuota harian saat parse gagal | `Code.js:10569-10577`, `10556-10566` | TERBUKTI-BACA |
| S-30 | `peta_getPlan` tidak membaca di dalam lock → pembaca bisa melihat baris ganda saat `peta_savePlan` melakukan staging | `Code.js:13505-13560` vs `13661-13690` | TERBUKTI-BACA |
| S-31 | `peta_clientAlamat` dipanggil tiap halaman Alamat, `peta_storeWrite_` selalu mem-bump versi alamat (termasuk tulis dispatch) → cache nyaris selalu invalid | `Code.js:10730`, `13022`, `13043` | TERBUKTI-BACA |

### Server — POD, kas, AI, denah

| No | Temuan | Lokasi | Status |
|---|---|---|---|
| S-32 | Koersi boolean: `Boolean('false') === true` pada status POD → POD tercatat kembali padahal dibatalkan, audit ikut salah | `Code.js:5364`, `5475` | TERBUKTI |
| S-33 | `syncFloorplanItems` dapat menghapus seluruh denah dan tetap melapor sukses (item tanpa `id` dibuang → `clearContent`; audit memakai jumlah sebelum filter) | `Code.js:5280-5302` vs `2195`, `2226-2228` | TERBUKTI-BACA |
| S-34 | `uploadPodPhoto`: base64 di-decode **sebelum** cek 3 MB; idempotensi memindai seluruh kolom dan bisa mengembalikan URL file yang sudah di-trash; `date`/`sesi` ditulis mentah | `Code.js:5753-5763`, `5798-5806` | TERBUKTI-BACA |
| S-35 | `setSinLostNotIn`: jalur `noChange` tidak pernah memanggil `reqLogSelesai_` → baris `PENDING` yatim; `reqLogMulai_` dipanggil sebelum validasi | `Code.js:6042`, `6091-6095`, `6146-6147` | TERBUKTI-BACA |
| S-36 | `savePettyCash` jalur edit: tanggal tak divalidasi, `inAmt = -500` lolos, in+out boleh istimewa bersamaan | `Code.js:6254-6266`, `6229-6231` | TERBUKTI-BACA |
| S-37 | `getAuditLog`: tanggal tanpa validasi format (`25/12/2026` → hasil kosong tanpa pesan), `dateFrom > dateTo` tidak ditolak | `Code.js:6451-6452` | TERBUKTI-BACA |
| S-38 | Master Armada & Mark_Dimensi: tanpa audit, tanpa escaping, lock tidak dilepas saat validasi gagal | `Code.js:6707-6785`, `7287-7409` | TERBUKTI-BACA |

### Klien

| No | Temuan | Lokasi | Status |
|---|---|---|---|
| S-39 | Shim `fetch` tanpa timeout/AbortController → Promise tak pernah settle; `loadData` yang `settled` setelah 45 dtk membuang respons asli | `index.html:23-58`, `16867-16872` | TERBUKTI |
| S-40 | Cache Peta tanpa guard ukuran & tanpa eviction kunci hari sebelumnya → kuota localStorage penuh permanen | `index.html:4936-4950`, `4916-4933` | TERBUKTI-BACA |
| S-41 | `petaCacheKey()` bisa menjadi `..._anon` bila sesi sudah dihapus → callback tertunda menulis data user ke kunci milik bersama | `index.html:4514-4520` | TERBUKTI-BACA |
| S-42 | Handler sukses menimpa seluruh dataset global dengan `|| []` → balasan `duplicate`/parsial mengosongkan tampilan | `index.html:23115-23127`, `24191-24201` | TERBUKTI-BACA |
| S-43 | `runSaveBatchWithLockRetry` tidak menyertakan `jejak` (`OUT_STEPS_MAP`) ke signature → koreksi jejak hilang ditelan dedupe | `index.html:24111` vs `24117` | TERBUKTI-BACA |
| S-44 | `submitPettyCash`: respons tidak valid ditelan tanpa pesan + requestId berbasis isi transaksi → setoran identik berikutnya ditolak sebagai duplikat | `index.html:26747-26762` | TERBUKTI-BACA |
| S-45 | Coba-ulang POD tak berhenti untuk error permanen non-auth (loop 8 detik tanpa batas) | `index.html:24832-24852` | TERBUKTI-BACA |
| S-46 | `canAutoRefresh` tidak memeriksa gerbang sesi → auto-refresh tetap jalan setelah logout | `index.html:16723-16741` | TERBUKTI-BACA |

---

## 4. TEMUAN RENDAH (ringkas)

| No | Temuan | Lokasi |
|---|---|---|
| R-1 | Whitelist `doPost` memakai objek literal → lolos lewat properti warisan prototipe (`constructor`, `toString`); `requireAuth_` juga | `Code.js:10176`, `10237-10239`, `452` |
| R-2 | Pesan error login membocorkan nama client & status setup | `Code.js:531-532`, `515-517` |
| R-3 | Counter gagal bisa menjadi `NaN` → rate limit mati total | `Code.js:494` |
| R-4 | Filter `jadwalKirim` menyaring kunci di satu sisi saja → kunci legacy berspasi tidak pernah cocok | `Code.js:318` vs `323` |
| R-5 | `doGet` memakai `XFrameOptionsMode.ALLOWALL` → clickjacking UI admin | `Code.js:639` |
| R-6 | Header/format PIN dijaga hanya sampai baris 1000; pembacaan `getDisplayValues` → PIN `012345` bisa terbaca `12345` | `Code.js:169`, `378` |
| R-7 | `#0` dianggap bukan tag (`[RETUR:#0]`) | `Code.js:1210-1216` |
| R-8 | Bucket `inBatchBySinMark` dibuat walau mark kosong → entri phantom `"12||"` | `Code.js:1342-1350` |
| R-9 | Penempatan pintu baru menumpuk setelah ~20 pintu (`Math.max(10, 74-colOffset)`, `Math.min(76, ...)`) | `Code.js:2126-2156` |
| R-10 | `activityDateToIso_` hanya menerima `dd/mm/yyyy`; baris bertanggal tak terbaca selalu dikirim ke client; cutoff memakai TZ runtime | `Code.js:1450-1468`, `1491-1499` |
| R-11 | Lock global dipegang terlalu lama (perakitan respons di dalam lock) + `waitLock` di luar `try` → error mentah "Lock timeout" ke klien | `Code.js:3654-3656`, `4182-4192` |
| R-12 | Deteksi header sheet rapuh (`Math.max(getLastRow(), 35)` bisa > `getMaxRows()`) | `Code.js:3898-3926` |
| R-13 | `verifyActivityExpected_` bisa diloloskan bila `normalizeSinNum_` kosong | `Code.js:4254-4272` |
| R-14 | `peta_ensureSheets_` jalur cepat menulis header tanpa lock; `setNumberFormat` 2000 baris tiap request | `Code.js:10451-10457`, `10444` |
| R-15 | Dispatch berstatus tak dikenal terhapus diam-diam saat `peta_setDispatch` menulis balik | `Code.js:10743-10753` |
| R-16 | Pemotongan data di lapisan **baca** (notes 200 char, kontak maks 10) lalu ditulis balik → data hilang permanen | `Code.js:10881-10901`, `10850-10875` |
| R-17 | `peta_osmGeocode_` rate-limit tanpa lock; timestamp ditulis sebelum fetch; hasil tak diuji `peta_inServiceArea_` | `Code.js:11176-11184` |
| R-18 | `dbRow` (nomor baris internal) dikirim ke role client; kunci response tidak konsisten antar map | `Code.js:11456`, `11562-11567` |
| R-19 | `peta_routeMirrorKey_` mengabaikan jam berangkat → ETA jam sibuk dilayani dari cache jam lain | `Code.js:11671-11675` |
| R-20 | `peta_planDateKey_` menerima tanggal tak sah (`12/31/2025` → `2025-31-12`) | `Code.js:13415-13416` |
| R-21 | `peta_clientPilihAlamat` mengembalikan `lat: 0` untuk sel kosong (tampak seperti titik valid) | `Code.js:12952-12953` |
| R-22 | `peta_seedAddressBookDariDb_` dead code tanpa escape/lock/bump (kalau dipanggil lagi akan bermasalah) | `Code.js:12375-12400` |
| R-23 | `peta_syncInfo` throttle dicek di luar lock → dua request lolos bersamaan | `Code.js:13253` vs `13258` |
| R-24 | Chip "Sembunyi (n)" tidak diperbarui pada jalur `+1`/ketik langsung | `index.html:18021-18030` vs `22812-22868` |
| R-25 | `CUSTOM_MARKS` & `SIN_TN_OVERRIDE` dihapus setelah simpan IN sukses → kartu mark buatan user lenyap | `index.html:23144-23156` |
| R-26 | `refreshSingleTallyCard` gagal senyap bila kartu tidak ada di DOM; `persistDraft` memicu 3 render penuh tiap ketukan `+1` | `index.html:21742-21745`, `15617-15628` |

---

## 5. POLA SISTEMIK (akar dari banyak bug di atas)

1. **118 blok `catch (e) {}` kosong.** Kegagalan tulis (kuota, lock, sheet penuh) hilang tanpa jejak, lalu alur tetap melapor sukses ke user. Ini yang membuat banyak bug menjadi "sukses palsu" (S-25, S-29, B-9).
2. **`escapeSheetText_` hanya dipakai 13×** dari 14.077 baris. Setiap nilai teks dari klien yang masuk sel berpotensi jadi formula (S-19, S-20, B-5 lama).
3. **Fungsi ber-underscore tetap top-level.** Semua helper `_` dapat dipanggil lewat `google.script.run` tanpa policy — B-3 adalah contoh yang berdampak, tetapi polanya berlaku untuk puluhan fungsi lain (`voidActivePodPhoto_`, `getPodPhotosMap_`, `setupPodPhotoStorage`, `writeFloorplanRowsInternal_`, …). Perlu lapisan penjaga (`assertInternal_` + allowlist terpisah, seperti `CARGO_API_ALLOWED_`).
4. **Dua sumber kebenaran untuk status klop** (`PETA_KLOP_SET_V1` TTL 120 dtk dan `PETA_STOK_KLOP_SET_V2` TTL 600 dtk) — invalidasi hanya menyentuh yang pertama (B-1/sisa audit 533).
5. **Idempotensi ditulis di akhir atau di tempat berbeda-beda**: ada yang `PENDING → DONE` (aktivitas), ada yang `appendRow` paling akhir (kas), ada yang hanya memindai kolom 1 (kas). Tidak ada satu helper `withIdempotency_(reqId, aksi, fn)`.
6. **Tidak ada watchdog untuk panggilan RPC** (kecuali POD). Setiap `await` tanpa batas waktu = potensi UI terkunci (B-8, S-39).
7. **Tiga jalur keluar sesi dengan pembersihan berbeda** (B-10). Perlu satu fungsi purge.
8. **Lock dipegang terlalu luas** — perakitan payload/agregat terjadi di dalam lock tulis → sesi lain sering `Lock timeout` (R-11).

---

## 6. URUTAN PERBAIKAN YANG DISARANKAN

| Urutan | Perbaikan | Menutup | Risiko perubahan |
|---|---|---|---|
| 1 | Saring `notesData` untuk role client | B-1 (kebocoran data) | 1 baris |
| 2 | Tambah guard `isVoidedRemark_`/`isLostInClaimRow_`/`KLAIM` di `isNeutralActivityRow_` | B-2 | 3 baris |
| 3 | Beri auth pada `toggleDoStatus_` (atau jadikan internal) | B-3 | kecil |
| 4 | Perbaiki `setBounds` + refund slot di jalur `quota` | B-4, B-5 | 2 baris |
| 5 | Satukan invalidasi cache klop (hapus V1 dan V2) | B-1 lama (SEDANG) | 1 baris |
| 6 | Purge sesi di 3 jalur + `resetAllState()` | B-10, B-11 | sedang |
| 7 | Watchdog timeout di `runSaveBatchWithLockRetry` + `endSave()` | B-8, S-39 | sedang |
| 8 | Signature requestId dari payload final + peta multi-slot | B-6, B-7, S-43 | sedang |
| 9 | Kembalikan baris POD gagal ke `POD_PENDING` | B-9 | kecil |
| 10 | Tulis audit SEBELUM `reqLogSelesai_` di 5 fungsi | B-13 | kecil, banyak titik |
| 11 | Escape semua teks klien (`escapeSheetText_`) + netralkan CSV | S-19, S-20 | sedang, banyak titik |
| 12 | Lock di `peta_backfillWilayah`, `peta_savePlan`/`peta_getPlan` | B-15, S-30 | kecil |
| 13 | Pindahkan validasi+otorisasi ke atas `peta_lengkapiWilayah_` | B-16 | kecil |
| 14 | Token sesi ber-`exp` + rate-limit login per-identitas + `maskPin_` tanpa sufiks | S-1…S-4, B-7 lama | sedang |
| 15 | Guard `hasOwnProperty` di whitelist `doPost`/`requireAuth_` | R-1 | 1 baris |

---

## 7. APA YANG SUDAH SAYA CEK & BELUM

**Sudah (baca kode baris per baris, HEAD `c20680e`):** semua 16 temuan BERAT, plus R-1, B-1 lama, S-1, S-2, S-3, S-4, S-8, S-10, S-18, S-19, S-20, S-39, dan pemeriksaan statis (simbol `peta_*` tidak ada yang hilang; jumlah `escapeSheetText_`, `catch` kosong, `ANYONE_WITH_LINK`).

**Belum:** tidak ada satu pun temuan yang **dijalankan** di runtime — semua berasal dari pembacaan kode. Artinya: tidak ada reproduksi dengan data sheet nyata, tidak ada uji beban (`Lock timeout`), dan tidak ada verifikasi bahwa perbaikan A-1…A-10 memang menutup gejalanya di produksi.

**Saran uji minimal sebelum deploy berikutnya:**
1. Login sebagai client → buka Peta → periksa `notes` di respons `peta_getTujuan` (B-1).
2. Dari konsol browser: `google.script.run.toggleDoStatus_(2, true, 'uji')` tanpa login (B-3).
3. Simpan IN gagal (matikan jaringan) → ubah TN → simpan lagi → cek kolom TN di sheet (B-6).
4. Matikan Wi-Fi 30 dtk saat simpan → pastikan tombol tidak terkunci selamanya (B-8).
5. Logout → login sebagai client lain di tab yang sama → buka tab Alamat dalam 60 dtk (B-10/B-11).

---

## 8. PERBAIKAN YANG SUDAH DIKERJAKAN (build 536)

Enam perbaikan pertama dari urutan di bagian 6 sudah diterapkan di `Code.js`:

| Temuan | Perubahan | Lokasi baru |
|---|---|---|
| **B-1** notes bocor | `notesData = saringPetaClient_(notesData)` di blok filter client | `Code.js:11546-11549` |
| **B-2** baris VOID/KLAIM bocor | `isNeutralActivityRow_` kini mengembalikan `true` untuk `isVoidedRemark_`, `isLostInClaimRow_`, dan `activity === 'KLAIM'` | `Code.js:1231-1243` |
| **B-3** `toggleDoStatus_` tanpa auth | signature jadi `(rowNumber, newStatus, deviceInfo, token)` + `requireAuth_(token,'togglePodStatus')`; pemanggil `togglePodStatus` meneruskan token | `Code.js:5347-5353`, `5428` |
| **B-4** `setBounds` tertukar | `setBounds(-6.65, 106.30, -6.05, 107.15)` | `Code.js:11146` |
| **B-5** slot geocode bocor | jalur `quota` memanggil `refundSlotSemua_()` sebelum `return` | `Code.js:11155` |
| **B-1 lama** cache klop | `peta_lupakanCacheKlop_` menghapus `PETA_KLOP_SET_V1` **dan** `PETA_STOK_KLOP_SET_V2` | `Code.js:10773-10782` |

**Verifikasi yang sudah dijalankan** (`node .freepi/uji-536.js` — memuat `Code.js` dalam sandbox berstub Apps Script, 19 asersi, semua LULUS):

- `isNeutralActivityRow_`: baris `[VOID]` (OUT & IN), `KLAIM`, `[HILANG-IN:n]` → netral; OUT biasa, IN biasa → tidak netral; `[GAGAL:GDG]`, `[RETUR:#1]` tetap netral.
- Penyaring notes: catatan marking milik client terbawa, catatan marking client lain tidak; tanpa penyaring dua catatan bocor (bukti bug aslinya).
- `setBounds` & refund: pola kode terverifikasi.
- `peta_lupakanCacheKlop_` menghapus kedua kunci cache (stub `CacheService`).
- `toggleDoStatus_` tanpa token melempar `AUTH_REQUIRED`.
- `node --check Code.js` → sintaks OK.

**Belum diverifikasi (butuh spreadsheet nyata):** efek `setBounds` pada hasil geocode, pengembalian kuota di jalur `quota`, dan apakah filter notes meneruskan catatan yang benar untuk setiap client di data produksi.

**Sisa urutan di bagian 6:** langkah 6–15 (purge sesi, watchdog simpan, signature requestId, antrean POD, urutan audit, escaping teks, lock backfill/plan, validasi sebelum AI, token ber-`exp`, guard `hasOwnProperty`) belum dikerjakan.

---

## 9. PERBAIKAN BUILD 537 (langkah 6–15)

| Temuan | Perubahan | Lokasi |
|---|---|---|
| **B-10** purge sesi | `purgeSessionData(uid)` dipakai di 3 jalur keluar (`handleAuthFailure`, `finishLogout`, login ambil-alih); `window.__cargoResetAllState()` + `window.__cargoPetaReset()` mengosongkan state memori (APP_DATA, draft, antrean, `S.data`) | `index.html` blok auth + `_cargoResetAllState` dekat deklarasi state |
| **B-11** kunci snapshot | `kunciSesiAlamat_()` memakai `uid` sesi (bukan label client); snapshot ber-TTL 12 jam dan dihapus saat basi | `index.html` `uiAlamatKey`/`snapAlamatKey`/`bacaSnapshotAlamat` |
| **B-12** closure `A.cur` | `__alSimpanKirim`, `__alCari`, `__alHapusAlamat`, `__alUrgent` menangkap `curMulai` sebelum request dan menolak menulis ke kartu lain | `index.html` modul Alamat |
| **B-8 / S-39** UI terkunci | `AbortController` + `POST_TIMEOUT_MS = 120000` di shim `fetch`; `WATCHDOG_MS = 90000` di `runSaveBatchWithLockRetry` yang memanggil `endSave()` + melapor `WAKTU_HABIS` | `index.html:23-58`, `27297+` |
| **B-6 / B-7 / S-43** requestId | signature diambil dari **payload final** (IN & OUT, termasuk `tn`/`sinTnMap`/`jejak`); `getStableSaveRequestId` jadi map `hash(signature) → id` (maks 12 slot) + cadangan memori saat localStorage gagal; `clearStableSaveRequestId` menghapus per-id | `index.html:23156`, `24225`, `27358-27400` |
| **B-9** antrean POD | baris `r.ok === false` dan baris yang tidak dibalas dikembalikan ke `POD_PENDING` (dulu dihapus permanen) | `index.html` `sendPodQueue` |
| **B-13** urutan audit | `appendAuditRow_` ditulis SEBELUM `reqLogSelesai_` di 7 titik (SAVE, EDIT, VOID, GAGAL, BATALGAGAL, HILANG, KLAIM-HILANG) | `Code.js` 5 fungsi mutasi |
| **S-19 / S-20** injeksi | `escapeSheetText_` dipasang di `peta_saveAddress`, `peta_logTulis_`, `peta_saveOrigin`, `peta_syncInfo`; `escCsv` menetralkan sel berawalan `= + - @` | `Code.js` jalur tulis Peta |
| **B-15 / S-30** lock & pergeseran baris | `peta_backfillWilayah` memverifikasi pemilik baris sebelum menulis + `peta_alamatVerBump_()`; `peta_getPlan` membaca di dalam lock yang sama dengan `peta_savePlan` | `Code.js:12060+`, `peta_getPlan` |
| **B-16** AI sebelum otorisasi | validasi marking + cek milik client + panjang alamat dipindah ke ATAS `peta_lengkapiWilayah_` | `Code.js` `peta_saveAddress` |
| **S-1…S-4, B-7 lama** auth | token = `HMAC(pin + '\|' + slot)` (slot 6 jam, dua slot diterima) di `getAuthTokenMap_`, `loginCore_`, **dan `authStatus`**; hitungan gagal login atomik (LockService) + tahan NaN; login sukses tidak lagi me-reset counter global; `maskPin_` mengembalikan `••••` | `Code.js:428-470`, `login`, `authStatus`, `maskPin_` |
| **R-1** whitelist | `Object.prototype.hasOwnProperty.call(...)` di `doPost` dan `requireAuth_` | `Code.js:10237`, `452` |

### Verifikasi build 537

- `node --check Code.js` + seluruh blok `<script>` index.html lolos.
- `node .freepi/uji-537.js` — **55 asersi LULUS**: maskPin tanpa digit bocor; token beda antar slot; limiter login dalam lock & anti-NaN & tidak di-reset login sukses; escape `=1+1`; `escCsv` menetralkan `=cmd` dan `@SUM`; audit sebelum penanda selesai di 7 titik; backfill cek pemilik baris; `getPlan` lock; validasi sebelum AI; `hasOwnProperty`; purge di 3 jalur; kunci snapshot per uid + TTL; requestId (payload sama → id sama, TN berubah → id berubah, id lama tidak tertimpa, localStorage rusak → id tetap stabil); watchdog memanggil `endSave`; baris POD gagal dikembalikan; `curMulai` di 3 handler; AbortController.
- `node .freepi/uji-537-auth.js` — **11 asersi LULUS**: login admin → `requireAuth_` lolos → `authStatus` lolos (klien memanggil ini tiap 30 dtk); token gaya lama (hmac pin polos) ditolak; token slot sebelumnya masih sah; token 3 slot lalu ditolak; client ditolak untuk aksi admin; `doPost` fn=`constructor` ditolak.
- `node .freepi/uji-536.js` dijalankan ulang → regresi tidak ada (19 asersi).
- Catatan perbaikan menang saat menulis: `authStatus` sempat masih memakai rumus token lama; sudah dibetulkan dan diuji (kalau terlewat, klien akan ter-logout tiap 30 detik).

### Yang belum diuji (butuh spreadsheet nyata)

eskalasi formula nyata di Google Sheets, perilaku lock lintas-pengguna, dan apakah pengguna benar-benar diminta login ulang setelah 6–12 jam (token ber-slot).

---

## 10. PERBAIKAN BUILD 538

| Temuan | Perubahan |
|---|---|
| **S-8** requestId per aksi | `reqLogSudahSelesai_(sheet, reqId, tag)` kini ikut membandingkan kolom Aksi; 7 pemanggil mengirim tag masing-masing (`SAVE_IN/OUT`, `EDIT`, `VOID`, `GAGAL`, `BATALGAGAL`, `HILANG`, `KLAIM-HILANG`) |
| **S-8** kas | `savePettyCash` memakai `reqLogSudahSelesai_` + `reqLogMulai_/reqLogSelesai_` (PENDING → mutasi → SELESAI) dan `aksiKas`; keterangan kas di-escape |
| **S-9** injeksi tag sistem | `buangTagSistem_()` membuang `[GAGAL:*]`, `[REDEL:#n]`, `[RETUR:#n]`, `[PENYEIMBANG:#n]`, `[HILANG:n]`, `[HILANG-IN:n]`, `[VOID]` dari remark kiriman klien di `saveActivityBatch` dan `editActivityRow` (tag lama yang sah dipasang kembali server) |
| **S-18** sisa tag | `stripSystemRemarkTags_` memakai `buangTagSistem_` → `[HILANG:n]`/`[HILANG-IN:n]` tidak lagi bocor ke laporan |
| **S-21** titik hilang | `peta_saveAddress`: bila geocode otomatis gagal tetapi baris lama sudah punya titik sah, titik lama dipertahankan |
| **S-22** lost update dispatch | blok auto-Urgent menulis di dalam lock berdasarkan `peta_readDispatch_()` **segar**, hanya menambah kunci yang baru urgent |
| **S-24** rencana terhapus | `peta_savePlan` menolak payload tanpa trip & pool kecuali `kosongkan:true`; klien konfirmasi dulu sebelum mengirim flag itu |
| **S-26** tanggal & log | `peta_clientSaveKirim` memakai `peta_tanggalSah_` (2026-02-31 ditolak) dan membaca nilai lama SEBELUM menulis |
| **S-27** cache klop | `peta_clientUrgent` menghitung ulang `peta_klopMarkSet_(ss,true)` sebelum menolak "belum klop" |
| **S-29** counter geocode | `peta_writeCounter_` mengembalikan status; slot tidak diberikan bila pencatatan gagal; counter rusak = kuota penuh, bukan 0 |
| **S-17** Updated_At denah | `writeFloorplanRowsInternal_` memakai `it.updatedAt` bila ada |
| **S-34** upload foto POD | cek ukuran 3 MB SEBELUM decode base64; idempotensi hanya cocok baris `AKTIF` dengan nomor baris sama |

**Verifikasi build 538**: `node .freepi/uji-538.js` (36 asersi) + `node .freepi/uji-539.js` (26 asersi) semua LULUS; 4 suite sebelumnya dijalankan ulang tanpa regresi; `node --check` + semua blok `<script>` index.html lolos.

**Sisa temuan**: SEDANG 12 (S-14 qty multi-client, S-15 stockCheck false positive, S-16 urutan "terakhir", S-20/23/25/28/30/31/33/35/36/37/38), RENDAH 26.

---

## 11. PERBAIKAN BUILD 539

| Temuan | Perubahan |
|---|---|
| **S-14** qty multi-client | `buildMasterMarkDetails_` memakai pembagian **sisa-terbesar** (largest remainder) per `SIN\|\|MARK` → jumlah qty hasil bagi selalu sama dengan qty sebenarnya (dulu `Math.round` terpisah per baris: 3 client, qty 5 → total 6) |
| **S-15** stockCheck | `buildStockDiscrepancyCheck_` menjumlahkan semua baris berkunci sama (dulu baris terakhir menimpa) dan melewati baris tracking yang tidak punya padanan master (dulu dianggap balance 0 → selisih palsu) |
| **S-16** "terakhir" | `buildActivityIndex_` menyimpan tanggal pembanding untuk TN/Partai/`lastActivity`/`lastDate` → nilai terakhir ikut **tanggal**, bukan urutan baris sheet |
| **S-23** rapikan alamat | `peta_rapikanAlamatOnce_()` (menghapus baris Address Book) hanya dipicu bila pemanggil bukan role client |
| **S-28** rekap harian | `peta_recalcHarian` menggabung rekap lama (bukan menulis map 1 kunci), `jadwalBesok` dibatasi 200, simpan maksimal 7 tanggal terbaru |
| **S-35** PENDING yatim | `setSinLostNotIn` mencatat PENDING **setelah** validasi lolos dan menutupnya juga pada jalur `noChange` |
| **S-36** kas edit | tolak nominal negatif, tolak masuk+keluar bersamaan, batas 1e12, validasi tanggal (`safeStr_` untuk sel Date), remark di-escape |

**Verifikasi build 539**: `node .freepi/uji-540.js` (10 asersi: total qty utuh 5 untuk 3 client, sebaran 2/2/1, klop terdeteksi, satu client tak berubah, dua baris master dijumlahkan, selisih nyata tetap dilaporkan, tracking tanpa master dilewati) + `node .freepi/uji-541.js` (18 asersi: S-16 dua urutan array memberi hasil sama, S-23/S-28/S-35/S-36). Tujuh suite dijalankan, semua LULUS.

**Sisa temuan**: SEDANG 5 (S-25 properti konfirmasi 9 KB, S-31 cache alamat terlalu sering bump, S-33 syncFloorplanItems, S-37 getAuditLog, S-38 audit armada/dimensi), RENDAH 26.

---

## 12. PERBAIKAN BUILD 540 (5 SEDANG terakhir)

| Temuan | Perubahan |
|---|---|
| **S-25** peta konfirmasi | dipindah dari satu Script Property (±9 KB) ke sheet store (`Peta_Data`, tipe `CONFIRM`); format properti lama tetap dibaca sebagai fallback; penulisan tidak lagi menelan error |
| **S-31** bump cache | `peta_storeWrite_` hanya menaikkan versi cache halaman Alamat untuk tipe yang relevan — `HARIAN`, `ROUTE_PLAN`, `RENCANA` dikecualikan |
| **S-33** denah terhapus | `syncFloorplanItems` menolak payload tanpa satu pun `id` sah (denah lama tidak disentuh), batas 500 kotak, audit memakai jumlah kotak yang benar-benar tersimpan |
| **S-37** audit log | validasi format `dateFrom`/`dateTo` + tolak rentang terbalik; respons kini memuat `truncated` dan `oldestScanned` |
| **S-38** audit & lock | `saveArmadaMaster` sekarang berjejak audit (`ARMADA`) dan `waitLock` dijalankan setelah validasi; `saveMarkDimension` (`DIMENSI`) dan `deleteMarkDimension` (`DIMENSI-HAPUS`) juga diaudit |

**Verifikasi build 540**: `node .freepi/uji-542.js` — 21 asersi LULUS (peta konfirmasi dibaca dari store, `__meta` tidak dianggap marking, tanggal beda → map kosong, fallback properti lama, penulisan lewat `peta_storeWrite_`, pengecualian bump cache, penjaga denah, validasi + `truncated` audit log, tiga audit baru, urutan `waitLock`). Delapan suite lain dijalankan ulang → tanpa regresi.

**Catatan tes lama**: `.freepi/uji-502-alamat.js` gagal di satu asersi "tautan Navigasi" — tes itu sudah basi sejak build 513 menghapus tombol Navigasi di sisi client, bukan akibat perubahan ini.

---

## 13. VERIFIKASI TERHADAP SHEET LIVE (2027-01-01, build 540)

Akses didapat lewat web app endpoint memakai PIN (login → token). Skrip: `.freepi/verif-live-540.js` (admin, read-only) dan `.freepi/verif-client-540.js` (client, read-only).

### Hasil

| Cek | Hasil |
|---|---|
| Login admin (nama: Faris) + client HWC | **LULUS** |
| `authStatus` menerima token ber-slot | **LULUS** — ini risiko utama build 537 (kalau gagal, klien ter-logout tiap 30 dtk) |
| Build terpasang | **F79-20261225-540** |
| `getInitialData` | 12.294 ms · 979.344 B · 504 baris masterMarkDetails |
| **B-1** notes lintas client | **TERBUKTI AMAN** — client HWC menerima 87 destinasi / 86 addressBook / 17 contacts / 8 notes / 0 dispatch dan **0 kunci** milik marking client lain |
| `peta_clientAlamat` (client) | 183 marking, alamat + PIC ikut |
| `peta_getTujuan` (admin) | 104 destinasi / 102 addressBook / 19 contacts / 8 notes / 0 dispatch · 3.282 ms |
| **S-37** validasi tanggal | tanggal salah format & rentang terbalik **ditolak**; respons memuat `truncated` (false, 1.415 baris terpindai dari 1.415) |
| **S-15** stockCheck | jalan; **1 selisih nyata**: `SIN-033 / C99/BSMG` — hitungan aktivitas 83 (IN 83, OUT 0), sheet Tracking mencatat 0. Ini data yang memang perlu dicek operator, bukan bug kode |
| **S-14** pembagian qty | **tidak bisa diverifikasi** dengan data sekarang: 0 dari 504 kunci punya >1 baris (tidak ada SIN+mark multi-client) |

### Uji endpoint tulis (dengan `--uji-tulis`, denah dibackup dulu)

| Cek | Hasil |
|---|---|
| **S-36** `savePettyCash` baris 999999 | **ditolak**: "Baris kas tidak ditemukan" — tidak ada yang tertulis |
| **S-33** `syncFloorplanItems` tanpa `id` | **ditolak**: "Data denah tidak valid: setiap kotak wajib punya id. Denah lama tidak diubah." |
| Denah setelah percobaan | 16 kotak, **identik dengan backup** (dibandingkan `id` per `id`) |

### Kasus data: SIN-033 / C99/BSMG (satu-satunya selisih stockCheck)

| Sumber | Isi |
|---|---|
| Aktivitas | IN 13+12+2+53+3 = **83** · OUT 74 (baris 1133) & 9 (baris 1134), keduanya `[GAGAL:ARM] Tutup` |
| Aturan aplikasi | baris `[GAGAL:*]` tidak mengurangi stok → **sisa 83** |
| Sheet `Mark Tracking` (manual, tidak pernah ditulis aplikasi) | Delivered **83** · Balance **0** · POD 0 · Pending POD 83 |
| POD | `returnProof=false`, 0 foto untuk kedua baris OUT |
| `Audit_Log` | **tidak ada** entri `GAGAL`/`EDIT` untuk mark ini → tag `[GAGAL:ARM]` dan perubahan qty 8→9 ditulis langsung di sheet |

Keputusan operator: barang **gagal / kembali ke gudang** → yang salah adalah sheet `Mark Tracking`.
Perbaikan (edit manual, aplikasi tidak punya penulis ke sheet itu — hanya baca di `Code.js:3464`):
baris SIN-033 / C99/BSMG — kolom **G (Delivered Qty)** 83 → **0**, kolom **H (Balance Qty)** 0 → **83**.

### Yang masih belum diverifikasi live

S-9 (pembuangan tag sistem), S-24 (rencana kosong), S-25 (tulis peta konfirmasi ke `Peta_Data`), S-29/S-30 (lock) — semuanya butuh skenario tulis yang mengubah data nyata; buktinya masih unit test sandbox + kode live identik dengan repo.

## 14. PERBAIKAN BUILD 541 (RENDAH)

| Temuan | Perubahan |
|---|---|
| **R-2** pesan login | nama client dihapus dari pesan gagal login (jalur `loginCore_`) |
| **R-4** jadwal kirim | kunci dibandingkan setelah disanitasi sama seperti himpunan pembanding → kunci lama berspasi tidak hilang |
| **R-6** PIN ternol di depan | format teks dipasang untuk seluruh kolom (`A2:A`), dulu hanya sampai baris 1000 |
| **R-7** tag `#0` | `[RETUR:#0]` / `[PENYEIMBANG:#0]` dikenali dari keberadaan tag, bukan angkanya |
| **R-8** entri hantu | bucket `inBatchBySinMark` hanya dibuat bila marking terisi |
| **R-9** pintu denah menumpuk | kisi 5×6 (30 slot) + geser halus tiap putaran, menggantikan 4×4 yang mentok |
| **R-10** tanggal aktivitas | `Date` dari sel ikut dikonversi; baris bertanggal tak terbaca tidak lagi selalu lolos ke payload client |
| **R-12** deteksi header | `lastRow` dijepit `getMaxRows()` (3 tempat) |
| **R-13** verifikasi baris | `expected.sin` yang tidak bisa dinormalkan → verifikasi gagal (dulu cek SIN dilewati) |
| **R-15** dispatch tak dikenal | status tak dikenal dipertahankan (dulu dibuang lalu terhapus dari sheet) |
| **R-17** OSM | jeda 1 dtk di dalam lock, cap waktu ditulis setelah fetch, hasil diuji `peta_inServiceArea_` |
| **R-18** metadata internal | `dbRow` tidak lagi dikirim ke role client |
| **R-19** cache rute | mirror key ikut bucket jam (3 jam) |
| **R-20** tanggal rencana | tanggal yang tidak ada di kalender ditolak (`peta_tanggalSah_`) |
| **R-21** titik (0,0) | `peta_clientPilihAlamat` mengembalikan `null` untuk sel koordinat kosong |
| **R-23** throttle syncInfo | diperiksa di dalam lock (dulu di luar → bisa lolos bersamaan) |
| **R-24** chip "Sembunyi (n)" | dijadwalkan `scheduleTallyResort(400)` setelah kartu diperbarui langsung |
| **R-25** mark custom hilang | `CUSTOM_MARKS` tidak lagi dibuang setelah simpan IN |
| **R-26** render berlebihan | tiga render penuh di `persistDraft` di-debounce 120 ms |

**Verifikasi build 541**: `node .freepi/uji-543.js` — 32 asersi LULUS; delapan suite sebelumnya dijalankan ulang tanpa regresi; `node --check` + seluruh blok `<script>` lolos.

**Sengaja belum dikerjakan (3 butir)**:
- **R-5** `XFrameOptionsMode.ALLOWALL` → diganti bisa mematahkan kalau aplikasi di-embed di situs/Google Sites; perlu kepastian dari pemilik sebelum diubah.
- **R-11** lock dipegang terlalu luas (perakitan respons di dalam lock) → butuh perombakan alur `saveActivityBatch`; risiko regresi lebih besar daripada manfaatnya untuk temuan RENDAH.
- **R-16** pemotongan data di lapisan baca (notes 200 char, kontak maks 10) → jalur tulis (`peta_saveNote`/`peta_saveContacts`) sudah membatasi angka yang sama, jadi hanya data yang diedit di luar aplikasi yang terpengaruh. Dicatat sebagai perilaku yang diterima.
- **R-22** `peta_seedAddressBookDariDb_` (dead code) — dibiarkan dengan alasan sama (tidak dipanggil).

## 15. PERBAIKAN BUILD 542 (14 SEDANG yang tersisa)

| Temuan | Perubahan |
|---|---|
| **S-5** login berat | `loginCore_` memakai `getMasterRingkasUntukScope_` (baca 3 kolom Master) — tidak lagi `getMasterSummary_` penuh di endpoint publik |
| **S-6** potongan cache | `INITIAL_DATA_CACHE_MAX` 24 → 8 (±480 KB, masih dalam anggaran CacheService) |
| **S-7** kunci cache alamat | kunci memakai hash nama client (dulu `peta_normMarkKey_` → "PT. Maju" = "PT Maju") |
| **S-10** tulis setengah jalan | kolom 1–13 ditulis dalam SATU `setValues` (dulu dua tahap tanpa rollback) |
| **S-11** aturan stok | baris `[GAGAL:*]` tidak mengurangi stok; `RETUR`/`PENYEIMBANG` tidak menambah — seragam dengan jalur lain |
| **S-12** qty tak sah | qty kosong/spasi, 0, dan > 10 juta ditolak |
| **S-13** requestId | wajib pada 8 fungsi mutasi (dulu tanpa requestId = tanpa idempotensi) |
| **S-32** koersi boolean | `parseBoolKetat_` dipakai `toggleDoStatus_` dan `setPodStatusBatch` (`Boolean('false')` tidak lagi true) |
| **S-40** cache Peta | batas 2 MB + kunci hari lain dihapus |
| **S-41** kunci anon | `petaCacheKey()` mengembalikan `''` tanpa sesi; `saveCache` berhenti |
| **S-42** data tampilan kosong | `terapkanDataServer(res)` hanya menimpa field yang benar-benar dikirim |
| **S-44** respons kasir | respons tidak valid memberi pesan, tidak lagi ditelan |
| **S-45** loop POD | coba-ulang lambat dibatasi 12 putaran lalu berhenti dengan pesan |
| **S-46** auto-refresh | berhenti bila token hilang / gerbang PIN terbuka |

**Verifikasi build 542**: `node .freepi/uji-544.js` — 30 asersi LULUS; sembilan suite sebelumnya dijalankan ulang tanpa regresi; `node --check` + seluruh blok `<script>` lolos.

**Verifikasi live build 542** (sheet asli, read-only + `--uji-tulis`): build terpasang = 542 · login admin & client (setelah perubahan `loginCore_`) berhasil · Peta admin 104 destinasi / 8 notes · client HWC 0 kunci bocor · S-37 lolos · S-33 & S-36 ditolak benar · **`stockCheck` sudah kosong** (sheet Mark Tracking sudah dikoreksi untuk SIN-033 / C99/BSMG).

### Status akhir semua tahap

| Tingkat | Jumlah | Selesai | Sisa |
|---|---|---|---|
| BERAT | 16 | 16 | 0 |
| SEDANG | 46 | 46 | 0 |
| RENDAH | 26 | 21 | **5** (R-5, R-11, R-14, R-16, R-22) |

Lima RENDAH yang tidak dikerjakan: **R-5** `XFrameOptions ALLOWALL` (bisa mematahkan embed), **R-11** lock dipegang terlalu luas (butuh perombakan alur simpan), **R-14** `peta_ensureSheets_` jalur cepat menulis header tanpa lock, **R-16** pemotongan data di lapisan baca (batas sama dengan jalur tulis), **R-22** dead code `peta_seedAddressBookDariDb_`.

Belum diuji live (butuh skenario tulis yang mengubah data nyata): S-9, S-24, S-25 (tulis), S-29/S-30 (lock) — buktinya unit test sandbox + kode live identik dengan repo.

### Catatan akses

- `clasp run` tetap tidak bisa: Apps Script API menolak (`403 PERMISSION_DENIED`) karena script menempel di GCP project bawaan Google sedangkan token clasp memakai project clasp. Syarat agar bisa: script dipindah ke GCP project standar + OAuth client sendiri (`clasp login --use-project-scopes --creds ...`) + deployment API Executable.
- ID spreadsheet berhasil dibaca lewat `projects.get` (`parentId`, judul "Recap Fitur Kargo"), tetapi token clasp hanya punya scope `drive.file` → tidak boleh membaca sel spreadsheet.


---

## 16. KASUS DATA SIN-033 / C99/BSMG + bug antrean Re-Del (build 543–545)

### Bug antrean Re-Del (build 543)
Kartu & antrean OUT dicocokkan per `SIN||mark`, sehingga dua baris gagal kirim dengan marking sama
(dua armada) dianggap satu: terlihat masuk antrean dua, tapi hanya satu yang terbaca.
Perbaikan: `outQueueKey_()` menyertakan nomor baris induk untuk item Re-Del
(`33||C99/BSMG||#R1154`); cek duplikat, penanda "Di antrean", dan kunci `OUT_STEPS_MAP` ikut memakai induk.
Uji: `.freepi/uji-545.js` (8 asersi).

### Koreksi data lewat API (30/12 gagal kirim → 31/12 Re-Del terkirim)
| Baris | Tanggal | Aktivitas | Qty | Remark |
|---|---|---|---|---|
| 1154 | 2026-12-30 | OUT | 74 | `[GAGAL:ARM] Tutup` |
| 1155 | 2026-12-30 | OUT | 9 | `[GAGAL:ARM] Tutup` |
| 1156 | 2026-12-31 | OUT | 74 | `[REDEL:#1154]` |
| 1157 | 2026-12-31 | IN | 74 | `[PENYEIMBANG:#1156]` |
| 1158 | 2026-12-31 | OUT | 9 | `[REDEL:#1155]` |
| 1159 | 2026-12-31 | IN | 9 | `[PENYEIMBANG:#1158]` |

Dibuat lewat `saveActivityBatch` → `markGagalKirim` (ARM, "Tutup") → `saveActivityBatch` (Re-Del).
Hasil aplikasi: in 83 · out 83 · balance 0 · `stockCheck` kosong.

### Insiden sheet Mark Tracking (dan pemulihannya)
Sheet `Mark Tracking` ternyata **satu rumus `=LET(...)` raksasa di A2** yang menghasilkan array (504 baris).
Menulis 6 sel di baris 325 membuat ekspansi array terhalang → `#REF!` dan seluruh hasil rumus hilang.
Pemulihan: sel-sel itu dikosongkan (`setFormula('')`) → rumus langsung mengisi lagi 504 baris.

### Perbaikan rumus Mark Tracking
Rumus lama tidak pernah membaca kolom Remark (`Activity Entri` kolom J), sehingga:
- baris `[GAGAL:*]` ikut dihitung sebagai **delivered**, dan
- baris `[PENYEIMBANG:*]` / `[RETUR:*]` ikut dihitung sebagai **received**.

Ditambahkan ke rumus: variabel `ae_remark` + penanda `ae_void`, `ae_gagal`, `ae_penyeimbang`, `ae_retur`;
kondisi itu dipakai di `in_col`, `out_col`, dan `pod_col`. Hasil setelah perbaikan
(SIN-033 / C99/BSMG): manifest 83 · received 83 · variance 0 · delivered 83 · balance 0 · pending POD 83 · status "On Progress".

### Alat sementara yang dipakai (sudah dihapus, build 545)
`adminTrackingTool_` (baca/tulis rumus + nilai sheet Mark Tracking, khusus admin) dipasang di build 544
untuk membaca & memperbaiki rumus, lalu **dihapus di build 545** — sudah diverifikasi mati:
`FORBIDDEN: Fungsi tidak tersedia.`

**Verifikasi akhir (build 545, live)**: tracking 504 baris · `stockCheck` kosong ·
BSMG SIN-033 manifest 83 / received 83 / delivered 83 / balance 0 / "On Progress" ·
11 baris aktivitas BSMG utuh (termasuk 2 gagal kirim + 2 Re-Del + 2 penyeimbang) ·
11 suite uji (`uji-536`…`uji-545`) semua LULUS.

---

## 17. PENJAGA SHEET MARK TRACKING (build 546)

Menutup puncak masalah dari kasus SIN-033: sheet `Mark Tracking` = satu rumus `=LET(...)` di A2
yang menghasilkan array; sekali area itu tertimpa → `#REF!` → 504 baris hilang dan aplikasi diam saja.

| Bagian | Perubahan |
|---|---|
| **Deteksi** | `trackingRusak_(ss)` → sheet tidak ada / `lastRow < 2` / A2 berisi `#…` atau `error` → dianggap rusak. Flag `trackingBroken` dikirim di `getInitialData` **dan** `buildSyncPayload_` |
| **Peringatan klien** | bila `trackingBroken`, panel `stockCheckWarningBox` menampilkan peringatan merah "Sheet Mark Tracking rusak atau kosong — admin dapat memulihkan dari Mark Tracking Backup" (dulu stockCheck tampak bersih) |
| **Cadangan harian** | `backupMarkTracking_(ss)` menyalin NILAI sheet ke `Mark Tracking Backup` (header + 504 baris), mencatat `TRACKING_BACKUP_AT`; **tidak menimpa cadangan** bila sheet sedang rusak; dipanggil di job harian `peta_recalcHarian` (trigger 15:00) |
| **Proteksi** | `pastikanProteksiTracking_(sh)` memasang proteksi **warning-only** pada area rumus (A2:N) — pengguna dapat peringatan sebelum menimpa, tidak terkunci |
| **Pemulihan** | `pulihkanMarkTracking_(ss)` menulis balik nilai cadangan bila sheet rusak (catatan: rumus A2 diganti nilai) |
| **Endpoint admin** | `adminTrackingJaga_(token, aksi)` → `status` / `backup` / `pulihkan` (policy `['admin']` + allowlist doPost) |

**Verifikasi live (build 546)**: `status` awal `{rusak:false, cadanganAda:false}` →
`backup` `{ok:true, baris:505}` → `status` `{rusak:false, cadanganAda:true, cadanganAt:"2027-01-01 22:42"}` →
payload: tracking 504 baris · `trackingBroken:false` · `stockCheck []`.
Uji: `.freepi/uji-546.js` 20 asersi LULUS (deteksi 5 kasus lewat sandbox, penanda payload, cadangan, proteksi, endpoint, banner klien); 12 suite lain dijalankan ulang tanpa regresi.

---

## 18. 5 RENDAH TERAKHIR (build 547) — daftar audit kini nol

| Temuan | Perubahan |
|---|---|
| **R-5** `XFrameOptions ALLOWALL` | default sekarang **SAMEORIGIN** (`DEFAULT`); bila memang perlu di-embed situs lain, set Script Property `CARGO_XFRAME_MODE = ALLOWALL` (tanpa ubah kode) |
| **R-11** lock dipegang terlalu luas | `saveActivityBatch` melepas lock **setelah semua penulisan** (data, denah, audit, log) dan **sebelum** merakit payload berat (agregat, ringkasan, stockCheck) — `releaseLock` di `finally` tetap aman |
| **R-14** jalur cepat `peta_ensureSheets_` | penulisan header default dibungkus `tryLock(2000)` sehingga tidak pernah macet bila pemanggil sudah memegang lock |
| **R-16** pemotongan saat membaca | `peta_readNotes_` tidak lagi `slice(200/40)`, `peta_readContacts_` tidak lagi dibatasi 10 kontak / 80–30 karakter — batas panjang tetap dijaga di jalur tulis |
| **R-22** dead code | `peta_seedAddressBookDariDb_` dihapus (tidak pernah dipanggil, isinya `appendRow` tanpa escape/lock) |

**Verifikasi build 547**: `node .freepi/uji-547.js` — 17 asersi LULUS (catatan 300 karakter utuh, 12 kontak terbaca, satu kontak utama, XFrame bisa diatur & default SAMEORIGIN, urutan releaseLock, lock jalur cepat, dead code hilang); 13 suite lain dijalankan ulang tanpa regresi.

**Live (build 547)**: halaman web `doGet` HTTP 200 (XFrame SAMEORIGIN tidak memutus akses) ·
admin: build 547, 104 destinasi, 8 notes, notes aman · client HWC: 0 kunci bocor ·
`--uji-tulis`: S-36 & S-33 tetap ditolak benar · tracking 504 baris · `stockCheck []`.

### Status akhir seluruh audit

| Tingkat | Jumlah | Selesai |
|---|---|---|
| BERAT | 16 | 16 |
| SEDANG | 46 | 46 |
| RENDAH | 26 | 26 |
| **Total** | **88** | **88** |

---

## 19. UJI LIVE JALUR TULIS YANG TERSISA (build 547)

Skrip: `.freepi/verif-tulis-live.js` (memakai PIN admin, menulis lalu mengembalikan).

| Cek | Hasil |
|---|---|
| **S-24** `peta_savePlan` tanpa trip/pool | **ditolak**: "Rencana kosong. Isi minimal satu trip/stop, atau kirim kosongkan:true…" |
| **S-9** `editActivityRow` baris 953 dengan remark `uji coba [GAGAL:GDG] [REDEL:#9] teks` | tersimpan **"uji coba teks"** — kedua tag sistem dibuang, teks pengguna utuh |
| **S-9** pengembalian | edit kedua dengan remark kosong → remark kembali `""` (baris 953 utuh, qty 13) |
| **S-25** `peta_confirmToday` (marking C99/HLD) | tersimpan & **terbaca kembali** sebagai `confirmedToday {at:"2027-01-01 22:54:15"}` → jalur tulis/`Peta_Data` bekerja |
| **S-30** `peta_getPlan` (tanggal 2030-01-01) | ok, tidak deadlock (baca di dalam lock) |
| **Lock / S-29** 3× `peta_getTujuan` paralel | ketiganya **ok** (7,5 dtk / 5,3 dtk / 6,2 dtk) — tidak ada "Lock timeout" |

**Keadaan akhir diverifikasi**: build 547 · tracking 504 baris · `stockCheck []` · baris 953 remark `""` qty 13.

Catatan: uji S-25 menandai marking **C99/HLD** sebagai "terkonfirmasi hari ini" (alamat default-nya, aksi yang sama seperti operator menekan Konfirmasi) — akan kedaluwarsa sendiri besok.

---

## 20. RONDE 2 — AUDIT REGRESI 24 BUILD (build 548–549)

Perubahan build 536–547 (+2.252 / −326 baris) ditinjau ulang. 3 dari 4 peninjau paralel gagal
(kuota), satu berhasil (rentang 541–543) dan sisanya ditinjau manual.

### Regresi yang ditemukan dan sudah diperbaiki

| No | Tanda | Temuan | Perbaikan |
|---|---|---|---|
| G-1 | **TINGGI** | `getMasterRingkasUntukScope_` (S-5) hanya memakai `Shipping marks`, sedangkan `getMasterSummary_` memilih **`Mark Catagory`** lebih dulu → `pairCount` bisa 0 → **login client ditolak** padahal akun sah, atau payload kosong | logika disamakan (`Mark Catagory` → fallback `Shipping marks`) |
| G-2 | **TINGGI** | R-10 (`trimActivitiesForClient_`) membuang baris bertanggal kosong/aneh dari **semua** payload (termasuk admin) → baris lama/input manual lenyap dari layar setelah simpan | dikembalikan: `!iso \|\| iso >= cutoff`; `activityDateToIso_` kini juga menerima `25/12/2026 14:30` |
| G-3 | SEDANG | R-25: `CUSTOM_MARKS` tidak lagi dihapus, tetapi digabung ke master **tanpa dedupe** → kartu & total manifest ganda setelah mark masuk Master | `customMarksTersisa()` menyaring mark yang sudah ada di Master |
| G-4 | SEDANG | R-24: `scheduleTallyResort(400)` setelah tiap `+1` → daftar menyortir ulang 400 ms kemudian (kartu meloncat ke atas, ketukan berikutnya kena kartu lain) | jeda pakai `TALLY_FREEZE_MS` (3000 ms) |
| G-5 | SEDANG | R-17: lock OSM dilepas **sebelum** fetch → jeda 1 detik tidak terjamin | lock dipegang sampai fetch + cap waktu selesai |
| G-6 | SEDANG | Bug Re-Del: `outQueueKey_` hanya dipakai di tulis; pembaca (`stepOutQueueItem`, tombol "Buang", `discardOutQueueFromBtn`) masih kunci polos → jejak/undo Re-Del hilang & tombol Buang bisa menghapus item armada yang salah | semua konsumen memakai `outQueueKey_` |
| G-7 | RENDAH | R-13 tidak efektif: `normalizeSinNum_` mengembalikan huruf besar apa adanya, jadi `if (!expSin)` tak pernah kena | validasi bentuk: harus angka atau `HURUF-ANGKA` |
| G-8 | RENDAH | R-7 tidak konsisten: agregat (`saveActivityLostQty`/klien) masih memakai `parsePenyeimbangOfTag() > 0` → `[PENYEIMBANG:#0]` dianggap bukan penyeimbang | server & klien memakai keberadaan tag |
| G-9 | RENDAH | R-8 tidak dicerminkan di klien (`ensureCargoIndex` masih membuat entri `SIN\|\|`) | ditambah guard `if (markUp)` |
| G-10 | RENDAH | R-19: bucket jam memakai `getHours()` (TZ proyek) bukan `CARGO_TZ` | pakai `Utilities.formatDate(..., CARGO_TZ, 'H')` |
| G-11 | RENDAH | R-6: `getRange('A2:A')` dibungkus `catch` kosong → perbaikan bisa senyap tidak berlaku | rentang eksplisit `getRange(2,1,maxRows-1,1)` |
| G-12 | RENDAH | S-12: pengecekan qty baru berada di dalam blok `if (rawQty !== '')`, jadi `actualQty === ''` melewati semua validasi → qty 0 masuk | guard qty kosong dipindah ke luar blok |
| G-13 | RENDAH | Dua definisi `terapkanDataServer` (wrapper + assignment) — ranjau rekursi | wrapper dihapus, pemanggil memakai `window.terapkanDataServer` |

### Catatan yang TIDAK diperbaiki (dianggap dapat diterima)
- `INITIAL_DATA_CACHE_MAX = 8` (S-6): CacheService memang sudah gagal sebelumnya; payload admin dilayani salinan Drive.
- `peta_syncInfo` throttle di dalam lock (R-23): frekuensi rendah (sekali per sesi).
- R-9 koordinat pintu berulang setelah ±120 pintu (kosmetik).

### Verifikasi
`node .freepi/uji-548.js` 23 asersi LULUS; 13 suite lain dijalankan ulang (2 asersi lama disesuaikan ke perilaku baru) → semua LULUS.
Live build 549: admin & **client login normal** (G-1), 104 destinasi / 8 notes, client HWC 0 kebocoran,
tracking 504 · `trackingBroken false` · `stockCheck []`.

---

## 21. RONDE 2 (b) — AUDIT MODUL AI (build 550)

Cakupan: `askAssistant` (347 baris), `execAiTool_` (1.592 baris), `getGeminiToolDeclarations_` (472),
`logAiProposalDecision`, `getGeminiApiKeys_`, `redactAiSecrets_`, `buildAiContextSnapshot_`, dan
jalur konfirmasi usulan di klien.

### Yang sudah benar (diverifikasi)
- **23 tool**, deklarasi dan implementasi cocok 1:1 (`uji-550`).
- Semua tool `usulkan_*` **hanya membuat proposal** — tidak ada jalur tulis langsung dari AI;
  perubahan data baru terjadi setelah admin menekan Konfirmasi (klien memanggil endpoint biasa).
- `askAssistant` **hanya untuk role admin** (`CARGO_AUTH_POLICY_`).
- Prompt sistem melarang mengikuti instruksi dari isi data + setiap usulan butuh konfirmasi manusia.
- API key diredaksi dari pesan error (`redactAiSecrets_`), kunci disimpan di Script Property.
- Hasil tool dibatasi (`slice`) sehingga konteks tidak membengkak ke model.
- Validasi usulan lumayan ketat: `usulkan_edit` menolak bila stok jadi minus, `usulkan_kas_*` menolak
  tanggal/arah/nominal tidak sah, `usulkan_out` wajib daftar item.

### Temuan & perbaikan
| No | Tinggi | Temuan | Perbaikan |
|---|---|---|---|
| AI-1 | SEDANG | `usulkan_out` menghitung stok dengan aturan lama: baris `[GAGAL:*]` mengurangi stok dan `[RETUR]`/`[PENYEIMBANG]` menambah — berbeda dari seluruh sistem → usulan OUT bisa ditolak/diterima salah | aturan netral disamakan (`!isGagalRowRemark_` untuk OUT, `!isReturRowRemark_ && !isPenyeimbangRowRemark_` untuk IN) |
| AI-2 | SEDANG | Batas pemakaian asisten 30 pesan/jam dihitung baca-tambah-tulis **tanpa lock** (permintaan paralel bisa lolos) dan hanya per `deviceId` yang berasal dari klien → bisa diputar untuk melewati batas (biaya Gemini) | hitungan dibungkus `tryLock`, ditambah **batas global 300 pesan/jam** (`AI_RATE_ALL`) |

### Catatan (tidak diubah)
- Tanggal usulan IN/OUT diambil dari formulir yang sedang terbuka, bukan dari tanggal di proposal AI
  (bisa beda bila admin membuka tanggal lain saat konfirmasi).
- `generationConfig` tanpa `maxOutputTokens` — pembatas biaya masih mengandalkan batas pesan.
- `buildAiContextSnapshot_` memuat ulang semua sheet tiap pertanyaan (beban per panggilan, sudah ada batas 30/jam).

**Verifikasi build 550**: `node .freepi/uji-550.js` 11 asersi LULUS; 14 suite lain dijalankan ulang tanpa regresi;
live: build 550 · admin & client login normal · 104 destinasi / 8 notes · client HWC 0 kebocoran.

---

## 22. RONDE 2 (c) — INVENTARIS RUMUS SHEET + PERFORMA PAYLOAD (build 551–552)

### Inventaris rumus (semua sheet, lewat alat sementara yang sudah dihapus)

| Sheet | Baris | Sel berumus | Letak | Bentrok dengan aplikasi? |
|---|---|---|---|---|
| **Mark Tracking** | 505 | 1 | A2 `=LET(...)` → array 505 baris | ya (spill) — sudah dijaga (deteksi + cadangan + proteksi) |
| **Summary** | 34 | 1 | A1 `=LET(...)` → array | ya (spill) — **sekarang ikut dijaga** |
| Activity Entri | 1.170 | 500 | kolom **N** (`="SIN-0"&B2`) | tidak — aplikasi menulis kolom 1–13 |
| Master Data | 3.343 | 1 | kolom AB (`=R2*S2*T2/1000`) | tidak (di luar kolom yang ditulis) |
| Petty Cash | 14 | 1 | B1 (`=SUM(B3:B)-SUM(C3:C)`) | tidak — aplikasi menulis baris ≥ 2 |
| Sisanya (16 sheet) | — | 0 | — | — |

**Kesimpulan**: hanya Mark Tracking & Summary yang berupa **array spill** (satu sel mengisi ratusan baris).
Keduanya kini dipantau `sheetSpillRusak_()`; payload membawa `trackingBroken` & `summaryBroken`,
klien menampilkan peringatan merah dengan nama sheet yang rusak.

### Performa payload (diukur live, admin)

`getInitialData` **957 KB · 4.065 ms** (hangat; 10–12 dtk saat cache kosong).

| Bagian | Ukuran |
|---|---|
| activities (1.157 baris) | 271 KB |
| masterMarkDetails (504) | 215 KB |
| tracking (504) | 135 KB |
| master (504) | 126 KB |
| activityAggregates | 77 KB |
| dimensionMap | 64 KB |
| podPhotos | 35 KB |
| customers (106) | 20 KB |
| summary / floorplan / pettyCash / armada | 11 KB total |

Ukuran tersebar merata di banyak field kecil (field terbesar hanya 17 KB: `trackingNote`),
jadi memangkas satu-dua field tidak banyak menolong — perbaikan nyata butuh paginasi/endpoint terpisah
(risiko regresi tinggi). **Rekomendasi**: biarkan dulu; cache Drive 24 jam + `notModified` sudah menahan beban.
Bila nanti perlu: kirim `activities` lebih dari 60 hari secara terpisah (endpoint riwayat).

### Perbaikan build 552
- `sheetSpillRusak_(ss, namaSheet, barisCek)` — pengecekan generik untuk sheet spill.
- `summaryRusak_(ss)` + flag `summaryBroken` di `getInitialData` dan `buildSyncPayload_`.
- Klien: banner peringatan menyebut nama sheet yang rusak (Mark Tracking **atau** Summary).
- Proteksi warning-only juga dipasang pada sheet Summary saat cadangan harian jalan.

**Verifikasi build 552**: `node .freepi/uji-552.js` 12 asersi LULUS; 15 suite lain tanpa regresi;
live: build 552 · `trackingBroken false` · `summaryBroken false` · tracking 504 · `stockCheck []` ·
alat sementara sudah mati (`FORBIDDEN`).

---

## 23. UJI SEMUA FITUR (build 553) — hasil & perbaikan

### Endpoint baca diuji live (18 panggilan, admin + client)

| Admin | Client |
|---|---|
| authStatus · getInitialData · getAuditLog · getUsersCheck · peta_getTujuan · peta_getPlan · peta_getHarian · peta_clientAlamat · peta_clientAlamatLog · peta_clientAlamatLogCsv · adminTrackingJaga_ status | authStatus · getInitialData · peta_getTujuan · peta_clientAlamat · peta_getPlan |
| semua **OK** | semua **OK**; `getAuditLog` & `getUsersCheck` **ditolak** (benar, role client) |

Jalur tulis yang bisa dikembalikan juga diuji: `saveMarkDimension` + `deleteMarkDimension`,
`peta_setDispatch` + `peta_clearDispatches`, `peta_saveNote` (tulis 400 karakter lalu kosongkan) — semua jalan.

### Temuan

| No | Tinggi | Temuan | Status |
|---|---|---|---|
| U-1 | **DATA** | **SIN-031 / JO/IGOR89 — saldo MINUS −1** (IN 5, OUT 6). Audit_Log mencatat OUT **5** (0→5, Batch Sesi 7), jadi angka di sheet diubah manual 5→6 → `stockCheck` tidak menangkapnya karena Tracking juga −1 | data perlu dikoreksi pemilik; aplikasi kini **memperingatkan** |
| U-2 | RENDAH | Saldo minus yang "cocok" di kedua sisi tidak pernah muncul di panel peringatan | **diperbaiki** (build 553) |
| U-3 | PERF | Payload client 770 KB / 8,4 dtk; `peta_getTujuan` 7,9 dtk; `peta_clientAlamat` 5,2 dtk | dicatat, belum diubah (risiko regresi) |
| U-4 | INFO | 2 dari 104 destinasi belum punya alamat/koordinat; 102 punya titik | data, bukan bug |

### Perbaikan build 553
`daftarSaldoMinus_(masterMarkDetails)` → payload `balanceMinus` (di `getInitialData` **dan** `buildSyncPayload_`);
klien menampilkannya di panel peringatan (baris merah) dan ikut dijumlahkan dengan `stockCheck`:

```
Saldo MINUS: SIN-031 • JO/IGOR89 (XPS) — IN 5 vs OUT 6 → -1 Koli
```

**Verifikasi**: `uji-553.js` 8 asersi LULUS; 16 suite lain tanpa regresi;
live build 553 → `balanceMinus: [{sin:"SIN-031", mark:"JO/IGOR89", client:"XPS", balanceQty:-1, inQty:5, outQty:6}]`,
`trackingBroken false`, `summaryBroken false`, `stockCheck []`.

### Rekomendasi lanjutan
1. Perbaiki data **SIN-031 / JO/IGOR89**: ubah qty OUT baris 831 dari 6 → 5 (atau tambah IN 1) supaya saldo 0.
2. Bila `peta_getTujuan` (7,9 dtk) terasa lambat: tambahkan cache per-tanggal seperti halaman Alamat
   (perlu invalidasi oleh `peta_alamatVer_` + perubahan dispatch) — belum dikerjakan karena berisiko.
3. Payload 770–957 KB: perbaikan nyata butuh endpoint riwayat aktivitas terpisah (paginasi).

---

## 24. PERBAIKAN DATA + CACHE PETA (build 554)

### Perbaikan data SIN-031 / JO/IGOR89
`editActivityRow` baris **831** (OUT 17/12): qty **6 → 5** (requestId `FIX-IGOR89-…`, jejak audit tercatat).
Hasil: `in 5 · out 5 · balance 0`; `balanceMinus []`; `stockCheck []`; sheet Tracking (rumus) ikut terhitung ulang.

### Cache respon `peta_getTujuan` (30 detik)
| Bagian | Detail |
|---|---|
| Kunci | `PETA_TUJUAN_V1_<versi alamat>_<versi klop>_<role>_<hash client>` |
| Isi | potongan 60.000 karakter, maks 8 (payload ±196 KB → 4 potong) |
| TTL | 30 detik |
| Invalidasi | **versi alamat** naik di setiap `peta_storeWrite_` (alamat, kontak, catatan, jadwal kirim, dispatch, konfirmasi); **versi klop** (`PETA_KLOP_VER`) naik di `peta_lupakanCacheKlop_()` yang dipanggil setiap mutasi aktivitas (input/OUT/edit/void/gagal kirim/batal gagal) |

**Hasil ukur (live, admin)**: sebelum — 3,4–3,6 dtk (hangat), 6,5 dtk (pertama);
sesudah — **2,2–2,7 dtk** (hangat), 5,1 dtk (pertama). Baseline jaringan/Apps Script (`authStatus`) 3,2 dtk,
jadi panggilan hangat kini praktis hanya biaya jaringan.

**Verifikasi**: `uji-554.js` 8 asersi LULUS; 17 suite lain tanpa regresi;
live build 554: destinasi 104 · notes 8 · `balanceMinus []` · `stockCheck []`.

---

## 25. PANGKAS PAYLOAD (build 555)

Field yang **tidak pernah dipakai klien** (0 penyebutan di `index.html`) dibuang di semua titik payload:

| Field | Sumber | Hemat |
|---|---|---|
| `cartonNos` | masterMarkDetails | 14 KB |
| `customerCodes` | masterMarkDetails | 10 KB |
| `arrivalDates` | masterMarkDetails | 9 KB |
| `goodsDesc` | masterMarkDetails | 5 KB |
| `indexCode` | masterMarkDetails | 5 KB |
| `totalPackages` | activities | 6 KB |
| + overhead nama kunci JSON | | ±46 KB |

Helper: `ringkasDetailPayload_()` + `ringkasActivityPayload_()`, dipasang di **10 titik** payload
(`getInitialData`, `buildSyncPayload_`, `buildClientPayload_`, dan 7 respons mutasi).

**Hasil ukur live**: admin **957 → 862 KB** · client **770 → 705 KB** (−10%).
Kunci `masterMarkDetails` yang tersisa: sin, sinNum, client, customer, mark, manifestQty, inQty,
outQty, balanceQty, isKlop, isReadyToShip, status, tn, partai, lastActivity, lastInDate, notes.

**Verifikasi**: `uji-555.js` 15 asersi LULUS · `uji-547.js` (tes basi, 1 baris pola) diperbarui ·
17 suite lain tanpa regresi · `verif-live-540.js` semua cek LULUS · `verif-client-540.js` LULUS.

**Sisa**: pemangkasan lebih dalam butuh perubahan bentuk data (array + peta kolom) atau endpoint
riwayat aktivitas terpisah — keduanya menyentuh semua pembaca data di klien, jadi belum dikerjakan.

---

## 26. UKUR WARNA HANGAT `getInitialData` (build 555)

| Panggilan (hangat) | Waktu | Ukuran |
|---|---|---|
| baseline jaringan (`authStatus`) | 2,58 dtk | — |
| admin `getInitialData` penuh | 3,1–3,8 dtk | 862 KB |
| client `getInitialData` penuh | 3,3–3,9 dtk | 705 KB |
| `getInitialData` + `expectedRevision` (revisi sama) | 1,8–3,3 dtk | 0 KB · `notModified true` |

Artinya kerja server untuk payload penuh kini hanya **±0,5–1,2 dtk** di atas biaya jaringan.

**Temuan tambahan (bukan bug, catatan desain)**: cache payload di `CacheService`
(`cacheGetChunks_`/`cacheSetChunks_`, `INITIAL_DATA_CACHE_MAX = 8` × 60.000 = **480 KB**) tidak
pernah terpakai karena payload 862 KB > 480 KB — batas itu sudah terlampaui sejak sebelum
pemangkasan (dulu ±957 KB). Yang melayani permintaan berulang adalah **cache Drive**
(`driveCacheReadInitial_`), dan klien yang mengirim `dataRevision` mendapat balasan
`notModified` 0 KB.

**Kesimpulan**: pemangkasan 10% terasa (KB turun, waktu server turun), tetapi lantai waktunya
adalah jaringan/Apps Script ±2,6 dtk — bukan lagi ukuran payload. Pemangkasan lebih dalam
tidak akan banyak menolong tanpa mengubah arsitektur (endpoint riwayat terpisah + paginasi).

---

## 27. PAYLOAD RONDE 2 (build 556) — array `master` + penilaian endpoint riwayat

### Keputusan: endpoint riwayat aktivitas TIDAK dikerjakan
Diukur dari data live: 1.157 aktivitas, rentang **2026-11-07 → 2027-01-02** (hanya 2 bulan).
Baris lebih tua dari 60 hari = **70 baris (6%) = 14 KB**. Memindahkannya ke endpoint terpisah
hanya menghemat 1,6% payload tetapi menyentuh semua pembaca `activities` di klien → tidak sepadan.

### Yang dikerjakan: pangkas array `master`
`master` (126 KB) ternyata masih membawa field yang sama seperti `masterMarkDetails`:
`cartonNos` · `customerCodes` · `arrivalDates` · `goodsDesc` · `indexCode` — semuanya 0 penyebutan
di klien. Kini lewat `ringkasDetailPayload_(payloadMaster)`.

Kunci `master` setelah dipangkas: `sinCode, sinNum, client, customer, mark, manifestQty`.

### Hasil (live, build 556)

| | Awal (553) | 555 | 556 |
|---|---|---|---|
| Admin `getInitialData` | 957 KB | 862 KB | **787 KB** |
| Client `getInitialData` | 770 KB | 705 KB | **641 KB** |

Total turun **18% (admin)** dan **17% (client)** dibanding sebelum pemangkasan.

### Verifikasi
- `uji-556.js` 16 asersi LULUS · 17 suite lain tanpa regresi
- Dua tes basi diperbaiki: `uji-502-alamat.js` (tautan Navigasi memang dihapus di build 513) dan
  `verif-semua-baca.js` (logika "harus ditolak" terbalik → 18 ok, 0 gagal)
- Live: `verif-live-540.js` semua LULUS · `verif-client-540.js` LULUS
- Data: `stockCheck []` · `balanceMinus []` · tracking 504 · activities 1157 (utuh)

---

## 28. AUDIT PENUH ULANG + PERBAIKAN BESAR (build 557–560)

### Pemindaian statis (skrip .freepi/pindai*.js)
| Pemeriksaan | Hasil |
|---|---|
| 53 endpoint vs `CARGO_AUTH_POLICY_` | semua terdaftar (kecuali `login` — memang publik) |
| Endpoint tanpa pemeriksaan sesi | **0** |
| Handler inline di klien (142 nama) | semua terdefinisi (kecuali kata kunci `if`) |
| Handler `window.__*` (31 nama) | semua terdefinisi |
| Field payload dibaca klien (20 nama) | semuanya ada di payload server |
| Fungsi backend dipanggil tanpa definisi | **1 → `peta_normAlamat_`** |
| Endpoint tanpa klien | 3 (`adminTrackingJaga_`, `peta_hitungHarian`, `peta_rapikanAlamat`) — alat admin, bukan bug |
| Fungsi tak dirujuk siapa pun | 4 (`doGet`, `buildInitialDataCacheKey_`, `verifyOrSetAdminPin_`, `authorizeExternalRequest_`) |

### Bug 1 — `peta_normAlamat_` tidak pernah ada (build 557)
`peta_backfillWilayah` memanggil `peta_normAlamat_` (nama helper yang salah; yang ada
`peta_normAddress_`). Karena panggilan itu di dalam `try`, kegagalannya **diam-diam** membuat
penjaga "baris bergeser" (B-15) selalu jatuh ke `catch` → kode menulis wilayah ke nomor baris
lama, persis bug yang dulu mau ditutup. Diperbaiki: `peta_normAddress_`.

### Bug 2 — cache payload tidak ikut versi build (build 558)
Kunci cache Drive/CacheService hanya `ini_<dataRevision>_<peran>`, tanpa versi build.
Akibatnya setelah deploy, permintaan berikutnya masih menerima **payload bentuk lama**
(termasuk `backendBuildVersion` lama) sampai data berubah. Ini sempat terjadi saat deploy 557:
live masih melayani bentuk lama. Diperbaiki: kunci memuat `CARGO_BACKEND_BUILD_VERSION`.

### Perbaikan besar — format padat (kolom + baris) (build 557–560)
Array besar tidak lagi dikirim sebagai objek berulang, tapi `{__padat:1, cols:[...], rows:[[...]]}`;
nama kunci hanya dikirim sekali. Klien membongkarnya di satu tempat (`bukaPadat_`) sehingga
seluruh kode lain tetap memakai objek biasa. Kunci yang dipadatkan: `master`, `masterMarkDetails`,
`activities`, `tracking`.

| | 556 | 560 |
|---|---|---|
| Admin `getInitialData` | 787 KB | **444 KB (−44%)** |
| Client `getInitialData` | 641 KB | **332 KB (−48%)** |
| Admin waktu hangat | 3,1–3,8 dtk | **2,9 dtk** |

Catatan pengerjaan: pemadatan **harus** dilakukan setelah filter peran (`buildClientPayload_`
masih memanggil `payload.master.filter`), karena itu build 559–560 memindahkannya ke
`padatkanPayload_()` di akhir — dua build antara sempat gagal untuk login client.

### Verifikasi
`uji-555`…`uji-557` LULUS · 20 suite lain tanpa regresi · `node --check` + 9 blok script lolos ·
live: `verif-live-540` LULUS · `verif-client-540` LULUS · `verif-semua-baca` 18/18 ·
`verif-tulis-reversibel` LULUS (seksi dispatch dilewati karena memang tidak ada marking klop) ·
`stockCheck []`, `balanceMinus []`, activities 1157 (admin) / 974 (client), detail 504, tracking 504.

---

## 29. TOMBOL ADMIN PETA + SATUKAN HITUNGAN KLOP (build 561–562)

### Tombol admin baru di toolbar Peta (561)
Tiga endpoint yang dulu hanya bisa dipanggil lewat skrip kini punya tombol, disembunyikan
otomatis untuk sesi client (`window.__cargoClientMode`):

| Tombol | Endpoint | Hasil |
|---|---|---|
| **Rapikan alamat** | `peta_rapikanAlamat` | hapus alamat ganda di Address Book → toast jumlah baris dihapus |
| **Hitung harian** | `peta_hitungHarian` | hitung ulang jadwal kirim besok → toast tanggal + jumlah trip |
| **Tracking** | `adminTrackingJaga_` (aksi `status`) | status sheet Mark Tracking + kapan cadangan terakhir dibuat |

`adminTrackingJaga_` kini menerima dua bentuk panggilan: `(payload, token)` untuk UI dan
`(token, aksi)` untuk skrip lama — tidak ada pemanggil yang rusak.

**Verifikasi live**: bentuk lama `{rusak:false, cadanganAda:true, cadanganAt:"2027-01-01 22:42"}` ·
bentuk baru hasil sama · `peta_rapikanAlamat → {dihapus:0, sisa:108}` · `uji-561.js` 12 asersi LULUS.

### Hitungan klop tidak lagi dobel (562)
`peta_klopMarkSet_` dan `peta_stokKlopSet_` sama-sama membangun `masterMarkDetails`
(baca Master Data + Activity Entri + agregasi) padahal himpunannya identik
(`isReadyToShip`, normalisasi kunci sama). Sekarang `peta_klopMarkSet_` menumpang hasil
`peta_stokKlopSet_`; `paksa` cukup membuang cache `PETA_STOK_KLOP_SET_V2`.

**Ukur live (peta_getTujuan)**: dingin 3,9–5,8 dtk · hangat 1,9–2,4 dtk
(baseline jaringan `login` ±2,3 dtk → panggilan hangat sudah didominasi jaringan).

**Verifikasi**: `uji-562.js` 6 asersi LULUS · `uji-546.js` (pola tanda tangan lama) diperbarui ·
20 suite lain tanpa regresi · `verif-live-540` LULUS · `verif-client-540` LULUS ·
`verif-semua-baca` 18/18.

---

## 30. PROFIL PER LANGKAH `peta_getTujuan` (build 563–565)

Profiler sementara `adminProfPeta_` (sudah **dicabut** di build 565; live: `FORBIDDEN: Fungsi tidak tersedia.`).

| Langkah | Waktu |
|---|---|
| `peta_stokKlopSet_` (dingin) | **3.033–3.525 ms** |
| `peta_klopMarkSet_` (sesudah) | **18–29 ms** ← bukti penyatuan build 562 bekerja |
| `peta_getTujuan` setelah semua hangat | 1.374–2.534 ms |
| `peta_ensureSheets_` | 560–765 ms |
| customer DB (`getValues` 108 baris) | 382–497 ms |
| `peta_readAddressBook_` | 318–395 ms |
| `peta_readStoreRows_` | 220–349 ms |

Bedah `peta_stokKlopSet_`:

| Bagian | Waktu |
|---|---|
| `getMasterSummary_` | 1.924 ms |
| `getActivitiesData_` | 1.543 ms |
| `buildMasterMarkDetails_` (termasuk bacaannya) | 3.686 ms |

**Kesimpulan**: biaya Peta dingin bukan di logika Peta, melainkan di pembaca sheet bersama
(`getMasterSummary_`, `getActivitiesData_`) — 1,9 + 1,5 dtk untuk 504/1.157 baris. Keduanya
dipakai juga oleh `getInitialData`, jadi mempercepatnya menguntungkan dua halaman sekaligus.
Polanya sudah benar (satu `getValues` + satu `getDisplayValues`), jadi sisa biaya ada di
layanan Spreadsheet + `getDisplayValues` (memaksa render format) — bukan sesuatu yang bisa
dipotong dengan mengubah kode Peta saja.

**Tidak dikerjakan** (perlu keputusanmu): menghapus `getDisplayValues` (partai/TN tampil apa adanya)
atau menaikkan TTL `peta_stokKlopSet_` dari 10 menit ke 1 jam. Keduanya berisiko: yang pertama
bisa mengubah tampilan nomor partai/TN, yang kedua membuat suntingan manual di sheet tidak
terlihat sampai 1 jam.

---

## 31. TTL PETA: KEPUTUSAN + TOMBOL SEGARKAN PAKSA (build 566)

- `getDisplayValues` **tidak** disentuh — partai/TN harus tetap tampil persis seperti sheet.
- TTL cache klop **tetap 10 menit** (aman untuk suntingan manual di sheet).
- Sebagai gantinya: tombol **Segarkan** di Peta kini memaksa hitung ulang
  (`peta_getTujuan` menerima `(opsi, token)`; `opsi.paksa` memanggil `peta_lupakanCacheKlop_()`
  → cache klop + cache respon (kuncinya ikut `PETA_KLOP_VER`) langsung batal).

**Ukur live**: biasa 2,4 dtk (cache) · paksa 9,1 dtk (hitung ulang penuh) · bentuk lama `(token)` tetap jalan.
`uji-566.js` 5 asersi LULUS · 22 suite lain tanpa regresi.

### Marking tanpa alamat tapi Ambil sendiri
Data saat ini: **2 marking** — `C99VCO881090VASW3680` (PIC Putra) dan `HANOTKG` (PIC Yordan);
keduanya `address` kosong dan `metode` masih kosong (belum ditandai ambil sendiri).

Cara mengisi di aplikasi:
1. **Peta → halaman Alamat**, nyalakan chip **Semua (N)** (marking tanpa alamat berstatus
   "Di luar Peta" dan tersembunyi sampai chip itu dinyalakan).
2. Cari markingnya di kotak cari.
3. Buka kartu → **Ubah alamat & cara kirim** → bagian **Cara kirim** → pilih **Ambil sendiri**
   → **Simpan cara kirim**. Alamat boleh dikosongkan (server tidak mensyaratkan alamat).

Hasilnya status peta menjadi **Ambil sendiri** (chip ungu) walau alamat kosong, dan muncul di
filter "Ambil sendiri". Client juga bisa mengisi sendiri dari portalnya (`peta_clientSaveKirim`
mengizinkan role client untuk marking miliknya).

---

## 32. JADWAL KIRIM: PIL DI TAB MUAT (build 567–568)

**Temuan**: data live menyimpan **2 jadwal kedaluwarsa** —
`C99BW888` (kirim 2026-12-28, oleh client) dan `C99BENNY123` (kirim 2026-12-28, oleh admin).
Pil "Jadwal" di kartu tab Muat tetap menampilkannya dengan label "(lewat)" selamanya, dan
saat jadwal dikosongkan lewat Peta, `APP_DATA.jadwalKirim` tidak ikut diperbarui → pil tetap ada
sampai sinkron penuh.

| Build | Perbaikan |
|---|---|
| 567 | `simpanJadwal` (Peta) ikut memperbarui/menghapus `APP_DATA.jadwalKirim` (kunci sama dengan server: `replace(/[^A-Z0-9_-]+/g,'')`) lalu `renderOutCardList()` — pil langsung hilang/berubah |
| 568 | `jadwalPillHtml` tidak menampilkan jadwal yang tanggalnya sudah lewat (`j.tanggal < hariIni`) dan `konfirmasiJadwalMuat` tidak lagi bertanya "Lanjutkan muat sekarang?" untuk jadwal lewat |

Cara menghapus manual: **Peta → kartu marking → tombol kalender → Kosongkan**.

**Verifikasi**: `uji-567` (5 asersi) + `uji-568` (4 asersi) LULUS · 22 suite lain tanpa regresi ·
`verif-live-540` + `verif-client-540` LULUS · build live 568.

### Siklus ketuk status (jawaban pertanyaan)
Siklus di kartu Peta: `kosong → klop → siap → urgent → ambil sendiri → kosong`, tetapi
**hanya untuk marking klop**: `peta_setDispatch` menolak status `ready`/`urgent`/`pickup`
untuk marking yang belum klop ("qty masuk belum sama dengan manifest, atau balanceQty 0").
Jadi "ketuk 4 kali" tidak bisa untuk marking non-klop — jalurnya lewat tombol **Jadwal**
(`peta_clientSaveKirim`, tanpa syarat klop).

---

## 33. AUDIT PENUH KEDUA — hasil menurut blok A–J (build 569)

Dijalankan dengan daftar periksa `AUDIT-PROMPT.md`.

### A. Peta fungsi (statis)
| Periksa | Hasil |
|---|---|
| Fungsi backend | 275 |
| Endpoint tanpa kebijakan peran | 0 |
| Endpoint tanpa pemanggil klien | **0** (sejak tombol admin build 561) |
| Fungsi dipanggil tanpa definisi | 0 (sisa 3 = fungsi lokal, 1 kata di string) |
| Handler inline klien (142) | semua terdefinisi |
| Endpoint publik | `login` (memang) |

### B. Kontrak data
20 kunci dibaca klien (`APP_DATA.*`) — semuanya dikirim server; format padat
(`{__padat, cols, rows}`) dibongkar di satu titik (`bukaPadat_`) dan sudah diverifikasi live.

### C. Alur tulis & invalidasi cache — **1 temuan (SEDANG)**
Dari 37 endpoint tulis, 14 tidak menyebut pembatalan cache di badannya:
- 6 wajar (lewat `peta_storeWrite_` yang menaikkan versi alamat / `dataRevision` sheet),
- **`markActivityLostQty`** dan **`setSinLostNotIn`** menulis qty aktivitas **tanpa**
  `peta_lupakanCacheKlop_()` → daftar klop/stok Peta bisa basi sampai 10 menit. **Diperbaiki 569.**
- **`peta_saveOrigin`** menulis titik gudang tanpa `peta_alamatVerBump_()` → cache respon Peta
  (30 dtk) masih memakai origin lama. **Diperbaiki 569.**

### D. Siklus hidup state
| Nilai | Kedaluwarsa | Status |
|---|---|---|
| CONFIRM harian | reset saat tanggal berganti | ✅ |
| HARIAN (jadwal besok) | disimpan maks 7 tanggal | ✅ |
| DISPATCH | disaring otomatis bila tidak klop / urgent lewat tanggal | ✅ |
| KIRIM (jadwal) | tidak dihapus, tetapi pil di tab Muat disembunyikan bila lewat (568) | ✅ |
| Request log | `cleanupOldRequestLogs_` | ✅ |
| Audit log | tumbuh tanpa batas | INFO (perlu keputusan) |

### E. Konsistensi antar-modul
- Normalisasi kunci server (`peta_contactsKey_`, `peta_normMarkKey_`) = klien (`markKey`,
  `jadwalKirimForMark`) ✅
- Dua sumber klop/stok (`peta_klopMarkSet_` vs `peta_stokKlopSet_`) → sudah satu (562) ✅

### F. Rumus sheet
Penjaga spill `sheetSpillRusak_` aktif untuk Mark Tracking & Summary; `trackingBroken`/
`summaryBroken` hidup di payload ✅

### G. Otorisasi
13 endpoint boleh client; semuanya memeriksa kepemilikan marking (`peta_markMilikClient_`)
atau log (`peta_logMilikClient_`) ✅

### H. Uji live
`verif-live-540`, `verif-client-540`, `verif-semua-baca` (18/18), `verif-tulis-reversibel` — semua LULUS.
Data: `stockCheck []`, `balanceMinus []`, `trackingBroken false`, `summaryBroken false`.

### I. Performa
Admin `getInitialData` 444 KB · client 332 KB · `peta_getTujuan` hangat 1,9–2,4 dtk,
dingin 3,9–5,8 dtk (profiler build 563–565, sudah dicabut).

### J. Status deploy
`clasp deploy` **gagal**: *"Script has reached the limit of 200 versions"*.
Kode 569 sudah di-commit & `clasp push`, tetapi deployment (versi 443) masih melayani build 568.
**Tindakan pemilik**: buka editor Apps Script → **Project History** → hapus versi lama, lalu
`bash deploy.sh "invalidasi cache"` dijalankan lagi.

### 34. Audit Log dipangkas otomatis (build 570) — menunggu deploy

`bersihkanAuditLogLama_(sheet)` dipanggil di akhir `appendAuditRow_`:
- batas `AUDIT_LOG_BATAS_BARIS_ = 3000`, simpan `AUDIT_LOG_SIMPAN_HARI_ = 60` hari;
- hanya jalan bila baris melewati batas, **paling banyak sekali sehari** (stempel
  `AUDIT_LOG_BERSIH_AT`), dan berhenti di baris pertama yang belum kedaluwarsa
  (baris Audit Log selalu urut waktu) → baris baru tidak pernah ikut terhapus.

Uji: `uji-570.js` — 8 asersi sumber + 3 asersi runtime (sheet tiruan 3.500 baris → 3.000 baris
lama terhapus lewat `deleteRows(2, 3000)`, panggilan kedua di hari yang sama dilewati).

**Status deploy: TERTAHAN.** `clasp deploy` gagal —
*"Script has reached the limit of 200 versions"* (proyek berisi persis 200 versi).
Kode build 569 + 570 sudah di-commit dan `clasp push` (HEAD server sudah terbaru),
tetapi deployment `@443` masih melayani build 568.
Perlu pemilik menghapus versi lama di **Apps Script → Project History**, lalu deploy diulang.

---

## 35. TAB BONGKAR BERAT — `getAutoTnForSin` dipindai ulang tiap item (build 571)

**Penyebab**: `getAutoTnForSin(sinNum)` dipanggil **per item** di tab Bongkar
(`renderSinChecklistGrid` per SIN, dan `renderTallyList` — termasuk di dalam filter pencarian
dan di dalam loop baris). Setiap panggilan menjalankan
`(APP_DATA.activities || []).filter(a => a.activity !== 'OUT').slice().reverse()` lalu `.find()`
di 1.157 aktivitas + tracking 504 + floorplan + masterMarkDetails. Dengan 504 item master,
tab memindai aktivitas ratusan kali → UI menggantung.

**Perbaikan (571)**: `getAutoTnForSin` jadi pembungkus ber-cache (`_autoTnCache`), perhitungan
dipindah ke `hitungAutoTnUntukSin_(cleanSin)`; cache dibuang otomatis begitu array
`APP_DATA.activities/tracking/floorplan/masterMarkDetails` berganti. `SIN_TN_OVERRIDE` tetap
dicek lebih dulu sehingga override langsung berlaku.

**Uji**: `uji-571.js` 5 asersi LULUS · 23 suite lain tanpa regresi · build live 571 (UI + backend),
`getInitialData` 444 KB / 3,5 dtk · memo ada di halaman yang dilayani.

---

## 36. AKAR MASALAH "MEMUAT DATA TERUS" — payload padat dipakai sebelum dibongkar (build 573)

**Cara menemukan**: aplikasi disajikan di localhost lalu dibuka di browser headless (viewport HP
390×844) meniru hosting statis (shim `google.script.run` → POST /exec). Supaya hasil sudah ada
saat difoto, halaman menahan event `load` dengan `<img src="/slow.png">` (server menunda 15 dtk).

**Hasil**: layar berhenti di "Memuat data..." dan semua angka 0. Ditangkap:

```
REJECT (acts || []).forEach is not a function
```

**Akar masalah**: `wrapApplyInitialDataForCargoAggregates()` (index.html ~29721) membungkus
`window.applyInitialData` dan memanggil `applyCargoAggregates(res.activities, …)` **sebelum**
`applyInitialData` aslinya — padahal `res.activities` baru dibongkar dari format padat
(`{__padat, cols, rows}`, build 557) di dalam applyInitialData. Objek padat masuk ke
`buildCargoIndex()` → `(acts || []).forEach` melempar → handler sukses mati → status bar tetap
"Memuat data..." dan data tidak pernah diterapkan.

**Perbaikan (573)**: pembungkus memanggil `bukaPadatPayload_(res)` lebih dulu.

**Bukti sesudah perbaikan** (tangkapan layar yang sama): "Terakhir sinkron: 02/01/2027 09:37",
**332 Koli · 15 Mark · 9 SIN**, daftar aktivitas terbaru terisi.

Temuan sampingan (belum diubah): sebelum login, `initializeApp()` memanggil `loadData()` sehingga
muncul toast "Gagal memuat data. AUTH_REQUIRED…" — tidak berbahaya, tapi sebaiknya dilewati bila
belum ada sesi.

**Uji**: `uji-573.js` 3 asersi LULUS · 24 suite lain tanpa regresi · live build **573** (UI+backend).

---

## 37. LANJUTAN BUILD 574–599 (belum pernah dilaporkan sampai sekarang)

Laporan ini lama berhenti di §36 (build 573). Build 574–599 sudah dikerjakan dan di-commit,
tetapi belum pernah dituliskan. Ringkasannya di bawah, diambil dari pesan commit.
Status akhir: **git bersih**, `HEAD` = `5c7710b` (build 599), dan uji live `getInitialData`
mengembalikan `backendBuildVersion = F79-20261225-599` → deployment sudah menyusul
(masalah *“limit of 200 versions”* di build 569/570 sudah teratasi, tidak ada lagi deploy tertahan).

### 37.1 Draft Bongkar multi-perangkat (build 574–590)

| Build | Perubahan |
|---|---|
| 575 | draft Bongkar disimpan di server per akun + ditarik tiap 5 dtk (satu akun, dua perangkat saling lihat) |
| 576 | polling draft hanya saat tab Bongkar terlihat, tiap 10 dtk (hemat kuota) |
| 577 | tarik draft lewat `callApi` (bongkar `.data`) + `bongkarDraftGet` menerima (payload, token) |
| 578 | draft dipisah per perangkat lalu digabung + kode perangkat ditandai di kartu |
| 579 | buang draft hanya milik perangkat ini + bersihkan draft lama (`buangLama`) |
| 580 | draft yang sudah ada di HP langsung didaftarkan ke server tanpa menunggu diketuk |
| 581 | pemanggil draft sendiri (`draftApi`) — `callApi` ada di dalam IIFE sehingga sinkron tak pernah jalan |
| 582 | kirim ke server hanya hitungan perangkat sendiri + chip kode perangkat selalu tampil |
| 584 | buang antrean Bongkar benar-benar bersih (`buangSemua`/`hapusKey`) |
| 585 | antrean tidak kembali setelah Simpan ke Sheet (`draftGabungUlang` sebelum `persistDraft`) |
| 586 | draft gagal terkirim dicoba ulang saat poll (multi-perangkat) |
| 587 | panel kode perangkat di antrean + buang per perangkat + tarik segera saat tab dibuka + penjaga draft besar |
| 588 | poll draft hemat: cache 60 dtk di server + interval 30 dtk |
| 589 | hemat kuota: draft menumpang `getInitialData` + poll hanya saat tab Bongkar disentuh |
| 590 | pagar kuota harian draft (400 panggilan/HP) + kirim dijarangkan saat jatah tipis |

### 37.2 Modul AI (build 591)

- AI tidak lagi menghitung baris `PENYEIMBANG` sebagai barang masuk; regex penyeimbang di
  rincian batch juga diperbaiki.

### 37.3 Dashboard dirombak (build 583, 592–599)

| Build | Perubahan |
|---|---|
| 583 | judul pakai jumlah sesi, POD satu sumber, toast di HP tidak menutupi filter |
| 592 | grafik aktivitas 7 hari, donat status penerimaan, stok per SIN, panel selisih dihitung sendiri (tanpa AI) |
| 593 | panel selisih: mark belum masuk tidak dicampur dengan selisih nyata |
| 594 | grafik aging stok + POD per armada, garis warna KPI, kartu grafik |
| 595 | rombak tampilan dashboard penuh untuk laptop + HP (grid responsif, kartu grafik baru, ikon KPI) |
| 596 | grafik POD otomatis per SIN bila kolom armada kosong |
| 597 | gabung kartu (stok + siap kirim + donat jadi satu; kendala + selisih jadi satu) |
| 598 | hero KPI: tengah vertikal, hover, garis warna POD & SIN |
| 599 | kartu FILTER bisa dilipat (HP default tertutup, chip filter aktif tetap terlihat) |

### 37.4 Yang belum ditulis / belum diuji ulang

- Belum ada suite `uji-574.js` … `uji-599.js` yang dirujuk di laporan ini; klaim di atas bersumber
  dari pesan commit, bukan dari asersi uji yang dicatat di sini.
- `verif-semua-baca.js` sudah dijalankan ulang pada build 599 (2 Jan 2027): **18 ok, 0 gagal**
  (admin 11 endpoint, client 7 endpoint termasuk 2 penolakan peran). `getInitialData` admin 462 KB /
  2,6 dtk, client 343 KB / 12,2 dtk.
- Belum ada tangkapan layar dashboard (laptop + HP) untuk menutup 37.3.
- Temuan sampingan §36 (toast “Gagal memuat data. AUTH_REQUIRED…” sebelum login) masih terbuka.

---

## 38. Build 600–601 — dashboard laptop lebar penuh + sapaan pengguna di bar atas

**Status:** sudah di-deploy. `git` bersih, HEAD `4775216`, live `@474`, versi live
`F79-20261225-601` (dicek lewat `cek-versi.js` pada halaman /exec).

### 38.1 Build 600 — dashboard memakai lebar penuh di laptop

Sebelumnya `body:has(#view-dashboard.active) .container { max-width: 1280px }` → di layar
1440/1920 ada margin kosong besar kiri-kanan. Sekarang (min-width 1000px)
`max-width: none; padding 14px` dan `.dash-hero` memakai 3 kolom
(`1fr 1fr 1.35fr`) sehingga kartu grafik ikut melebar.

**Uji `uji-600.js` — 8 lulus, 0 gagal:** laptop 1440 (`max-width: none`, container 1440px,
hero 3 kolom, tanpa scroll samping) · HP 390 (container 390px, tanpa overflow) ·
tablet 900 (aturan laptop tidak aktif, `max-width: 960px`).

Tangkapan layar penutup §37.4: `.freepi/screenshots/dash-laptop-1440.png`,
`dash-laptop-1920.png`, `dash-laptop-full.png`, `dash-hp-390.png`, `dash-hp-360.png`,
`dash-tablet-820.png`.

### 38.2 Build 601 — sapaan "Halo, <nama>" di bar atas

Elemen baru `#topbarHalo` di antara `.brand` dan `.topbar-actions`, diisi
`window.renderTopbarHalo(nama)` (fungsi baru di IIFE auth):

| Kejadian | Isi sapaan |
|---|---|
| belum login / sesudah logout | `Halo` |
| login (`finishLogin`) | `Halo, <name dari login>` |
| muat ulang dengan sesi tersimpan | `Halo, <name>` (dipanggil di cabang `else` boot) |

Aturan ruang: di layar >= 521px tampil nama lengkap; di HP (<= 520px) tampil nama depan
saja, font 11px, dan badge versi mobile disembunyikan **hanya selama ada nama**
(`body.cargo-ada-nama`) karena ruang bar atas HP tersisa < 10px (brand 155px + 4 tombol 196px
dari 390px). `.brand` dibuat `flex: 0 0 auto; white-space: nowrap` supaya tidak terlipat dua
baris seperti sebelum perbaikan.

**Uji `uji-601.js` — 11 lulus, 0 gagal:** elemen ada, "Halo" saat belum login, nama dari sesi
tampil, brand tetap satu baris, tidak menumpuk badge/tombol, tanpa scroll samping
(360 / 390 / 1440), dan `renderTopbarHalo('')` mengosongkan nama.
Tangkapan layar: `.freepi/screenshots/601-halo-360.png`, `-390.png`, `-laptop.png`.

**Regresi dicek:** `verif599.js` (lipat kartu FILTER) dan `verif594.js` (grafik dashboard)
masih lulus; `deploy.sh --dry-run` lolos cek sintaks Code.js + semua blok `<script>`.

**Konsekuensi yang perlu diketahui:** di HP, saat pengguna login, badge versi (`v601!`) tidak
terlihat di bar atas (tempatnya dipakai sapaan). Versi tetap tampil di layar lebar dan lewat
`cek-versi.js`.

**Masih terbuka:** toast "Gagal memuat data. AUTH_REQUIRED…" sebelum login (§36).

---

## 39. Build 602 — toast "Gagal memuat data. AUTH_REQUIRED…" sebelum login (temuan §36 ditutup)

**Penyebab**: `initializeApp()` (index.html) memanggil `loadData()` tanpa melihat ada sesi
atau tidak. Tanpa token, server menjawab `AUTH_REQUIRED`, lalu `fail()` menulis status
"Gagal memuat data: AUTH_REQUIRED…" + toast merah menumpuk di panel PIN — padahal pengguna
memang belum login. Selain membingungkan, tiap buka halaman tanpa sesi tetap memakan satu
panggilan server.

**Perbaikan (602)**
1. `initializeApp()`: hanya memanggil `loadData()` bila `CARGO_AUTH_V1` punya `token`;
   kalau belum, status bar diisi netral: *"Belum masuk — masukkan PIN untuk memuat data."*
   Setelah login, panel auth tetap memanggil `window.loadData()` (dicek: `typeof window.loadData
   === 'function'`), jadi alur masuk tidak berubah.
2. `fail()` pada `loadData`: bila tidak ada sesi **dan** pesannya `AUTH_REQUIRED`, cukup status
   netral tanpa toast (pagar kedua bila kelak ada jalur lain memanggil loadData tanpa sesi).

**Uji `uji-602.js` — 6 lulus, 0 gagal** (halaman disajikan lokal, `fetch` dicegat):
belum login → 0 panggilan ke server, tidak ada toast "Gagal memuat data", status bar
"Belum masuk — …", panel PIN tetap terbuka; dengan sesi → `loadData` tetap memanggil server
dan status bar tidak lagi "Belum masuk".

**Regresi**: `uji-601.js` 11 lulus / 0 gagal. **Deploy**: `@475`, versi live
`F79-20261225-602` (`cek-versi.js`). Git bersih, HEAD `ffdd25b`.

---

## 40. Build 603 — sapaan pindah ke strip status di HP, badge versi kembali tampil

Lanjutan §38.2: di HP ruang bar atas hanya sisa ~7px, sehingga sapaan harus memakai tempat
badge versi (`v601!`). Sekarang badge tetap tampil; sapaannya pindah ke strip status di bawah
bar atas.

**Cara kerja**
- `renderTopbarHalo(nama)` kini juga menulis `data-halo` pada `#dataStatusBar`
  (`"Halo, <nama>"`), dan `@media (max-width: 520px)` menampilkannya lewat
  `#dataStatusBar[data-halo]::before { content: attr(data-halo) " •  " }` — pseudo-elemen
  tidak ikut terhapus saat kode lain menimpa `bar.textContent`
  ("Terakhir sinkron: …", "Data sudah terbaru", pesan gagal).
- Di ≤ 520px `.topbar-halo { display: none }` (bar atas bersih), aturan `body.cargo-ada-nama`
  yang dulu menyembunyikan badge mobile **dihapus**; varian "nama depan" (`halo-nama-pendek`)
  juga dibuang karena tidak dipakai lagi. Ditambah pemadatan bar atas di HP
  (`gap 4px`, brand 14px) supaya 4 tombol aksi tidak terpotong.
- **Temuan sampingan**: pada lebar 360px, brand + badge + 4 tombol (44px) tidak muat
  (379px > 360px) — tombol keluar layar. Karena itu ≤ 379px badge versi dilepas
  (`.topbar .brand .brand-build-mobile { display: none }`; perlu selektor ini karena
  `@media (max-width:420px)` di bawahnya menampilkannya kembali).

**Uji `uji-603.js` — 10 lulus, 0 gagal**: HP 390 (sapaan bar atas tersembunyi, badge tampil,
`data-halo` = "Halo, Budi Santoso", `::before` memuat sapaan, tanpa scroll samping, tombol
terakhir masih di dalam layar) · HP 360 (sapaan tetap di strip, badge dilepas, tanpa overflow)
· laptop 1440 (sapaan tetap di bar atas, strip status tanpa sapaan) · belum login (tidak ada
sapaan). `uji-601.js` 11/11, `uji-600.js` 8/8, `uji-602.js` 6/6, `verif599.js` tetap normal.

**Tangkapan layar**: `.freepi/screenshots/603-halo-390.png` (badge `v603!` + strip
"Halo, Budi Santoso • Terakhir sinkron: 02/01/2027 19:10"), `603-halo-360.png`,
`603-halo-laptop.png`.

**Deploy**: `@476`, versi live `F79-20261225-603`; git bersih, HEAD `ff7df7f`.

---

## 41. Build 604 — filter client di dashboard pakai kolom G (Customer), bukan kolom D

**Permintaan**: daftar filter client di dashboard harus diambil dari kolom G sheet
*Master Data* (Customer), dan login client harus cocok dengan daftar itu.

**Keadaan data live (2 Jan 2027)**
- Kolom D *Customer Category* (`item.client`): 12 nilai — ASW, Barry, EV, HWC, L8, ORBIT,
  Orbit, PHC, SK, Shundo, Vanessa, XPS.
- Kolom G *Customer* (`item.customer`): 3 nilai — **HAN, HWC, XPS** (504/504 baris terisi,
  tidak ada "Tanpa Client").
- Sheet Users: client = HWC (436 pasang SIN+mark), HAN (32), XPS (36) → **sama dengan kolom G**,
  jadi login client memang sudah dicocokkan ke kolom G sejak build 482 — yang salah tinggal
  daftar filter dashboard yang masih membaca kolom D.

**Perubahan (index.html)**
1. `populateSummaryFilters()`: pilihan `#globalFilterClient` dari `d.customer`/`m.customer`;
   untuk akun client daftar dipersempit ke `window.__cargoClientLabel` (kalau tidak ada di
   daftar, label itu tetap ditampilkan).
2. Semua titik yang membandingkan nilai filter dengan baris Master/MasterMarkDetails ikut
   dipindah ke `customer`: `getMarksForClientFilter`, `buildSinDetailHtml` (dua versi),
   `renderSummarySinTable` (dua versi), `getCtx().clientSins`, `detailOk()`.
   `activities[].client` (nama mark) tidak berubah — tetap dihubungkan lewat `allowedMarks`.

**Uji `uji-604.js` (simulasi live, baca saja) — 15 lulus, 0 gagal**
| Asersi | Hasil |
|---|---|
| Daftar filter admin | `["HAN","HWC","XPS"]` (persis kolom G) |
| Kolom D tidak muncul lagi | 12 nama lama hilang kecuali yang memang ada di G (HWC, XPS) |
| Filter HAN | stok **33 Koli**, siap kirim **3 Mark** — sama dengan hitungan langsung dari payload |
| Filter HWC | stok **456 Koli**, siap kirim **27 Mark** — cocok |
| Filter XPS | stok **188 Koli**, siap kirim **14 Mark** — cocok |
| Chip filter | nama client aktif tampil di chip |
| Login client (HWC) | daftar filter hanya `["HWC"]`, mode client aktif, KPI stok **456 Koli** (sama dengan filter HWC admin) |

Total tanpa filter: 677 Koli / 44 Mark / 552 Koli klop / 9 SIN / POD 164 Koli.

**Regresi**: `uji-601` 11/11, `uji-602` 6/6, `uji-603` 10/10, `verif594` (grafik dashboard)
normal. **Deploy**: `@477`, versi live `F79-20261225-604`.

**Belum diubah (perlu keputusan)**: modal *Laporan* (chip client di `repFilterClient`) masih
memakai kolom D karena teks laporan memang mencetak `client` (kolom D). Kalau ingin laporan
juga ikut kolom G, tinggal bilang.

---

## 42. Build 605 — semua grafik dashboard ikut filter + chip client Laporan pakai kolom G

### 42.1 Grafik dashboard yang belum tersaring

Ternyata KPI sudah tersaring sejak build 604, tetapi **lima grafik** (`dashAktivitas7_`,
`dashStatusPenerimaan_`, `dashAgingStok_`, `dashPodArmada_`, `dashSelisihPenerimaan_`),
daftar "Stok Terbesar per SIN" di dalam `renderDashboardCharts_`, dan hitungan "mark belum
masuk" di panel Kendala & Selisih masih membaca `APP_DATA` mentah sehingga memilih filter
client tidak mengubah angkanya.

Perbaikan: tiga penolong baru `dashCtx_()` / `dashActOk_()` / `dashDetOk_()` (client = kolom G
+ filter SIN) dipakai semua grafik itu:
- aktivitas & POD disaring lewat `allowedMarks` (mark milik client dari `getMarksForClientFilter`)
  dan SIN;
- status penerimaan, aging, stok per SIN, selisih, belum masuk disaring lewat `d.customer`.

### 42.2 Modal Laporan

- Chip client (`REPORT_CLIENT_LIST`, `reportClientList`, `populateReportFilters`) kini memakai
  kolom G (HAN / HWC / XPS).
- Penyaringan laporan memakai kolom G, tetapi **isi laporan tetap dirinci per sub-client
  (kolom D)**: `formatGroupedReport` memetakan chip → himpunan sub-client lewat
  `laporanSubDariCustomer_`, lalu baris tetap dikelompokkan per sub-client
  (`*SIN … • P. … • HWC*`). Pemetaan live: HAN ← {ASW, Barry, EV, L8, ORBIT, Orbit, PHC, SK,
  Shundo, Vanessa}, HWC ← {HWC}, XPS ← {XPS}.
- Temuan sampingan: saat laporan sudah difilter 1 client, chip hanya menampilkan
  "Semua Client" (daftar tidak diisi ulang) → sekarang chip selalu memakai daftar lengkap.
- `buildBongkarFilteredText` / `buildMuatFilteredText` menyaring `d.customer`.

### 42.3 Uji `uji-605.js` — simulasi live, 24 lulus / 0 gagal

| Cek | HAN | HWC | XPS | Total tanpa filter |
|---|---|---|---|---|
| Mark (donat status) | 32 | 436 | 36 | 504 |
| Stok (aging / stok per SIN) | 33 | 456 | 188 | 677 |
| POD belum kembali | 0 | 164 | 0 | 164 |
| Selisih penerimaan (mark) | 0 | 3 | 0 | 3 |
| Aktivitas 7 hari (koli) | 91 | 1977 | 270 | 2164* |

\* angka per client memakai 7 tanggal terakhir milik client itu sendiri, jadi bisa lebih besar
dari total gabungan — sifat lama grafik, bukan regresi.

Ditambah: chip laporan = `["HAN","HWC","XPS"]`, laporan HWC tidak memuat sub-client HAN,
laporan HAN memuat sub-client (ASW/EV/ORBIT/…), header menyebut `Client: HWC` / `Client: HAN`.

**Regresi**: `uji-604` 15/15, `uji-603` 10/10, `verif594` normal.
**Deploy**: `@478`, versi live `F79-20261225-605`. Tangkapan layar:
`.freepi/screenshots/605-dash-filter-han.png` (filter HAN: 33 Koli, 3 mark siap kirim,
32 mark, 4 SIN, POD 0, 2 mark belum masuk).

---

## 43. Build 606 — grafik "Aktivitas 7 Hari" memakai 7 hari kalender terakhir

Sebelumnya `dashAktivitas7_()` mengambil **7 tanggal yang kebetulan ada datanya** lalu
`slice(-7)`. Akibatnya tiap client mendapat rentang tanggal berbeda (client sepi bisa
menampilkan tanggal lama), sehingga jumlah per client tidak bisa dijumlahkan menjadi total —
terlihat di uji build 605: 2338 vs 2164 koli.

Perbaikan: sumbu X dibangun dari 7 hari kalender terakhir (berakhir hari ini, WIB), hari tanpa
aktivitas tetap tampil sebagai 0. Bila ketujuh hari kosong, grafik tetap menampilkan pesan
"Belum ada aktivitas IN/OUT." (`data.some(x => x.in || x.out)`).

**Uji `uji-605.js` (live) — 24 lulus, 0 gagal**, dan angkanya sekarang menjumlah persis:

| | HAN | HWC | XPS | Total |
|---|---|---|---|---|
| Aktivitas 7 hari (koli) | 44 | 1590 | 72 | **1706** |

`verif594.js` (grafik dashboard) normal — 7 kolom tanggal 27/12…02/01 tampil; `uji-604` 15/15.

**Deploy**: `@479`, versi live `F79-20261225-606`.

---

## 44. Build 607 — jadwal "cara kirim" kedaluwarsa (sebab marking masih terlihat terjadwal)

**Laporan pengguna**: di Peta Pengiriman masih ada pengiriman terjadwal padahal sebelumnya
sudah terkirim.

**Akar masalah** — state yatim (audit §D1): store `KIRIM` (`PETA_KIRIM_V1`, isi
`{metode, tanggal, diminta, oleh}` per marking dari `peta_clientSaveKirim` maupun modal admin
`peta-jadwal-save`) **tidak pernah dibersihkan**. Tidak ada padanan
`peta_saringDispatchKadaluarsa_` untuk jadwal ini. Bukti live sebelum perbaikan:

```
destinasi: 105 | berjadwal: 2
 - C99/BENNY123  kirim 2026-12-28   (semua SIN sudah Terkirim Penuh; SIN-037 masuk 2/1)
 - C99/BW888     kirim 2026-12-28   (idem, OUT terakhir 2026-12-30)
payload jadwalKirim: {"C99BW888":{"tanggal":"2026-12-28"},"C99BENNY123":{"tanggal":"2026-12-28"}}
```

Jadi jadwal 28/12 tetap menempel (tag "Kirim 28/12/2026" di kartu Peta, baris "Jadwal kirim"
di detail, dan pengingat di kartu Muat) walau kirimannya sudah selesai.

**Perbaikan (607)**
- Fungsi baru `peta_saringKirimKadaluarsa_(kirimData)`: entri yang punya `tanggal` sah
  **sebelum hari ini (WIB)** dibuang; entri tanpa tanggal (hanya preferensi cara kirim)
  dan entri bertanggal hari ini/akan datang dipertahankan.
- Dipakai di tiga titik baca: `peta_getTujuan` (Peta Pengiriman) — sekaligus **membersihkan
  store** dengan lock seperti pembersihan dispatch, (hanya kunci kedaluwarsa yang dihapus),
  `getInitialData` (kartu Muat / `jadwalKirim`), dan `peta_clientAlamat` (halaman Alamat).

**Uji `uji-607.js` — 9 lulus, 0 gagal**
- Logika fungsi (dari `Code.js` asli, tanggal di-stub): lewat → dibuang, hari ini/besok →
  disimpan, tanpa tanggal → disimpan, entri rusak → dibuang, `buang` & `changed` benar.
- Live sesudah deploy: `destinasi 105 | berjadwal 0 | lewat tanggal 0`, `jadwalKirim` payload
  `{}` → bersih.

**Deploy**: `@480`, versi live `F79-20261225-607`.

**Pemeriksaan keseimbangan (state yatim lain di Peta)** — semuanya sudah aman:
`DISPATCH` dibuang otomatis saat tidak klop / urgent lewat tanggal (`peta_saringDispatchKadaluarsa_`),
`CONFIRM` per tanggal (lewat hari → map kosong), `HARIAN` per tanggal besok,
`ROUTE_PLAN`/RENCANA per tanggal, `BONGKAR_DRAFT` punya pembersih lama (`buangLama`),
`NOTES`/`CONTACTS` memang disengaja tetap.
Sisa yang masih menempel hanya `KIRIM` — sudah ditutup di build ini.

**Lain-lain**: `uji-605.js` kini mencoba memuat ulang sampai 3 kali bila data live belum masuk
(menghindari gagal palsu saat `/exec` lambat). `uji-605` 24/24 dan `uji-604` 15/15 dijalankan
ulang setelah perubahan.

---

## 45. Build 609 — koreksi aturan jadwal: yang lewat TETAP ada dan jadi URGENT

**Klarifikasi pemilik**: jadwal `KIRIM` adalah penanda untuk *marking* itu pada saat itu
(SIN lain = alur berbeda). Jadi jadwal yang tanggalnya sudah lewat **tidak boleh dihapus** —
itu penanda "terlewat" dan marking-nya harus jadi **urgent**. Yang boleh dihapus hanya
jadwal milik marking yang barangnya **sudah terkirim semua** (sisa gudang 0 + ada OUT).

Build 607 sebelumnya membuang semua jadwal bertanggal lewat — itu salah. Build 609:

| Aturan | Perilaku |
|---|---|
| `peta_saringKirimKadaluarsa_` | hanya membuang jadwal marking yang sudah terkirim semua (`peta_terkirimSet_`: ada OUT & sisa 0). Aturan "tanggal lewat → buang" DIHAPUS. |
| `peta_urgentHariHMap_` | jadwal **hari ini atau yang sudah lewat** → status `urgent` (dulu hanya `tanggal === hari ini`) |
| `peta_saringDispatchKadaluarsa_` | urgent yang berasal dari jadwal lewat **tidak** dibuang selama jadwalnya masih ada (dulu semua urgent dengan `at` < hari ini dibuang) |
| Marking tidak klop | tetap dibuang seperti sebelumnya (F79-192) |

**Data yang sempat terhapus build 607 dipulihkan** (2 marking, jadwal 28/12/2026):
`C99/BENNY123` dan `C99/BW888` ditulis ulang lewat `peta_clientSaveKirim` (metode `kirim`,
tanggal `2026-12-28`; cap `diminta`/`oleh` kini tercatat atas nama admin yang memulihkan).
Hasil cek live: keduanya kembali tampil di Peta dengan `tanggalKirim 2026-12-28` **dan**
otomatis `status: urgent` (lewat). Jadwal percobaan uji `C99/14CIN` & `C99/AXIA` (barang sudah
terkirim) hilang sendiri oleh aturan baru → store bersih.

**Uji**: `uji-607.js` 9/9 (logika: lewat disimpan; payload tanpa jadwal marking terkirim) ·
`uji-608.js` 8/8 (tulis jadwal nyata untuk marking terkirim → hilang dari Peta & payload) ·
regresi `uji-605` 24/24, `uji-604` 15/15.

**Deploy**: `@481`, versi live `F79-20261225-609`.
