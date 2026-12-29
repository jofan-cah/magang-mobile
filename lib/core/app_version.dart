/// Identitas versi aplikasi saat ini — jaga agar selalu sinkron dengan `pubspec.yaml`.
/// Seluruh validasi versi / force-update dilakukan di backend (`GET /public/app-version`).
class AppVersion {
  static const String version = '1.0.6';
  static const int buildNumber = 9;

  static String get display => '$version+$buildNumber';
}
