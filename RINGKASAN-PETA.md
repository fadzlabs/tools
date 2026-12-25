# Ringkasan Perubahan — Peta Pengiriman

Dokumen arsip untuk perubahan modul **Peta Pengiriman** (`index.html` + `Code.js`).
Fokus: tampilan padat di HP, detail marking tetap lengkap, dan penghematan kuota Google.

---

## 1. Tujuan pekerjaan

1. Tampilan peta **rapi, padat, presisi** di smartphone — tombol berbasis **ikon**, bukan teks panjang.
2. Detail **per marking** (alamat, PIC, catatan, rute) tetap muncul tanpa memakan ruang.
3. Fitur **diringkas di HP**: yang sering dipakai tampil langsung, sisanya di balik menu "⋯"; di laptop fitur tetap lengkap dengan label teks.
4. **Hemat kuota Google**: rute bisa disimpan dan dipakai ulang lintas perangkat, ada mode tanpa Google, dan trip bisa dibuat manual.
5. Perbaiki **scroll yang terhalang peta** di HP.

---

## 2. Yang berubah di tampilan

| Area | Sebelum | Sesudah |
|---|---|---|
| Header peta | 8 tombol teks, bertumpuk jadi beberapa baris | Tombol **ikon** 28–30px; tombol sekunder di balik "⋯" |
| Label tombol | Teks panjang | Ikon saja di HP (`<860px`), ikon + label di desktop |
| Tinggi peta | `46vh` + `min-height:300px` | `34–38vh` (`min-height:210–240px`, `max-height:300px`) |
| Kartu marking | 6–7 baris teks per kartu | 2 baris + **chevron** untuk detail lengkap |
| Popup marker | Tombol teks panjang | Tombol ikon + tag rute |
| Rencana Kirim | Header & kontrol teks panjang | Ikon kalender/jam/pengaturan/ringkas/tutup |
| Jarak antar elemen | gap 8–10px, padding 9–14px | gap 4–5px, padding 6–7px |

### Font
- `Plus Jakarta Sans` (500/700/800) via Google Fonts dengan `display=swap`, hanya untuk `#peta-root`.
- Ukuran: `--peta-fs-xs: 10px`, `--peta-fs-sm: 11px`, `--peta-fs-md: 12px`.

### Ikon
- **Sprite SVG internal** (32 simbol `#peta-i-*`) — tanpa library, tanpa request tambahan.
- Kelas `.peta-ico` untuk ukuran/stroke konsisten.
- Helper: `petaIcoSvg()`, `petaIcoBtn()`, `petaIconBtnHtml()`.

---

## 3. Hemat kuota Google — 3 lapis

### A. Rute tersimpan lintas perangkat
- Saat **Simpan Rencana**, server menyimpan rekaman rute **lengkap** per trip ke store `ROUTE_PLAN`:
  `polyline`, `legs`, `legKembali`, `berangkatMenit`, `sumberRute`, `tersimpan`.
- Saat rencana dimuat (`peta_getPlan`), rekaman itu dikembalikan dan frontend memakainya
  lewat `rencanaHitungEta(..., { legs, sumberRute:'cache' })` — **Google tidak dipanggil**.
- Kartu trip menampilkan badge **Tersimpan** (tooltip: "Rute Google dari rencana tersimpan — tidak memakai kuota").
- Fungsi server baru: `peta_routeRecForPlan_()` dan `peta_routeLegRingkas_()`.

### B. Mode "Tanpa Google"
- Tombol `#peta-rencana-tanpa-google` menyalakan `S.rencana.tanpaGoogle`.
- `rencanaHitung()` berhenti **sebelum** `rencanaAmbilRuteGoogle()` saat mode aktif → ETA murni perkiraan lokal (0 kuota).
- Pesan status: "Mode Tanpa Google: rute memakai perkiraan lokal (0 kuota)".

### C. Trip manual
- Tombol `#peta-rencana-trip-baru` → sheet "Trip manual (tanpa Google)".
- Pilih **armada** + **jam berangkat**; armada yang sudah dipakai diberi tanda "sudah dipakai".
- `rencanaBuatTripManual()` membuat trip dengan ETA lokal lalu langsung membuka sheet "Tambah marking ke trip".

---

## 4. Fungsi baru / diubah

### `index.html`
| Fungsi | Guna |
|---|---|
| `petaIcoSvg(name, cls)` | Menghasilkan markup ikon dari sprite |
| `petaIconBtnHtml(icon, label, attrs, cls)` | Tombol ikon untuk markup string (popup/panel) |
| `petaIcoBtn(label, icon, cls)` | Tombol ikon untuk DOM (kartu daftar) |
| `ruteInfoForMarking(marking)` | Info rute per marking: trip, urutan, ETA, jarak |
| `ruteTagHtml(r, cls)` | Tag rute ringkas (`T1#3 08:45 · 4,2 km`) |
| `setBtnLabel(btn, text)` | Ganti teks tombol **tanpa** menghapus ikon |
| `rencanaTambahTripManual()` | Buka sheet trip manual (buat rencana kosong bila belum ada) |
| `rencanaBuatTripManual(armada, jam)` | Buat trip baru ber-ETA lokal |
| `rencanaSudahAdaTripArmada(nama)` | Cegah armada ganda antar trip |

### `Code.js`
| Fungsi | Guna |
|---|---|
| `peta_routeRecForPlan_(trip, polyline, sumber)` | Bungkus rute trip menjadi rekaman tersimpan |
| `peta_routeLegRingkas_(leg)` | Normalisasi `{jarakMeter, durasiDetik}` |
| `peta_getPlan` *(diubah)* | Kembalikan `routeLegs`, `routeLegKembali`, `routeBerangkatMenit`, `routeTersimpan` |
| `peta_savePlan` *(diubah)* | Simpan rekaman rute lengkap, bukan hanya polyline |


---

## 5. Cara pakai hemat kuota (untuk tim)

### Menyusun rencana dan menyimpan rute (sekali pakai kuota)
1. Buka tab **Peta** → tombol ikon **Rencana Kirim**.
2. Atur tanggal & jam berangkat, tekan **Hitung Ulang**.
3. Bila kuota tersedia, rute diambil dari Google (angka "Rute Google" di header bertambah).
4. Tekan **Simpan Rencana** → rute lengkap ikut tersimpan ke sheet `Rencana_Kirim` + store `ROUTE_PLAN`.

