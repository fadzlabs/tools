# Checklist Uji Manual — Peta Pengiriman (HP)

Dokumen ini dipakai untuk menguji perubahan tampilan padat + hemat kuota Google
pada modul **Peta Pengiriman** setelah deployment Apps Script diperbarui.

Build acuan: lihat `CARGO_BUILD_VERSION` di `index.html` / `Code.js`.

Cara pakai: buka aplikasi di HP → tab **Peta** → jalankan langkah berurutan.
Tandai `[x]` bila lolos, dan tulis catatan pada baris **Catatan** bila gagal.

---

## 0. Persiapan

- [ ] Deployment Apps Script sudah versi terbaru (index.html + Code.js terbaru).
- [ ] Login sebagai **admin** (menu Peta tidak tersedia untuk akun client).
- [ ] Titik gudang sudah diatur: tombol ikon **rumah** (Titik gudang) → isi alamat → Cari titik → Simpan.
- [ ] Ada minimal beberapa marking berstatus **Siap Kirim (Klop)** untuk diuji.

Catatan: ...

---

## 1. Tampilan padat (mobile)

- [ ] Header peta hanya menampilkan judul + deretan chip kuota + tombol ikon (tanpa teks panjang).
- [ ] Tombol **⋯** terlihat; tombol sekunder (Titik gudang, Segarkan, Update Database, Lokasi saya, Semua titik) tersembunyi sebelum ditekan.
- [ ] Menekan **⋯** menampilkan tombol sekunder; menekannya lagi menyembunyikannya.
- [ ] Semua tombol berikon punya ikon yang terlihat (bukan kotak kosong) dan `title` saat ditekan lama.
- [ ] Tidak ada tombol berlabel teks panjang di area header/filter.
- [ ] Kartu marking tinggi ± 2 baris: nama marking, pill status, alamat 1 baris (terpotong `…`), dan baris tag kecil.
- [ ] Baris tag menampilkan rute (contoh `T1#3 08:45 · 4,2 km`) bila rencana sudah disusun.
- [ ] Menekan **chevron** (`›`) di kanan kartu membuka detail; chevron berputar dan detail muncul.
- [ ] Saat detail terbuka: terlihat SIN/Partai, alamat lengkap, catatan, PIC, dan tombol ikon (pin, catatan, telepon, Google Maps).
- [ ] Di desktop/lebar > 860px: label tombol muncul kembali dan tombol **⋯** tidak tampil.

Catatan: ...

---

## 2. Scroll (tidak terhalang peta)

- [ ] Menyentuh area peta lalu menggeser ke atas/bawah **menggulir halaman**, bukan menggeser peta.
- [ ] Setelah halaman digulir jauh, peta tetap bisa digeser dengan mengetuk peta sekali (hint "Ketuk peta untuk menggeser" muncul).
- [ ] Scroll dari kartu marking, legenda, dan area header terasa lancar tanpa "nyangkut".
- [ ] Tinggi peta di HP ± 34–38vh (tidak memakan hampir seluruh layar).

Catatan: ...

---

## 3. Popup marker

- [ ] Ketuk satu marker (titik satuan): popup menampilkan nama marking + tag rute di baris judul.
- [ ] Tombol popup berupa ikon (Google Maps, catatan, kontak, alamat) — bukan teks panjang.
- [ ] Tombol **Google Maps** di popup membuka tab baru ke lokasi yang benar.
- [ ] Popup cluster (beberapa marking berdekatan): **setiap** baris punya tombol yang berfungsi (bukan hanya baris pertama).
- [ ] Tombol catatan/kontak/alamat dari popup cluster membuka modal data marking yang sesuai.

Catatan: ...

---

## 4. Rencana Kirim — mode normal (pakai Google)

- [ ] Panel Rencana Kirim terbuka sebagai bottom sheet (± 74% tinggi layar) dan bisa ditutup lewat ikon **✕**.
- [ ] Kontrol tanggal & jam tampil ringkas dengan ikon kalender/jam.
- [ ] Tombol ikon **⚙** membuka/menutup pengaturan lanjutan (bongkar, maks stop, mode urutan).
- [ ] Tombol ikon **⤢** memasangkan seluruh rute ke peta utama.
- [ ] Tombol **Hitung Ulang** menampilkan spinner pada ikon dan ikon tidak hilang saat proses.
- [ ] Setelah selesai, kartu trip menampilkan badge sumber rute (**Google** / **Perkiraan**) dan angka kuota rute di header bertambah.
- [ ] Tombol ikon kartu trip (Terapkan ke Muat, Segarkan Google, Google Maps, WhatsApp) berfungsi dan `title`-nya benar.
- [ ] **Simpan Rencana** berhasil (notifikasi sukses) dan ikon tombol tetap tampil setelah proses.

Catatan: ...

---

## 5. Hemat kuota #1 — buka rencana tersimpan (0 kuota)

