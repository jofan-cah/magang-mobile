# Panduan Setup & Menjalankan — Magenta (magang-mobile)

Panduan instalasi dan menjalankan proyek Flutter **Magenta**.

---

## 1. Prasyarat Lingkungan

- **Flutter SDK**: Versi >= 3.10.4
- **Dart SDK**: Versi >= 3.0.0
- **Android Studio / Xcode** dengan Android SDK & Command Line Tools
- **Java**: JDK 17 atau 21

Periksa instalasi Flutter:
```bash
flutter doctor -v
```

---

## 2. Instalasi Dependensi

Jalankan perintah berikut di direktori `magang-mobile`:
```bash
cd /Users/bucin/Developer/ftth/magang-mobile
flutter pub get
```

---

## 3. Konfigurasi Izin Sistem (Permissions)

### Android (`android/app/src/main/AndroidManifest.xml`)
Aplikasi memerlukan izin:
- `android.permission.INTERNET`
- `android.permission.CAMERA`
- `android.permission.ACCESS_FINE_LOCATION`
- `android.permission.ACCESS_COARSE_LOCATION`
- `android.permission.READ_EXTERNAL_STORAGE` / `READ_MEDIA_IMAGES`

### iOS (`ios/Runner/Info.plist`)
Deskripsi penggunaan wajib tercantum:
- `NSCameraUsageDescription` (Untuk foto selfie presensi)
- `NSLocationWhenInUseUsageDescription` (Untuk validasi radius lokasi kerja)
- `NSPhotoLibraryUsageDescription` (Untuk upload berkas kuitansi & dokumen)

---

## 4. Menjalankan Aplikasi di Mode Debug

### Default Environment:
```bash
flutter run
```

### Dengan Custom Endpoint API:
```bash
flutter run \
  --dart-define=API_URL=https://magang-api.rasibintang.id/api/v1 \
  --dart-define=BELAST_URL=https://belast.rasibintang.net.id/api/v1
```

---

## 5. Build Rilis (Production)

### Android APK:
```bash
flutter build apk --release
```
Berkas APK tersimpan di `build/app/outputs/flutter-apk/app-release.apk`.

### Android App Bundle (AAB untuk Play Store):
```bash
flutter build appbundle --release
```

### iOS (IPA):
```bash
flutter build ipa --release
```