### Membuka rencana yang sudah tersimpan (0 kuota)
1. Buka **Rencana Kirim** pada tanggal yang sama.
2. Rencana dimuat otomatis dari sheet, kartu trip berbadge **Tersimpan**.
3. ETA, jarak, dan garis rute tetap muncul **tanpa** memanggil Google.

### Menyusun tanpa Google sama sekali
1. Di panel Rencana Kirim, aktifkan tombol **Tanpa Google** (berubah warna).
2. Tekan **Hitung Ulang** → ETA memakai perkiraan lokal, kuota tidak terpakai.
3. Matikan kembali bila ingin memakai Google pada perhitungan berikutnya.

### Membuat trip manual
1. Di toolbar Rencana Kirim, tekan ikon **+**.
2. Pilih **Armada** dan **Jam berangkat** → **Buat trip & pilih marking**.
3. Sheet pemilihan marking terbuka → pilih marking + qty → **Tambah ke trip**.
4. ETA dihitung perkiraan lokal (0 kuota).

---

## 6. Bug yang ikut diperbaiki

| Masalah | Penyebab | Perbaikan |
|---|---|---|
| Scroll halaman "terhalang peta" di HP | `touch-action: pan-y` pada peta menahan gesture vertikal | Aturan `touch-action: auto` khusus `max-width: 860px` |
| Tombol popup cluster hanya yang pertama berfungsi | `querySelector` (tunggal) saat memasang handler | Diganti `querySelectorAll` untuk ganti alamat/kontak/catatan/gmaps |
| Ikon tombol hilang setelah loading/simpan | `textContent` menimpa seluruh isi tombol | Diganti `setBtnLabel()` yang hanya mengubah `.peta-label` |
| Tombol "⋯" selalu tampil di desktop | Tidak ada aturan untuk layar lebar | Disembunyikan pada `min-width: 861px` |
| Selector CSS rusak (baris berisi literal `\n`) | Salah tulis saat edit sebelumnya | Dihapus; aturan ditulis ulang dengan benar |
| Referensi yatim `#peta-manual-map` | Elemen tidak pernah ada di markup | CSS, `el.manualMap`, dan `invalidateSize` dihapus |
| Rencana tersimpan kehilangan ETA/jarak | Server hanya menyimpan polyline | Disimpan rekaman rute lengkap (`legs`, `berangkatMenit`) |

---

## 7. Deploy (wajib sebelum dipakai di HP)

Perubahan `Code.js` **belum aktif** sampai server Apps Script diperbarui.

### Cara manual (disarankan, karena `clasp` gagal jalan di mesin ini)
1. Buka <https://script.google.com> → project dengan ID
   `1ZnheknLZdm7OM8opyRE9v6icbtFBezf-HuCt7NZZk35DxaKaXtit-Vsr`.
2. Untuk `Code.js`: buka file **Code.gs** → pilih semua → tempel isi `Code.js` lokal → **Simpan**.
3. Untuk `index.html`: buka file **index.html** di editor Apps Script → pilih semua → tempel isi `index.html` lokal → **Simpan**.
4. **Deploy** → **Manage deployments** → pilih deployment aktif → **Edit** → **Version: New version** → **Deploy**.
5. Buka web app di HP (hard refresh / tutup-tab lalu buka lagi) dan jalankan `UJI-PETA-HP.md`.

### Catatan tentang `clasp`
Semua jalur gagal dengan exit `-2147483645` tanpa pesan (wrapper `.cmd`, `npx`, `node build/src/index.js`, `Start-Process`),
meski `node` normal (v26.15.1) dan kredensial `.clasprc.json` ada. Bila ingin push otomatis nanti:
pasang Node 20/22 (mis. lewat nvm) lalu `npm i -g @google/clasp` dan `clasp push`.

---

## 8. Status validasi

| Pemeriksaan | Hasil |
|---|---|
| `node --check Code.js` | OK |
| 5 blok `<script>` di `index.html` | OK |
| ID yang dipakai JS tapi tidak ada di markup | tidak ada |
| Simbol ikon `#peta-i-*` yang dipakai | semua terdefinisi (32 simbol) |
| Handler tombol tutup `✕` (6 modal) | terpasang semua |
| Uji runtime di HP | **belum** — butuh deploy + `UJI-PETA-HP.md` |

Dokumen uji: `UJI-PETA-HP.md` (10 bagian).

---

## 9. Riwayat versi

### F79-20261222-256-MODE_PADAT (v256) — mode padat HP (1 layar tanpa scroll jauh)
Arah dibalik dari rencana v256 lama: teks & jarak justru dirampingkan, bukan dibesarkan.
Semua aturan dikunci di `@media (max-width: 600px)` di akhir stylesheet — desktop & tablet tidak tersentuh.

| Tab (390x844) | Sebelum | Sesudah |
|---|---|---|
| Bongkar | 1.29x layar (lebih 246px) | 1.03x (lebih 27px) |
| Denah | 1.18x (lebih 148px) | 1.00x — pas 1 layar |
| Peta | 1.54x (lebih 458px) | 1.01x (lebih 9px) |
| Muat, Summary, Dashboard | 1.00-1.08x | 1.00x |

Yang dikecilkan (fungsi tetap, warna tidak diubah):
- `--control-h` 44px -> 36px (semua input/tombol ikut lebih pendek).
- `.card` padding 14 -> 8, `.card-title` 14px -> 13px, `label` 10.5px, `.grid-2/.grid-3` gap 10 -> 6.
- `body` font 14 -> 13px, `.container` padding 12/14 -> 8/10, `.topbar` lebih ringkas (61 -> 51px).
- `.chip` min-height 30px; baris filter lengket menempel di bawah topbar (`top: 51px`).
- Bar melayang & bar status lebih tipis; sisa ruang bawah `body` 132 -> 96px (118px saat bar tampil).
- **Peta**: peta 34vh -> 19vh (150-180px), kartu/daftar lebih tipis, `.peta-list` `max-height: 26vh`
  dengan scroll internal supaya seluruh tab muat satu layar.
