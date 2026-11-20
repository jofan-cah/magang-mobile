# Magenta (magang-mobile)

Aplikasi mobile berbasis **Flutter** untuk mendampingi siswa dan mahasiswa peserta Praktik Kerja Lapangan (PKL) / Magang di ekosistem **Rasi Group** (PT Rasi Bintang, Fiberone, Sigma, FiberStore).

---

## Fitur Utama

- **Presensi GPS & Selfie**: Clock-in & clock-out dengan validasi lokasi anti-mock GPS dan kamera langsung.
- **Logbook Harian**: Pencatatan aktivitas harian dan pemantauan approval dari pembimbing lapangan.
- **Integrasi Tiket Belast**: Monitoring penugasan tiket instalasi dan maintenance lapangan untuk siswa magang teknis.
- **Permohonan Izin / Sakit**: Pengajuan izin online disertai lampiran surat dokter / sekolah.
- **Tanda Tangan Kontrak Digital**: Tanda tangan digital SPK / MoU magang langsung dari aplikasi.
- **ID Card & Sertifikat**: Kartu identitas magang dengan QR code serta unduh sertifikat resmi.
- **Timesheet & Reimbursement**: Pencatatan jam kerja dan klaim biaya operasional harian.

---

## Dokumentasi Proyek

Dokumentasi lengkap sistem mobile tersedia di folder [`docs/`](file:///Users/bucin/Developer/ftth/magang-mobile/docs/):

- [README Dokumentasi](file:///Users/bucin/Developer/ftth/magang-mobile/docs/README.md)
- [Arsitektur & Tech Stack](file:///Users/bucin/Developer/ftth/magang-mobile/docs/ARCHITECTURE.md)
- [Detail 19 Fitur & Modul](file:///Users/bucin/Developer/ftth/magang-mobile/docs/FEATURES.md)
- [Integrasi API (PKL API & Belast)](file:///Users/bucin/Developer/ftth/magang-mobile/docs/API_INTEGRATION.md)
- [Panduan Setup & Menjalankan](file:///Users/bucin/Developer/ftth/magang-mobile/docs/SETUP_GUIDE.md)

---

## Menjalankan Aplikasi

```bash
# Ambil dependensi
flutter pub get

# Jalankan debug
flutter run

# Build APK rilis
flutter build apk --release
```
