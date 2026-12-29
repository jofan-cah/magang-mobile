# Patch Notes — Magenta (Magang Mobile)

Dokumentasi riwayat rilis & patch aplikasi **Magenta (`magang-mobile`)** beserta perubahan terkait di `pkl-api` dan `pkl-web`.

---

## v1.0.6+9 — 2026-12-29

### Mobile (`magang-mobile`)
- **Validasi Update 100% dari Backend (Tanpa Validasi di FE):**
  - Menghapus logika perbandingan versi di Flutter (`AppVersion.isOutdated`).
  - Splash Screen sekarang hanya mengirim `version`, `build`, dan `platform` ke `GET /api/v1/public/app-version`, lalu mengikuti penuh keputusan `needs_update`, `force_update`, `title`, `message`, `store_url`, dan `notes` dari backend.
  - Ke depannya perubahan aturan/pesan update cukup dilakukan di `pkl-api` tanpa perlu rilis ulang aplikasi mobile.
- **Pengumuman General & Per Perusahaan + Kategori Info Libur:**
  - Tambah kategori & filter **Info Libur** di halaman Pengumuman (`/announcements`).
  - Otomatis menampilkan pengumuman **General (Semua Perusahaan)** + khusus perusahaan penempatan siswa.
- **Footer Versi Halaman Login:**
  - Menghapus hardcode `v1.0.0` di `login_screen.dart` dan menyinkronkan dengan `AppVersion.display` (`v1.0.6+9`).

### Backend (`pkl-api`)
- `GET /api/v1/public/app-version` (`SettingController::appVersion`) mengevaluasi `version`, `build`, dan `platform` di sisi server dan mengembalikan `needs_update`, `force_update`, `title`, `message`, `store_url`, `store_label`, dan `notes`.
- Tambah kolom `company_id` pada `pkl_announcements` (migration `2026_12_29_000002_add_company_id_to_pkl_announcements`), kategori `libur`, filter otomatis berdasarkan perusahaan siswa + general, dan endpoint `POST /announcements/{id}/republish` (**Kirim Ulang**).

### Web Admin (`pkl-web`)
- Tambah pilihan **Target Perusahaan** (*General / Semua Perusahaan* atau *per Perusahaan*), kategori **Info Libur**, dan tombol **Kirim Ulang** pada halaman **Pengumuman (`/announcements`)**.

---

## v1.0.5+8 — 2026-12-29

### Mobile (`magang-mobile`)
- **Sertifikat Magang (`/certificate`)**:
  - Tambah tombol **Sertifikat** di Quick Actions Dashboard, menu Profil, dan bottom sheet Profil.
  - Menampilkan status sertifikat (belum terbit / resmi terbit), **preview PDF langsung di dalam aplikasi** (bisa geser halaman Piagam ↔ Daftar Nilai & mode layar penuh), dan tombol **Unduh Sertifikat (PDF)**.
- **Preview Foto Absensi**:
  - Menampilkan preview thumbnail 2 kolom (Kiri: **Foto Masuk**, Kanan: **Foto Pulang**) di halaman Absensi Hari Ini serta chip foto di Riwayat Absensi (hanya tampil jika foto tersedia di sistem).
  - Klik foto untuk membuka tampilan layar penuh yang bisa di-zoom beserta waktu dan lokasi presensi.
- **Pengumuman & Surat Edaran (`/announcements`)**:
  - Tambah tombol **Pengumuman** di Quick Actions Dashboard.
  - Menampilkan daftar pengumuman resmi & surat edaran dengan filter kategori (*Semua*, *Surat Edaran*, *Penting*, *Pengumuman*), detail lengkap, **preview PDF langsung di dalam aplikasi** (tanpa redirect ke browser), serta tombol **Unduh PDF/File** langsung ke perangkat.
- **Paksa Update (Force Update) & Redirect Store**:
  - Cek versi otomatis di Splash Screen via `GET /api/v1/public/app-version`.
  - Mendukung pengecekan **versi minimal (`mobile_min_version`)** dan **minimal build/patch (`mobile_min_build`)**.
  - Redirect langsung ke **Google Play Store** (Android) atau **Apple App Store** (iOS) lewat `url_launcher`.

### Backend (`pkl-api`)
- Tambah kolom `category` & `attachment_path` (`attachment_url`) pada `pkl_announcements` untuk mendukung Surat Edaran & lampiran PDF/gambar (jalankan `php artisan migrate`).
- Tambah key pengaturan `mobile_min_version`, `mobile_min_build`, `mobile_latest_version`, `mobile_force_update`, `mobile_playstore_url`, `mobile_appstore_url`, `mobile_update_notes` + endpoint publik `GET /api/v1/public/app-version`.
- Tambah accessor `clock_in_photo_url` & `clock_out_photo_url` pada model `PklAttendance`.
- Sertifikat: dukung mode **Bypass** penerbitan, perbaikan **QR Code PNG** (tidak lagi double-encoded), perbaikan layout PDF tepat **2 halaman** tanpa terpotong, paksa **nama KAPITAL**, dan update area TTD halaman 2 (TTD QR digital untuk Pembimbing Industri + ruang TTD basah untuk Guru Pembimbing).

### Web Admin (`pkl-web`)
- Tambah menu **Pengumuman (`/announcements`)** di sidebar admin untuk membuat, mengedit, dan mengunggah lampiran Surat Edaran/Pengumuman.
- Tambah panel **Versi Aplikasi Mobile & Paksa Update** di halaman **Pengaturan (`/settings`)** untuk mengatur versi minimal, minimal build/patch, toggle Force Update, URL Play Store / App Store, dan catatan update.
- Halaman **Sertifikat (`/certificates`)**: mode toleransi (tampilkan siswa aktif & selesai dengan status syarat), tombol **Preview** untuk semua siswa, dan tombol **Bypass** dengan konfirmasi.
- Halaman **Verifikasi Sertifikat Publik (`/verify` & `/verify/:token`)** tanpa login.
- Paksa input **Nama Lengkap KAPITAL** di form pendaftaran siswa.

---

## v1.0.4+7 — Rilis Sebelumnya
- Baseline sebelum patch Sertifikat, Preview Foto Absensi, dan Force Update.

---

## Checklist Setiap Kali Rilis Patch Baru
1. Update `version:` di `magang-mobile/pubspec.yaml` (mis. `1.0.6+9`).
2. Samakan `AppVersion.version` dan `AppVersion.buildNumber` di `magang-mobile/lib/core/app_version.dart`.
3. Catat daftar perubahan di file `PATCH_NOTES.md` ini.
4. Build & upload ke Play Store / App Store.
5. Setelah live di store, buka **PKL Web → Pengaturan → Versi Aplikasi Mobile & Paksa Update**, lalu sesuaikan **Versi Minimal**, **Minimal Build / Patch**, **URL Store**, dan aktifkan **Paksa Update** jika wajib.