- **Denah**: cari + pilih SIN berdampingan (grid 2 kolom), `padding-bottom` view dihapus.
- **Bongkar**: label tanpa margin bawah, panel SIN/TN, banner batch, dan kartu lebih rapat.

Penyetelan proporsional (putaran akhir):
- **Denah**: kolom cari : pilih SIN = 1.7fr : 1fr supaya placeholder "Cari Mark / SIN / TN..." tidak terpotong.
- **Peta**: peta 21vh (160-190px) & daftar 21vh — seimbang, tetap 1 layar; kotak cari 26 -> 36px dan
  centang item 16 -> 22px di layar sentuh (v255 belum menjangkau keduanya); baris item jadi lebih tinggi
  tetapi tetap di dalam daftar yang bisa di-scroll sehingga tinggi tab tidak bertambah.
- **FAB chat**: saat bar melayang tampil, turun ke `bottom: 112px` — tadinya 172px mendarat di atas baris
  chip "Sembunyi (0)" pada tata letak padat ini. Ukur: FAB 684-732, bar 741-788, baris chip 635-673 (tidak tumpang).
- Sisa: hanya Bongkar +27px (x1.03) — sengaja dibiarkan agar chip tetap 36px (nyaman disentuh).

Verifikasi (DOM terukur): 390 light+dark, 360, 320, tablet 768, desktop 1280 — tidak ada overflow
horizontal; desktop tetap memakai ukuran lama. Uji JS `[Rencana] 44 lulus, 0 gagal`; `node --check Code.js` OK.

### F79-20261222-255-UI_UX_RAPI (v255) — UI/UX (Peta, Denah, dark mode)
Hasil audit UI/UX lengkap (DOM terukur) — 4 perbaikan; fungsi & warna tidak diubah:
- **D1 dark mode** — latar strip sub-tab Summary yang hardcode #f3f4f6 diganti var(--surface-2);
  di dark mode kini rgb(30,41,59) (dulu kotak putih menyala).
- **D2 FAB vs bar melayang** — body:has(.floating-save-bar.visible) .ai-fab-btn { bottom: 172px };
  tombol chat tidak lagi menimpa tombol/input baris Bongkar (ukur: fabBottom 672 < barTop 727).
- **D3 target sentuh Peta** — @media (pointer: coarse) di akhir stylesheet: chip/tombol/select
  Peta 26px -> 36px; .peta-filters boleh wrap; .peta-btn-icon lebar auto supaya tombol berteks
  (Rencana Kirim) tidak terpotong. Ukur HP 390: 0 kontrol < 36px, 0 teks terpotong, tanpa
  overflow halaman. Desktop tetap 26px (memang untuk layar rapat).
- **D5 baris tombol Denah** — .canvas-nav-bar space-between -> flex-start + gap 8px (jarak rata
  kiri; hint "Tahan kotak = geser" tetap di kanan lewat margin-left:auto).
Uji: 44/0 lulus, node --check semua blok script OK, tangkapan layar HP terang, HP gelap,
tablet 768, desktop 1280. Sisa audit untuk paket v256: font mikro 10-11px, kepala landscape,
29 input tanpa label, radius/skala font belum seragam.
### F79-20261222-254-LOKAL_JUJUR (v254) — Denah + banner
- Banner **"Memuat data…" nyangkut** di mode tanpa backend diganti pesan jujur:
  **"Mode Lokal — tanpa server. Data tersimpan di browser ini saja."** (warna netral,
  toast tips sekali) — bukan lagi "Gagal memuat data"
- **Verifikasi di viewport smartphone** (emulasi 390×844 DPR3 + sentuhan CDP):
  tap kotak → popup bottom-sheet terbuka ✓; tahan-geser (long-press) → posisi pindah
  dan tersimpan lokal ✓; nav bar Belakang/Tengah/Pintu/Suggest Dinding wrap rapi ✓;
  garis pemisah sel terlihat di kotak 3-sel ✓; hint "Tahan kotak = geser" ✓
- Tidak ada perubahan desktop; uji 44/0

### F79-20261222-253-MODE_LOKAL (v253) — Denah
Jawaban "kenapa gagal simpan terus": aplikasi dibuka dari **file://** (atau deployment
 berbackend lama) — `google.script.run` tidak tersedia, jadi simpan denah otomatis tidak
 punya tujuan dan badge mentok "Belum Disimpan/Gagal".
- **Mode Lokal**: tanpa backend, posisi denah disimpan ke **localStorage** — tetap ada
  walau refresh; badge jujur **"Mode Lokal"** (abu-abu), tanpa spam gagal
- Saat boot tanpa backend: posisi dipulihkan dari localStorage
- Di Apps Script deployment (backend baru), perilaku lama tetap: auto-save ke server
- Catatan patch: salinan fungsi setMapBadge/mapAutoSaveNow ada dua (blok awal & blok
  utama) — yang menang runtime adalah salinan kedua; kedua-duanya kini dipatch
- Headless verify: sesi 1 badge "Mode Lokal" + tersimpan; restore logika OK (1 kotak
  kembali). Uji 44/0

### F79-20261222-252-SEL_TERLIHAT (v252) — Denah
Permintaan "kalau barang ditumpuk harus kelihatan itu ditumpuk dan marking apa saja":
- **Garis pemisah sel di dalam kotak**: kotak yang memakan lebih dari 1 sel kini
  menampilkan garis tipis tiap batas sel — terlihat jelas satu marking mengisi 2/3 grid
  (barang numpuk melebihi kapasitas 1 sel ≈60 koli)
- Uji headless: marking 150 koli = 3 sel (210px) dengan garis pemisah ✓; dua marking
  bertumpuk = dua slab kedua nama terlihat ✓; uji 44/0

### F79-20261222-251-DENAH_RAPI (v251) — Denah (hasil analisa penuh)
Perbaikan dari analisa menyeluruh modul Denah:
- **B1**: toast "ditumpuk dengan undefined" diperbaiki + kasus "diselip di depan" kini
  ikut diberitahu
