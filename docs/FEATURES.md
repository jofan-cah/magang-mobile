# Panduan Fitur & Modul — Magenta (magang-mobile)

Berikut adalah rincian lengkap 19 modul fitur yang diimplementasikan pada aplikasi **Magenta**:

---

## 1. Auth & Pendaftaran (`features/auth`, `features/register`)
- **Login Siswa**: Siswa dapat login menggunakan **Email** atau **NISN** beserta kata sandi (`POST /auth/student/login`).
- **Pendaftaran Siswa Baru**: Form pendaftaran awal (`POST /register`) yang terhubung dengan data master sekolah dan jurusan.
- **Lupa & Reset Password**: Mekanisme permintaan token reset via email (`POST /auth/student/forgot-password` dan `POST /auth/student/reset-password`).
- **Ganti Kata Sandi**: Penggantian password mandiri dari dalam profil (`POST /auth/change-password`).
- **Hapus Akun**: Dukungan regulasi privasi untuk penghapusan akun (`DELETE /my/account`).

---

## 2. Profil & Kelengkapan Berkas (`features/profile`)
- **Status Kelengkapan Profil**: Menampilkan peringatan jika profil siswa belum lengkap.
- **Upload Dokumen Wajib**:
  - Foto Profil formal (JPG)
  - Kartu Tanda Pelajar / KTM (JPG/PDF)
  - CV / Resume (PDF)
  - Surat Pengantar PKL dari Sekolah (PDF)
  - Buku Rekening / E-Wallet untuk uang saku (JPG/PDF)
  - Portofolio pendukung (Opsional, PDF)
- **Edit Profil Dasar & Penempatan**: Update nomor telepon darurat, jurusan, nomor BPJS Ketenagakerjaan.

---

## 3. Beranda / Dashboard (`features/dashboard`, `features/home`)
- Ringkasan status magang (Pending Review, Aktif, Selesai).
- Informasi Perusahaan Penempatan, Divisi, dan Guru/Mentor Pembimbing.
- Widget status absensi hari ini (Belum Masuk, Sudah Masuk, Selesai Pulang).
- Pengumuman penting dari manajemen Rasi Group.
- Shortcut cepat: Ajukan Izin, Tulis Laporan, Lihat Tiket, Unduh ID Card.

---

## 4. Absensi / Presensi Harian (`features/attendance`)
- **Clock In & Clock Out**:
  - Validasi kamera langsung (Selfie).
  - Pengambilan titik koordinat GPS (Latitude, Longitude, Akurasi, Alamat Reverse Geocoding).
  - Pengecekan Mock Location (Deteksi Fake GPS).
- **Riwayat Kehadiran**: Rekap status kehadiran bulanan (Hadir, Terlambat, Izin, Sakit, Alpha).

---

## 5. Tiket Lapangan Belast (`features/ticket`)
- Terintegrasi dengan sistem penugasan tiket lapangan `belast` (`GET /magang/tickets/today`).
- Menampilkan daftar tiket instalasi / maintenance jaringan fiber optic yang ditugaskan kepada tim atau siswa bersangkutan hari ini.
- Membantu siswa magang divisi teknis memantau job order harian langsung dari aplikasi.

---

## 6. Laporan & Logbook Harian (`features/report`)
- **Form Laporan Harian**: Siswa mencatat rincian kegiatan pekerjaan harian disertai upload foto bukti dokumentasi.
- **Draft & Submit**: Laporan dapat disimpan sebagai draft sebelum diajukan resmi ke pembimbing.
- **Status Review**: Menampilkan catatan revisi atau persetujuan (*approved* / *rejected*) dari guru / pembimbing lapangan.

---

## 7. Pengajuan Izin & Sakit (`features/permit`)
- **Form Permohonan**: Pilihan kategori (Sakit, Izin, Keperluan Sekolah).
- **Upload Bukti**: Surat keterangan dokter atau surat resmi dari sekolah (PDF/Foto).
- **Monitoring Status**: Menampilkan status pengajuan (Pending, Disetujui, Ditolak).

---

## 8. Kontrak & Perjanjian Magang (`features/contract`)
- Menampilkan dokumen perjanjian kerja magang (MoU / SPK).
- **Tanda Tangan Digital**: Siswa dapat menandatangani dokumen langsung di layar sentuh (canvas base64) untuk persetujuan kontrak.
- **Unduh PDF**: Siswa dapat mengunduh salinan berkas kontrak resmi yang telah ditandatangani.

---

## 9. Onboarding Peserta (`features/onboarding`)
- Checklist orientasi bagi siswa yang baru pertama kali bergabung di Rasi Group.
- Modul pengenalan budaya perusahaan, SOP K3 keselamatan kerja lapangan, dan peraturan kerja.
- Tandai tugas orientasi selesai (`PATCH /onboarding/:id/complete`).

---

## 10. Timesheet Kerja (`features/timesheet`)
- Pencatatan alokasi jam kerja spesifik per project / pekerjaan.
- Membandingkan *estimated hours* dengan *actual hours*.
- Submit rekap timesheet berkala untuk penilaian produktivitas.

---

## 11. Uang Saku & Slip Stipend (`features/stipend`)
- Riwayat penerimaan uang saku bulanan dari perusahaan.
- Rincian potongan absensi atau insentif tambahan.
- Status pencairan (Pending / Ditransfer).

---

## 12. Reimbursement Operasional (`features/reimbursement`)
- Pengajuan klaim biaya operasional yang dikeluarkan siswa saat bertugas di lapangan (misal: bensin, parkir darurat, pembelian perlengkapan kerja kecil).
- Form pengisian nominal, kategori, dan foto nota / kuitansi.
- Pelacakan status persetujuan dari divisi keuangan.

---

## 13. ID Card Digital (`features/idcard`)
- Tampilan kartu identitas digital resmi siswa magang Rasi Group.
- Menampilkan foto profil, nama lengkap, NISN, nama sekolah, divisi penempatan, dan masa berlaku magang.
- Memiliki QR Code dinamis untuk verifikasi identitas dan presensi di gerbang/kantor.
- Dapat diunduh dalam format PDF.

---

## 14. Jadwal Shift & Kerja (`features/schedule`)
- Kalender shift harian siswa (Shift Pagi, Shift Siang, Libur).
- Menampilkan informasi jam mulai dan jam selesai shift.

---

## 15. Sertifikat & Logbook Akhir (`features/certificate`)
- Mengunduh sertifikat kelulusan magang resmi ber-barcode verifikasi setelah program selesai.
- Mengunduh rekapitulasi buku logbook seluruh kegiatan magang dalam bentuk berkas cetak PDF.
