/// Versi aplikasi saat ini — jaga agar selalu sinkron dengan `pubspec.yaml`.
class AppVersion {
  static const String version = '1.0.5';
  static const int buildNumber = 8;

  static String get display => '$version+$buildNumber';

  /// Kembalikan `true` jika versi atau build saat ini lebih rendah dari batas minimal.
  static bool isOutdated({
    required String minVersion,
    required int minBuild,
  }) {
    final cmp = _compareSemver(version, minVersion);
    if (cmp < 0) return true;
    if (cmp > 0) return false;
    return buildNumber < minBuild;
  }

  static int _compareSemver(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e.trim()) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e.trim()) ?? 0).toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}