- **B2**: batas alokasi sel 30 → 60 (mark 3.000 koli pun tidak terpotong lagi)
- **P1**: dua `confirm()` bawaan browser diganti popup keren: Hapus Kotak (merah,
  "Ya, Hapus") dan peringatan "Posisi Belum Disimpan" saat sinkron
- **P2**: ±17 rule CSS mati + blok statusBadge dihapus (warisan layout lama)
- **P3**: grid memakai baris 0–8 (MAXR 8) — sepertiga bawah canvas tidak terbuang
- **P4**: snap ke grid setelah drag terasa halus (transisi left/top .18s; saat drag
  transisi dimatikan agar tidak lengket)
- **P5**: klasifikasi besar/kecil kini KOLI (butuh >1 sel = besar) — konsisten dengan
  model kapasitas; PINTAR_BIG_CBM (m³) dihapus
- **P6**: tombol Rapikan (tata pintar) tidak lagi disembunyikan di mode klien
- Headless verify: boot ok, klasifikasi benar, 3.000 koli = 52 sel, popup hapus muncul,
  transisi aktif, uji 44/0
- **Ingatan**: klik **Rapikan** sekali untuk membersihkan posisi tabrakan bekas bug (B3)

### F79-20261222-250-TANPA_TEMBUS (v250) — Denah
Keluhan "kotak bisa lewat-lewat/saling tembus" diperbaiki:
- **Sel grid eksklusif** — pertumbuhan kotak hanya makan sel KOSONG, tidak pernah
  menembus tetangga
- **Tumpuk = persis di atas host**: kalau kotak digeser/ditempatkan ke titik yang sudah
  diisi, footprint-nya DIADOPSI persis dari host (tidak bocor keluar) — slab dua nama
- **Host terlalu kecil?** Kotak yang lebih besar otomatis pindah ke sel bebas terdekat
  (spiral) — tidak ada lagi overlap parsial
- Headless verify: 4 kotak (termasuk kasus besar-drag-ke-atas-kecil) → 0 saling tembus;
  uji 44/0

### F79-20261222-249-TANPA_BADGE (v249) — Denah
**Analisa ×2**: semua ×2 di data user adalah luka bekas bug penempatan v241 (posisi
tabrakan tersimpan) — tidak ada tumpukan yang dibuat sengaja, makanya membingungkan.
Badge ×N juga informasi ganda: slab bertumpuk (dua nama terlihat) sudah menunjukkan
"2 marking di satu titik".
- **Badge ×N dihapus** dari chip. Tumpukan tetap kelihatan lewat slab bertumpuk
  (v245/v247) + popup menulis "Ditumpuk: MARK X, MARK Y"
- Saran: klik **Rapikan** sekali untuk membersihkan semua tabrakan bekas bug —
  tiap marking kembali ke zona-nya (besar dalam, kecil ke pintu)
- Uji 44/0; headless: badge 0, slab dua nama tetap tampil

### F79-20261222-248-SUGGEST_BENER (v248) — Denah
Logika tombol **Suggest Dinding** dibenahi sesuai aturan user:
- Disorot HANYA marking yang **nempel dinding sendirian** (tidak bersentuhan marking
  lain apa pun — walau ujung rantainya sampai dinding)
- Yang berderet di dinding, yang bertumpuk di dinding, atau yang cuma menempel marking
  lain yang sampai dinding → TIDAK disorot
- Fungsi baru: `pintarTouchesOther` (rect lekat, termasuk berbagi sel) + `pintarSuggestWall`
- Headless verify: 6 marking uji → hanya 1 yang disorot (sendirian di dinding atas);
  berderet/tumpuk/bebas semua tidak. Uji 44/0

### F79-20261222-247-SLAB_SEMUA (v247) — Denah
Slab tumpukan kini dipecah untuk SEMUA anggota, walau beda ukuran (mis. kecil bertumpuk
 dengan besar) — nama ke-2 tidak pernah lagi ngumpet di bawah kotak lain (kasus
 ×2 pada C99/DIKATOP tanpa pasangan terlihat). Uji 44/0.

### F79-20261222-246-KAPASITAS_SEL (v246) — Denah Pintar
Model hitung sel diubah ke **kapasitas koli per sel** (cara pikir user):
- 1 sel grid = luas ±8,5 m² × kepadatan tumpuk **7 koli/m²** (contoh user: 10 koli →
  7 numpuk di grid 1, sisa 3 nyambang ke grid 2) → kapasitas ±60 koli per sel
- Jumlah sel = **koli ÷ kapasitas per sel**, penuh dulu baru nyambang; nama panjang
  tetap boleh memaksa minimal 2 kolom
- Konstanta bisa diatur: `PINTAR_KOLI_PER_M2` (kepadatan) atau `PINTAR_CAP_OVERRIDE`
  (kapasitas per sel dipaksa angka tetap, mis. 10)
- Badge ×2 = dua MARKING berbeda berbagi titik (fitur slab v245) — beda konsep dengan
  kapasitas koli per sel
- Uji 44/0. Smoke: 10→1 sel, 61→2 sel, 130→3 sel; override 7 → 10 koli = 2 sel.

### F79-20261222-245-SLAB_RAPI (v245) — Denah
- **Tumpukan = slab bertingkat**: dua/tiga marking yang berbagi sel grid dirender sebagai
  jalur-jalur bertumpuk dalam area gabungan — SEMUA nama kelihatan, badge ×N di slab atas;
  bukan lagi saling timpu (min-height CSS 46px dikalahkan inline saat mode slab)
- **Tombol "Suggest Dinding"**: menyorot (glow oranye berdenyut) marking yang menempel
  LANGSUNG ke dinding (tepi kiri/dalam, atas, bawah — pojok ikut). Marking yang hanya
  menempel ke marking lain yang menempel dinding TIDAK disorot. Klik lagi = matikan
- Formula huruf diperlonggar (bold lebih lebar) — nama 13+ huruf tak terpotong lagi
- **Stub renderWarehouseMap/initMobileFloorplanInteractions** di blok utama — boot tidak
  lagi crash "renderWarehouseMap is not defined" (efek hapus dead code v242)
- Hint nav bar diperbarui: "Tahan kotak = geser" (grip ⋮⋮ sudah lama tidak ada)
- Headless verify: 7 kotak, slab ×2 terlihat, suggest menyorot tepat 3 marking dinding;
  uji 44/0