- [ ] Catat angka **kuota rute** di header sebelum uji.
- [ ] Tutup panel, lalu buka lagi **Rencana Kirim** (tanggal yang sama, sudah pernah disimpan).
- [ ] Rencana dimuat dari sheet dan muncul info "Rencana tersimpan dimuat dari sheet (oleh … • …)".
- [ ] Badge pada kartu trip menampilkan **Tersimpan** (bukan Google).
- [ ] ETA dan jarak tetap terisi (berangkat, selesai, kembali, total jarak tidak kosong).
- [ ] Angka **kuota rute Google tidak bertambah** setelah rencana dimuat.
- [ ] Garis polyline rute tetap tergambar di peta utama.

Catatan: ...

---

## 6. Hemat kuota #2 — mode "Tanpa Google"

- [ ] Buka Rencana Kirim → tombol **Tanpa Google** aktif (berubah warna) dan muncul toast konfirmasi.
- [ ] Catat angka kuota rute, lalu tekan **Hitung Ulang**.
- [ ] Muncul pesan "Mode Tanpa Google: rute memakai perkiraan lokal (0 kuota)".
- [ ] **Kuota rute tidak bertambah** sama sekali.
- [ ] Kartu trip menampilkan badge **Perkiraan**, ETA tetap terisi.
- [ ] Menonaktifkan **Tanpa Google** lalu Hitung Ulang kembali memakai Google (kuota bertambah).

Catatan: ...

---

## 7. Hemat kuota #3 — trip manual (tanpa Google)

- [ ] Tombol ikon **+** di toolbar Rencana Kirim membuka sheet "Trip manual (tanpa Google)".
- [ ] Sheet menampilkan pilihan **Armada** dan **Jam berangkat**; armada yang sudah dipakai diberi tanda "sudah dipakai".
- [ ] Pilih armada + jam → **Buat trip & pilih marking**.
- [ ] Trip baru muncul di urutan terakhir, ETA terisi (perkiraan lokal), dan kuota rute **tidak bertambah**.
- [ ] Sheet "Tambah marking ke trip" langsung terbuka untuk trip baru tersebut.
- [ ] Pilih marking + qty → **Tambah ke trip** → stop masuk ke trip baru dan ETA/kapasitas dihitung ulang.
- [ ] Membuat trip dengan armada yang sama menampilkan "Armada … sudah dipakai trip lain."
- [ ] Membuat trip manual saat belum ada rencana sama sekali (belum Hitung Ulang) tetap berhasil.

Catatan: ...

---

## 8. Modal peta (alamat, kontak, catatan, gudang)

- [ ] Setiap modal punya **header berikon** (pin/telepon/catatan/rumah) dan judul ringkas, bukan teks panjang.
- [ ] Setiap modal punya tombol tutup **✕** di kanan atas dan tombol itu benar-benar menutup modal.
- [ ] Tombol footer berbasis ikon (cari, simpan, kosongkan) tetap menampilkan ikonnya setelah dipakai berulang.
- [ ] Modal konfirmasi alamat: teks tombol berubah ("Ya, sama" / "Pakai alamat ini") **tanpa** menghilangkan ikon.
- [ ] Modal alamat: field jalan/kelurahan/kecamatan/kota/provinsi/kode pos/patokan bisa diisi dan tersimpan.
- [ ] Modal kontak/PIC: tombol **+ Tambah PIC** bekerja, simpan kontak berhasil, nomor muncul di kartu detail.
- [ ] Modal catatan: preset catatan & preset armada mengisi field dengan benar, tombol **Kosongkan** membersihkan isian.
- [ ] Modal titik gudang: cari titik, geser pin, simpan, dan **Kosongkan** (hapus titik) berfungsi.
- [ ] Di layar kecil, tombol ikon di footer modal tidak terpotong (bisa turun baris).

Catatan: ...

---

## 9. Regresi fungsi lama

- [ ] Filter: tombol **Siap Kirim**, pencarian, filter armada, filter jam, dan urutan tetap bekerja.
- [ ] Legenda status (Siap / Urgent / Belum klop) tetap bisa diklik untuk menyembunyikan status.
- [ ] Centang pada kartu marking: 1× Siap, 2× Urgent, 3× batal — berfungsi dan kartu berubah warna.
- [ ] Kartu bisa dibentangkan/ditutup tanpa mengubah status marking.
- [ ] Modal alamat, kontak/PIC, dan catatan tetap bisa disimpan dan nilainya muncul di kartu detail.
- [ ] Titik gudang, Segarkan, Update Database, Lokasi saya, dan Semua titik berfungsi dari menu **⋯**.
- [ ] Garis rute bisa disembunyikan/ditampilkan lewat chip **Rute**.

Catatan: ...

---

## 10. Hasil

- Total lolos: ___ / ___
- Bug ditemukan (nomor bagian + deskripsi):

1.
2.
3.

- Perangkat & browser: ...
- Versi build: ...

