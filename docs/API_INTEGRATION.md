# Integrasi API — Magenta (magang-mobile)

Aplikasi Magenta berkomunikasi dengan 2 backend utama:
1. **PKL API (`pkl-api`)**: Backend inti sistem magang (Laravel 13).
2. **Belast API (`belast`)**: Backend sistem dispatch dan tiket lapangan FTTH Fiberone.

---

## 1. Konfigurasi Environment & Base URL

Diatur pada [env.dart](file:///Users/bucin/Developer/ftth/magang-mobile/lib/core/env.dart):
- **PKL API Default**: `https://magang-api.rasibintang.id/api/v1`
- **Belast API Default**: `https://belast.rasibintang.net.id/api/v1`

Dapat dioverride via `--dart-define` saat compile:
```bash
flutter run --dart-define=API_URL=https://staging-api.rasibintang.id/api/v1
```

---

## 2. Standar Header & Interceptor

### Header Default
- `Accept: application/json`
- `Authorization: Bearer <token_jwt>` (diambil secara otomatis oleh `DioClient` dari `FlutterSecureStorage`).

### Multipart Request
Untuk endpoint yang mengirimkan berkas (foto presensi, berkas CV, nota reimbursement):
- Header otomatis diset `Content-Type: multipart/form-data` oleh `Dio.FormData`.

### Error Response Standard
Semua response error mengikuti format:
```json
{
  "message": "Pesan deskripsi kesalahan.",
  "errors": {
    "field_name": ["Detail pesan validasi."]
  }
}
```

---

## 3. Matriks Endpoint Utama (`pkl-api`)

| Kategori | Method | Endpoint | Deskripsi |
|---|---|---|---|
| **Auth** | POST | `/auth/student/login` | Login siswa (Email / NISN + Password) |
| | GET | `/auth/student/me` | Profil data user aktif |
| | GET | `/auth/registration-status` | Cek status pembukaan pendaftaran |
| | POST | `/register` | Registrasi siswa baru |
| | POST | `/auth/student/forgot-password` | Kirim tautan reset password |
| | POST | `/auth/student/reset-password` | Eksekusi reset password |
| | POST | `/auth/change-password` | Ganti password |
| | DELETE | `/my/account` | Hapus akun siswa |
| **Public** | GET | `/public/schools` | List sekolah terdaftar |
| | GET | `/public/schools/:id/supervisors` | Pembimbing per sekolah |
| | GET | `/public/programs` | Program magang |
| | GET | `/public/majors` | Autocomplete data jurusan |
| | GET | `/public/announcements` | Pengumuman umum |
| **Dashboard** | GET | `/my/dashboard` | KPI & ringkasan profil |
| **Profil & Berkas**| GET | `/my/profile` | Rincian profil & dokumen |
| | PUT | `/my/profile` | Upload berkas & lengkapi biodata |
| | PATCH | `/my/profile/basic` | Update data kontak dasar |
| | GET | `/my/placement` | Informasi DUDI & penempatan |
| **Presensi** | GET | `/my/attendance` | Riwayat presensi bulanan |
| | POST | `/attendance/clock-in` | Presensi masuk (Foto + GPS + Mock flag) |
| | POST | `/attendance/clock-out` | Presensi pulang (Foto + GPS + Mock flag) |
| **Izin / Cuti** | GET | `/my/permits` | Daftar permohonan izin |
| | POST | `/permits` | Pengajuan izin baru + attachment |
| | PUT | `/permits/:id` | Update permohonan izin |
| **Laporan** | GET | `/my/reports` | Daftar logbook harian |
| | POST | `/reports` | Buat logbook harian baru |
| | POST | `/reports/:id?_method=PUT`| Edit laporan |
| | PATCH | `/reports/:id/submit` | Finalisasi submit laporan |
| **Kontrak** | GET | `/my/contracts` | Daftar kontrak perjanjian |
| | POST | `/my/contracts/:id/sign` | Submit tanda tangan digital (Base64) |
| | GET | `/contracts/:id/download` | Unduh berkas kontrak (bytes) |
| **Onboarding** | GET | `/my/onboarding` | Task checklist orientasi |
| | PATCH | `/onboarding/:id/complete`| Tandai task orientasi selesai |
| **Timesheet** | GET | `/my/timesheets` | Daftar rekaman waktu proyek |
| | POST | `/my/timesheets` | Catat timesheet baru |
| | PATCH | `/timesheets/:id/submit` | Submit timesheet |
| **Reimbursement**| GET | `/my/reimbursements` | Riwayat reimbursement |
| | POST | `/reimbursements` | Ajukan reimbursement + nota |
| | DELETE | `/reimbursements/:id` | Batalkan pengajuan |
| **Stipend** | GET | `/my/stipends` | Rincian uang saku |
| **ID Card** | GET | `/my/idcard` | Unduh PDF ID Card peserta |
| **Sertifikat** | GET | `/my/certificate` | Info & download sertifikat |
| | GET | `/my/logbook` | Download rekapitulasi logbook (PDF) |

---

## 4. Matriks Endpoint Belast (`belast-api`)

| Kategori | Method | Endpoint | Query Param | Deskripsi |
|---|---|---|---|---|
| **Tiket Lapangan** | GET | `/magang/tickets/today` | `nisn`, `name` | Mengambil daftar tiket instalasi/maintenance hari ini |

URL basis belast diperoleh secara dinamis berdasarkan konfigurasi DUDI/Placement siswa.