### F79-20261222-243-TATA_PINTAR (v243) — Denah
- **Rapikan = tata ulang pintar**: semua kotak disebar ulang sesuai zona (besar dulu ke
  dalam, kecil ke pintu, klop diselip depan) — membersihkan posisi bekas bug v241 yang
  menumpuk semuanya di satu titik (badge ×2 palsu hilang setelah tata ulang)
- **Nama panjang = kotak melebar otomatis** (maks 2 kolom, 140px) — tidak ada lagi nama
  terpotong "C99/S..."; huruf dihitung pas lebar kotak, plus tooltip nama penuh saat hover
- Padding chip dipipihkan (2px 4px) — teks lebih lega
- Uji 44/0. Smoke test: 6 kotak bekas numpuk → tata ulang menyebar 44,5→74,2% tanpa tumpuk.

### F79-20261222-242-GRID_MAKAN (v242) — DENAH PINTAR versi grid
Balasan masukan "kotak jangan membesar sendiri, kubikasi baru memakan grid perlahan":
- **Mesin grid-cell**: canvas dibagi sel 70×44px (≈3,1×2,7 m; 1 sel ≈ 100 koli @0,3 m³).
  Tiap marking = jangkar sel + alas persegi panjang yang **tumbuh sel demi sel** saat qty
  bertambah — 20 koli = 1 sel, 100 = 2 sel, dst — memakan ke **arah tengah** dulu, lalu
  bawah/atas. Ukuran kotak & huruf otomatis (nama selalu utuh, 9–20px)
- **Tidak ada tabrakan**: sel dimiliki eksklusif; tumpukan = berbagi sel (maks 3, hanya
  klop/kecil), badge **×N** hanya muncul kalau benar-benar berbagi sel
- **Penempatan pintar**: selip depan (klop kecil) → zona (besar dalam kiri; kecil tengah
  mengisi ke pintu, luber tengah-atas) → tumpuk kalau SEMUA zona penuh
- **Anchor stabil**: pemetaan sel pakai floor (bug round off-by-one diperbaiki — dulu
  kotak menggeser +1 sel tiap render)
- **Dead code ±360 baris dihapus** (renderWarehouseMap & initMobileFloorplanInteractions
  versi lama yang tertimpa) — file ramping 7,5 KB
- Drag tetap bebas; posisi meng-snaps ke grid saat render berikutnya

Smoke test: pertumbuhan 20→700 koli = 1→10 sel ke arah tengah; 8 kecil berjajar bebas
tabrakan lalu luber; besar ke dalam; tumpuk hanya saat semua zona penuh. Uji 44/0.

### F79-20261222-241-CHIP_NAMA (v241) — DENAH PINTAR
Perombakan tab Denah jadi **Denah Pintar**:
- **Chip = nama marking saja** (SIN/partai/qty pindah ke popup detail saat kotak diklik);
  **ukuran huruf mengikuti besar kotak** (kotak besar = tulisan besar)
- **Ukuran & bentuk kotak dari kubikasi**: total m³ ÷ tinggi tumpuk 2,5 m = luas alas;
  m³/koli dari katalog dimensi → rata-rata SIN → default 0,3 m³. Rasio alas: kecil lebih
  persegi (1,5), besar memanjang (2,0). Dihitung ulang saat render — tidak perlu ubah sheet
- **Penempatan pintar** (prediksi dari manifest):
  - BESAR (total > 10 m³) → **dalam** (band atas-kiri & bawah-kiri, jauh dari pintu)
  - KECIL → tengah-bawah mengisi **ke arah pintu**, penuh → luber tengah-atas ke arah pintu
  - KECIL yang sudah **klop** → diselip **di depan marking lain** (satu jalur, sisi pintu)
  - Slot kosong selalu didahulukan; **tumpuk vertikal hanya kalau semua zona penuh**,
    maks 3 marking per titik, hanya di kotak klop/kecil
- **Badge ⬍N** pojok kiri-atas = jumlah marking bertumpuk di titik itu; popup menampilkan
  "Ditumpuk: MARK X, MARK Y" + baris "Alas: ±N m² • N m³ (tumpuk 2,5 m)"
- **Auto-add**: hitungan bongkar pertama untuk marking yang belum punya kotak → kotak
  otomatis muncul di denah dengan penempatan pintar (toast konfirmasi), lalu auto-save
- Kotak tetap bisa digeser manual (drag) seperti sebelumnya

Smoke test logika (stub): jajar kecil 6 item rapi ke pintu → luber S2 → besar ke dalam →
tumpuk hanya pada item ke-16. Uji app 44/0.

### F79-20261222-240-DENAH_PINTAR (v240)
Versi awal Denah Pintar (mesin penempatan + ukuran kubikasi + auto-add).

### F79-20261222-239-POPUP_MANTAP (v239) — Bongkar & Muat
- **Duplikat tombol "Semua"** di kartu Muat dihapus (tombol `btn-outline` yang saya tambah di
  v238 bentrok dengan tombol `muat-all-btn` bawaan yang sudah ada sejak dulu) — sekarang cukup
  satu, milik bawaan.
- **Konfirmasi "Semua" pakai popup keren aplikasi** (`showConfirmPopup`: ikon centang, judul
  "Muat Semua?", tombol hijau "Ya, Muat Semua") — bukan `confirm()` bawaan browser.
- **Badge merah "Konfirmasi" dihapus dari kartu Muat** — itu flag pelanggan (sheet Pelanggan,
  kolom "Perlu Konfirmasi" = Yes) yang urusannya supir/rute, bukan urusan muat. Logika urutan
  rute (`noConfirmFirst`) tetap jalan karena membaca data, bukan badge.
- Tombol `.muat-all-btn` dirampingkan 44px → 28px (warna tetap).
- Fungsi `addAllOutQty` sisa v238 dihapus (kode mati).
- Uji: 44/0.

