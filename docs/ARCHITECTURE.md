# Arsitektur & Tech Stack — Magenta (magang-mobile)

## 1. Overview
**Magenta** adalah aplikasi mobile cross-platform (Android & iOS) yang dibangun menggunakan **Flutter** untuk mendampingi peserta magang / PKL di Rasi Group sepanjang masa program berlangsung, mulai dari registrasi berkas, onboarding, absensi, penugasan tiket lapangan, pelaporan logbook harian, klaim reimbursement, hingga pengunduhan sertifikat dan ID card digital.

---

## 2. Tech Stack

| Layer | Teknologi | Versi | Keterangan |
|---|---|---|---|
| **Framework** | Flutter | SDK ^3.10.4 | Cross-platform UI toolkit |
| **State Management** | `flutter_riverpod` | ^2.6.1 | Provider-based reactive state management |
| **Routing** | `go_router` | ^14.8.1 | Declarative URL-based routing & auth redirects |
| **Networking** | `dio` | ^5.8.0+1 | HTTP client, interceptors, multipart upload |
| **Secure Storage** | `flutter_secure_storage` | ^9.2.4 | Enkripsi token JWT di Keychain / Keystore |
| **Key-Value Cache** | `shared_preferences` | ^2.5.3 | Local preferences & non-sensitive cache |
| **Location & Geofence** | `geolocator`, `geocoding` | ^13.0.3, ^3.0.0 | Koordinat GPS presisi, anti-fake GPS detection |
| **Camera & Media** | `camera`, `image_picker`, `file_picker` | ^0.12, ^1.1, ^8.3 | Pengambilan selfie clock-in, dokumen PDF/foto |
| **Document & QR** | `flutter_pdfview`, `qr_flutter` | ^1.3.2, ^4.1.0 | Preview dokumen PDF & rendering barcode/QR |
| **Typography & UI** | `google_fonts`, `cached_network_image`, `shimmer` | ^6.2, ^3.4, ^3.0 | Modern aesthetics & skeleton loaders |

---

## 3. Struktur Direktori Proyek

Arsitektur aplikasi menerapkan pola **Feature-First**:

```
magang-mobile/
├── assets/
│   ├── images/              # Logo, icon, ilustrasi
│   └── videos/              # Video tutorial onboarding
├── lib/
│   ├── main.dart            # Entrypoint Flutter app
│   ├── app.dart             # Root MaterialApp.router & Riverpod scope
│   ├── core/
│   │   ├── api/             # HTTP clients (DioClient, MagangApi, BelastApi)
│   │   ├── env.dart         # Environment variables (API base URLs)
│   │   ├── router/          # AppRouter & GoRouter config + navigation guards
│   │   ├── storage/         # Secure storage wrapper & local preference service
│   │   ├── theme/           # App colors, typography, input & card styles
│   │   └── utils/           # Formatters (currency, date), validator, helpers
│   ├── features/            # 19 modul fitur fungsional
│   │   ├── attendance/      # Clock-in/out selfie, GPS, riwayat absensi
│   │   ├── auth/            # Login siswa, lupa password, reset password
│   │   ├── certificate/     # Download sertifikat & logbook magang
│   │   ├── contract/        # Tanda tangan SPK / MoU magang digital
│   │   ├── dashboard/       # Ringkasan KPI, kuota absensi, status penempatan
│   │   ├── home/            # Bottom navigation bar (5 tab utama)
│   │   ├── idcard/          # ID Card peserta magang + barcode / QR
│   │   ├── onboarding/      # Checklist orientasi & materi pengenalan
│   │   ├── permit/          # Form pengajuan cuti, sakit (surat dokter), izin
│   │   ├── placement/       # Data DUDI, divisi, pembimbing & mentor
│   │   ├── profile/         # Edit biodata, upload berkas (KTM, CV, Rekening)
│   │   ├── register/        # Pendaftaran akun siswa baru
│   │   ├── reimbursement/   # Pengajuan klaim operasional & upload nota
│   │   ├── report/          # Logbook aktivitas harian & approval status
│   │   ├── schedule/        # Jadwal shift kerja & hari libur
│   │   ├── splash/          # Splash screen & token verification check
│   │   ├── stipend/         # Slip uang saku & status transfer
│   │   ├── ticket/          # Integrasi penugasan tiket lapangan Belast
│   │   └── timesheet/       # Pencatatan jam kerja proyek / task
│   └── shared/              # Reusable widgets (CustomButton, Dialogs, EmptyState)
└── test/                    # Unit & widget tests
```

---

## 4. Pola Autentikasi & Routing Guard

1. **Splash Screen Check**:
   Saat aplikasi dibuka, `authProvider` membaca token tersimpan di `FlutterSecureStorage`.
   - Jika ada token: panggil `GET /auth/student/me`. Jika valid, arahkan ke `/home`.
   - Jika token tidak valid / expired: hapus token dan redirect ke `/login`.
   - Jika belum login: arahkan ke `/login`.

2. **GoRouter Redirect**:
   `routerProvider` memantau `authProvider` secara reaktif:
   ```dart
   if (isInitial) return '/splash';
   if (!isAuthenticated && loc != '/login') return '/login';
   if (isAuthenticated && (loc == '/login' || loc == '/splash')) return '/home';
   ```

3. **Bottom Navigation**:
   `/home` mengelola 5 tab utama:
   - Index 0: **Beranda** (DashboardScreen)
   - Index 1: **Absensi** (AttendanceScreen)
   - Index 2: **Ticket** (TodayTicketsScreen)
   - Index 3: **Laporan** (ReportsScreen)
   - Index 4: **Profil** (ProfileScreen)

---

## 5. Keamanan & Anti-Fraud

- **Fake GPS / Mock Location Detection**:
  Saat melakukan presensi (`clockIn` / `clockOut`), sistem memeriksa flag `isMocked` via `Geolocator`. Data dikirim ke server (`is_mock: '1'`) untuk menandai absensi yang mencurigakan.
- **Selfie Verification**:
  Presensi wajib menyertakan foto selfie kamera depan langsung pada saat jam kerja.
- **Secure Token Storage**:
  JWT disimpan di storage terenkripsi bawaan OS (Keychain iOS dan Android Keystore), bukan di plain storage/SharedPreferences.
