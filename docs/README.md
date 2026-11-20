# Dokumentasi Magenta (magang-mobile)

Aplikasi mobile berbasis **Flutter** untuk peserta Praktik Kerja Lapangan (PKL) / Magang di lingkungan **Rasi Group** (PT Rasi Bintang, Fiberone, Sigma, FiberStore).

---

## Daftar Dokumen

1. [Arsitektur & Tech Stack](file:///Users/bucin/Developer/ftth/magang-mobile/docs/ARCHITECTURE.md)
   - Tech stack (Flutter 3.10+, Riverpod 2.6, GoRouter, Dio)
   - Struktur direktori (Feature-first structure)
   - State management, routing, & local persistence
   - Keamanan (Secure Storage & Mock Location detection)

2. [Fitur & Modul Aplikasi](file:///Users/bucin/Developer/ftth/magang-mobile/docs/FEATURES.md)
   - Penjelasan detail 19 fitur modul
   - Presensi Selfie + GPS Geofencing
   - Tiket Lapangan Belast
   - Logbook & Laporan Harian
   - Pengajuan Izin/Sakit
   - Tanda Tangan Kontrak Digital
   - Timesheet, Reimbursement, Stipend, & ID Card

3. [Integrasi API](file:///Users/bucin/Developer/ftth/magang-mobile/docs/API_INTEGRATION.md)
   - Integrasi utama dengan `pkl-api` (`https://magang-api.rasibintang.id/api/v1`)
   - Integrasi sekunder dengan `belast` (`https://belast.rasibintang.net.id/api/v1`)
   - Autentikasi JWT Bearer token & auto-logout
   - Penanganan upload multipart (KTM, Foto, CV, Bukti Izin, Nota)

4. [Panduan Instalasi & Pengoperasian](file:///Users/bucin/Developer/ftth/magang-mobile/docs/SETUP_GUIDE.md)
   - Prasyarat (Flutter, Android SDK, CocoaPods)
   - Konfigurasi environment (`--dart-define`)
   - Konfigurasi permission (Kamera, Lokasi/GPS, Storage)
   - Build Android (APK / App Bundle) dan iOS