### F79-20261222-236-SIN_CHIP_BERSIH (v236) — modul Bongkar
Kotak centang putih raksasa (44×44, paksaan rule global checkbox) di baris
**SIN AKTIF (CENTANG + TN)** dihapus. Chip SIN itu sendiri yang jadi tanda centang:
tidak dipilih = outline netral, dipilih = warna SIN + **✓** di depan + tebal.
Checkbox asli tetap ada (invisible) di dalam label — klik chip tetap men-toggle,
`onSinCheckboxToggle` tetap jalan. Uji: 44/0.

### F79-20261222-237-CHEVRON_POLOS (v237) — peta pengiriman
Tombol chevron `›` polos di kartu peta (tanpa kotak, latar, border, atau bayangan).
Klik expand card + scroll + flash biru. Uji: 44/0.

### F79-20261222-238-KARTU_RAPIH (v238) — Bongkar & Muat
**Fitur baru:**
- Tombol **"Semua"** di kartu Muat (baris tally-split-tags, setelah Konfirmasi) → muat semua stok tersisa ke antrean
- **Konfirmasi** sebelum muat: `confirm("Muat semua N koli tersisa ke antrean?")` → batal jika user klik Batal
- Fungsi `addAllOutQty(sinNum, mark)` di Code.js (line ~22365)

**Perapatan kartu (tanpa mengurangi fungsi/warna):**
| Elemen | Sebelum | Sesudah | Hemat |
|--------|---------|---------|-------|
| tally-item padding | 9px 10px | 7px 8px | 2px vertikal |
| tally-item margin-bottom | 7px | 5px | 2px |
| tally-top gap | 8px | 6px | 2px |
| mark-name font | 15px | 14px | 1px |
| mark-sub gap | 6px | 4px | 2px |
| tally-split-tags gap | 6px | 5px | 1px |
| tally-stepper-row gap | 7px | 5px | 2px |
| tombol −/+1 min-width | 48/52px | 40/44px | 8px horizontal |
| tombol +Qty height | 44px | 36px | 8px vertikal |
| input qty width | 64px | 56px | 8px horizontal |

**Total potensi hemat per kartu: ~8-10px vertikal, ~5-8px horizontal.**

Uji: 44 lulus / 0 gagal, semua blok JS valid.

### F79-20261222-237-CHEVRON_POLOS (v237) — peta pengiriman
Kotak centang putih raksasa (44×44, paksaan rule global checkbox) di baris
**SIN AKTIF (CENTANG + TN)** dihapus. Chip SIN itu sendiri yang jadi tanda centang:
tidak dipilih = outline netral, dipilih = warna SIN + **✓** di depan + tebal.
Checkbox asli tetap ada (invisible) di dalam label — klik chip tetap men-toggle,
`onSinCheckboxToggle` tetap jalan. Uji: 44/0.

### F79-20261222-235-ALAMAT_BERSIH (v235)
Tanda `*` mentah tally yang menempel di **nilai alamat tersimpan** (mis. `*C99/DIKATOP P-800
100koli (Parsial)* Alamat Pengiriman: ...`) tidak ditampilkan lagi di 4 titik tampil:
popup tunggal, popup cluster, alamat ringkas kartu, dan alamat detail kartu.
**Nilai asli di database tidak diubah** — hanya tampilan. GMaps tetap pakai nilai asli.
Uji: 44/0, tanpa galat JS.

### F79-20261222-234-DETAIL_MULUS (v234)
Detail kartu dimuluskan (permintaan "dimulusin lagi"):

1. **Tidak ada lagi baris hantu**: meta kosong (armada/jam/jarak semua kosong) tidak digambar;
   strip "-" dianggap kosong (dulu muncul "–09:00"); "SIN: - • Partai: -" tidak digambar bila
   dua-duanya kosong, dan tiap bagian hanya tampil bila ada.
2. **Catatan bersih dari tanda `*` mentah tally** (di kartu & popup).
3. **Jarak antar baris detail 10→4px**, baris aksi diberi pemisah halus; ikon aksi kartu seragam
   26px (dulu ikut rule global 44px).
4. Tinggi kartu terbentang turun 145→**130px**, tanpa baris kosong.

Uji: 44/0, tanpa galat JS; meta bersih (tanpa strip/kosong) terverifikasi headless.

### F79-20261222-233-POPUP_BENAR (v233)
Habis duplikasi "detail kartu vs detail popup" (keluhan user: tidak profesional, kek ganda):

1. **Pembagian fungsi yang proper** — POPUP di peta = ringkas kerja lapangan: marking + chip trip, alamat,
   tombol status ✓ Siap/⚠ Urgent/Batal, 1 baris rute (Trip • stop • ETA • armada • jarak), aksi:
   **Navigasi** (Google Maps), Telepon (bila ada kontak), **Detail**. KARTU (chevron) = satu-satunya detail
   lengkap: SIN/Partai, PIC & kontak, armada/jam/jarak, catatan, ganti alamat.
2. **Popup dilucuti dua kali** — dihapus: daftar PIC, vehicle/operasional, "Titik: sumber geocode", SIN/Partai,
   tombol catatan & ganti alamat. Tinggi popup 170 → 152 → **119px**.
3. **Tombol Detail di popup** membentangkan + menggulir + **menyorot** (animasi flash biru) kartu marking yang
   sama di daftar — sebelumnya kartu "ketumpuk" tanpa tahu mana yang terbuka.
4. **Chip "OK" kriptik di kartu dihapus** — hanya muncul bila >1 alamat, label jelas "N alamat".
5. **"Catatan: belum ada catatan" tidak digambar lagi** (info kosong = noise); baris meta kartu tidak lagi
   menampilkan "-" menggantung bila armada/jam kosong.
6. Popup cluster ikut dilucuti (navigasi + Detail saja).

Uji: 44/0, tanpa galat JS; popup 119px; Detail → kartu terbentang, terlihat di viewport, flash jalan (headless 412px).

### F79-20261222-232-KARTU_RINGKAS (v232)
Space kosong dirapatkan habis-habisan (keluhan user: "makan space berapa banyak"):

1. **Kotak centang kartu daftar 92→66px** — rule global 44px memaksa checkbox 44×44 (kotak merah bongkak).
   Kini 18px (`min-width/height !important`), kartu makin pendek tanpa buang info.
2. **Tombol chevron kartu 26px** (dulu 44px, ikut rule global).
3. **Tombol aksi popup 26px seragam** (v231) — 3 dari 4 tombol masih 44×44 di v230.
4. **Baris "PIC: -" dihapus** saat tak ada kontak; popup font 11.5px, min-width 200px.
5. **Ikon "Buka di Google Maps" diganti panah navigasi** — ikon lama pin bergurat "M" aneh, ambigu dengan
   ikon "Ganti alamat".

Uji: 44/0, tanpa galat JS; kartu 66px terukur headless.

### F79-20261222-231-POPUP_RINGKAS (v231)
Perbaikan lanjutan popup: tombol aksi ikon popup dipaksa 26×26 (3 dari 4 masih 44×44 karena rule global
44px), ikon Google Maps diganti panah navigasi.

### F79-20261222-230-STATUS_BENER (v230)
Semantik status diperjelas + routing mengikuti prioritas (permintaan user):

1. **Siap Kirim = terkonfirmasi customer** — bukan sekadar klop. Status baru tier **Klop** (biru) untuk marking yang cocok
   talli tetapi belum dikonfirmasi; hijau hanya untuk dispatch `ready`/`siap` (terkonfirmasi). Legend kini 4 chip:
   ✓ Siap / ⚠ Urgent / Klop / Belum klop.
2. **Routing berprioritas** — urutan seed & stop: **urgent (0) → siap terkonfirmasi (1) → lainnya (2)**
   (`jangkarCmp`, `rencanaPrioStop` di `rencanaUrutkanStop`; grup jam operasional 0-4 tidak diubah karena dipakai
   angka ajaib untuk aturan tutup/buka). Marking sekadar klop tidak lagi dipaksa masuk rute — masuk daftar opsional
   (bisa ditambah manual bila muat); klop tanpa alamat tetap dilaporkan "perlu dilengkapi".
3. **Tombol status di popup peta (v229+230)** — popup detail marking kini punya ✓ Siap / ⚠ Urgent / Batal
   (`data-status-btn`, `setDispatch` langsung; disabled bila belum klop). Fitur urgent tidak lagi hilang: bisa ditandai
   langsung dari pin, bukan hanya checkbox daftar.
4. **Pin diganti teardrop** — pin tujuan jadi pin peta sungguhan (teardrop 22×30 warna status, titik putih, tanpa halo
   tembus pandang); anchor di ujung ekor (iconAnchor [11,27]). Pin gudang jadi teardrop besar 34px ikon rumah + label
   permanen "Gudang" di bawah pin (`peta-origin-tag`).
5. **Rute tampil di peta utama** — bug: `S.routeLayer` dibuat tapi tak pernah diisi, jadi rute yang sudah disusun/disimpan
   tak terlihat di tab Peta. Kini `renderRouteUtama()` menggambar polyline per trip (warna trip, putus-putus bila
   perkiraan; titik stop dicari via `rencanaTitikValid(s.titik)` lalu fallback `pointFor(findDest(...))`) dan dipanggil
   ulang setelah plan dimuat/dihapus/dihitung (semua cabang `rencanaMuatTersimpan` & `rencanaHitung`).
6. **"Rute otomatis" keluar dari peta utama** — tombol disembunyikan (`#peta-route{display:none}`); fungsi susun rute
   memang milik Rencana Kirim (tombol "Hitung Ulang"). Toggle "Rute tampil/sembunyi" tetap ada untuk garis rute.
7. **Popup lebih rapat** — margin konten 7/9px, gap antar bagian dipangkas (user tidak suka space kosong berlebih).
8. Label status dipendekkan ("✓ Siap", "⚠ Urgent", "Klop", "Belum klop") + subtitle diubah: "ketuk pin: detail +
   tombol Siap/Urgent/Batal".

Uji: 44/0, tanpa galat JS; rute 2 garis tampil; popup status OK (headless 820px).

### F79-20261222-229-PIN_BAGUS (v229)
Versi peralihan: pin teardrop + label gudang permanen + tombol status popup + `renderRouteUtama()` (detail menyatu di
entri v230 di atas).

### F79-20261222-228-PETA_UTAMA_RAPI (v228)
Peta utama (tab Peta) dibuat senada dengan gaya Rencana Kirim:

1. **Tombol header jadi ikon chip 26px** (⋯, Titik gudang, Segarkan, Update Database, Lokasi saya, Semua titik — label
   disembunyikan, tooltips tetap); CTA "Rencana Kirim" tetap pill berlabel 26px agar menonjol.
2. **Chip header tipis 22px** — chip Gudang dipotong ellipsis (max 240px, 150px di HP), kuota geocode/rute & badge OSM ikut ramping.
3. **Baris filter satu baris** — `flex-wrap:nowrap` (melawan rule wrap lain), chip Siap Kirim/rute 26px (`min-width:0 !important`
   melawan tap-target 44px), input cari pill 26px, select slim 26px `width:auto !important` (melawan width 100% global),
   tombol rute ikon saja.
4. **Zoom peta utama pindah ke kiri-bawah** + flat, sama seperti peta Rencana.
5. **Pin gudang 24px flat** — lingkaran kecil ikon rumah, ring luar lebih tipis; anchor divIcon disesuaikan (24/12).

### F79-20261222-227-RENCANA_RAPI (v227)
Rapikan tampilan Rencana Kirim sesuai masukan layar (chip lebih tipis, tanpa label panjang, ikon lebih baik):

1. **Armada jadi chip tipis di samping judul trip** — label blok "Armada" dihapus; `<select>` armada kini pill 22px
   (`.peta-trip-armada`, font 11px `!important` melawan `body select 16px !important`) di baris `● Trip 1 [Jangkar] [badge] [L300 ▾] [+]`.
2. **Tab trip di atas peta jadi pill tipis 24–26px** dan tombol aksi trip/stop (+, ⋯, dsb.) 24px — melawan rule global
   `button,[role=button]{min-width/height:var(--control-h)!important}` (44px) dengan override `!important` spesifisitas lebih tinggi.
3. **Ikon "Tanpa Google" diganti petir (`peta-i-zap`)** — sebelumnya ikon jam yang janggal dan menabrak chip jam berangkat.
4. **Zoom peta Rencana pindah ke kiri-bawah** (`L.control.zoom({position:'bottomleft'})`) agar tidak tertutup tab trip.
5. **Peta langsung pas (fitBounds) saat data pertama tampil** — sebelumnya hanya jalan bila `pendingFit`, sehingga peta bisa
   tertahan di view default Indonesia zoom 5 (di layar pengguna tampak memuat Bandar Lampung). Kini fit juga saat zoom ≤ 6.
6. **Koordinat sampah ditolak** — `rencanaTitikValid()` menolak titik di luar kotak Indonesia (lat −11.5..6.5, lng 94.5..141.5)
   supaya fitBounds tidak melebar karena lat/lng tertukar atau data rusak.
7. **Tanggal tampil dd/mm/yyyy** — chip `23/12/2026`; input date asli tetap ISO, disembunyikan di dalam chip (`peta-input-ghost`),
   klik chip membuka picker (`showPicker()`).
8. **Drag lebih mudah** — tekan-tahan 220ms pada baris stop/pool (tanpa harus kena handle ⠿), auto-scroll daftar saat drag
   mendekati tepi, tab trip bisa jadi target drop, toast konfirmasi pindah trip.

### F79-20261222-226-RENCANA_RAPI (v226)
Restrukturisasi header/workspace Rencana (usulan desain dipilih "A — semua"):

1. **Header 1 baris** — judul + chip tanggal + chip jam + Tanpa Google + ⚙ + ✕ (chip 26px, ikon 26px; tombol ringkas
   disembunyikan ≤560px agar tetap satu baris).
2. **Baris toolbar di atas peta dihapus** — tab trip pindah jadi overlay melayang di atas peta bersama tombol fit (⛶) dan
   tambah trip (+); legenda Google/Perkiraan jadi bagian bawah peta.
3. **Pengaturan lanjutan (bongkar/maks stop/mode) tetap tersembunyi** di belakang ⚙.
4. **Semua elemen dipadatkan** — kartu trip, baris stop, badge, ringkasan, pesan: font −1..2px, padding lebih kecil,
   radius lebih kecil; seluruh modul flat tanpa shadow.
5. **Mode HP: peta tetap di atas, hanya daftar yang menggulir** (`#peta-rencana-dynamic` overflow auto, peta 200px).

### F79-20261222-225-PETA_UI_RAPI (v225)
1. **Desain flat menyeluruh** — ±13 blok box-shadow dihapus (kartu, tombol, pin, cluster, modal, tooltip, kontrol Leaflet).
2. **"Tambah marking" jadi tombol ikon (+) di header trip** (kanan atas kartu, `peta-trip-add`); sheet Tambah marking
   dibuat ulang bergaya sheet Muat: baris pilihan tap-langsung (`peta-pick-row`), pencarian, footer qty + tambah;
   `<select data-sheet="marking">` lama tetap ada (tersembunyi) demi kompatibilitas.
3. **Handle drag ⠿ diganti SVG grip** (`GRIP_SVG`); simbol tombol `⋯` jadi titik terisi.
4. **Listener ⋯** terikat sekali dengan guard `__petaBound`.

### F79-20261222-220-PETA_RENCANA_FIX (v220)
Tindak lanjut uji layar (share screen):

1. **Daftar trip/kandidat Rencana terpotong di layar sempit** — pada ≤860px `.peta-rencana-body` tidak lagi `overflow:hidden`;
   peta 240px tetap di atas, seluruh isi panel bisa digulir ke daftar trip/kandidat. (Pada 375px sebelumnya daftar hanya 3px.)
2. **Jam berangkat default 09:00** — nilai input, `RENCANA_CONFIG.jamBerangkatDefault`, `S.rencana.settings`, dan fallback
   `rencanaOpsiSusun`/`rencanaSinkronKontrol` diubah dari 07:00 → 09:00.
3. **Label tombol tidak lagi menghapus ikon** — `#peta-center` ("Pusatkan ke gudang"), `#peta-sync-db`, `#peta-quick-find`,
   `#peta-origin-find` sekarang memakai `setBtnLabel()` (hanya mengubah `.peta-label`), bukan `textContent` yang sebelumnya
   menghapus SVG + label sehingga teks meluber di tombol kotak.

### F79-20261222-215-PETA_UI_RENCANA_FIX (v215)
Perbaikan hasil uji browser headless (Chrome 159, 375×667 / 412×915 / 1280×800, terang & gelap):

1. **Tombol `⋯` di HP** — class `peta-secondary` dilepas dari `#peta-more-toggle` sehingga tombol tidak ikut
   tersembunyi; kelima tombol sekunder (Titik gudang, Segarkan, Update Database, Lokasi saya, Semua titik) bisa diakses lagi.
   Listener `⋯` juga tidak lagi bergantung pada lebar layar saat `bind()`.
2. **Header desktop 1280px** — `.peta-btn-icon` tidak lagi dipaksa `width:32px`; di desktop lebar tombol mengikuti label
   (tidak ada teks meluber/tumpang tindih). Di HP tetap kotak presisi.
3. **Rencana Kirim = workspace penuh** — blok CSS lama yang bertentangan (kembali menampilkan konten utama + sheet 58/74dvh)
   dihapus. Root memakai `.rencana-workspace-open`; overlay memakai `.peta-overlay-rencana` pada elemen overlay itu sendiri.
4. **Peta khusus Rencana** — markup `#peta-rencana-map` + JS `initRencanaMap()` (instans Leaflet kedua, layer rute sendiri,
   `ResizeObserver`, ganti tile gelap/fallback OSM ikut). Peta utama sekarang hanya menampilkan titik tujuan.
5. **Ikon peta** — pin bulat warna status (siap hijau / urgent merah berdenyut / belum klop abu) untuk semua tujuan;
   lencana ikon kendaraan kecil **hanya** muncul bila marking memakai armada khusus.
6. **Leaflet CDN** — `ensureLeaflet()` mencoba unpkg → jsdelivr → cdnjs (unpkg terbukti diblokir di jaringan ini).

Status uji: `node --check Code.js` OK, 5 blok `<script>` OK, uji browser headless (tanpa galat JS) OK.
Belum diuji: simpan/muat ke sheet Apps Script asli & uji HP sungguhan.

