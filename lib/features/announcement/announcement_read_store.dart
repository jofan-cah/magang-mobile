import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan daftar pengumuman yang sudah dibaca siswa di perangkat.
/// Menggunakan kombinasi `id` + `published_at` agar ketika admin menekan
/// "Kirim Ulang" (`published_at` berubah), pengumuman otomatis dianggap baru lagi.
class AnnouncementReadStore {
  static const _prefKey = 'read_announcement_keys_v1';

  static String keyFor(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final pub = (item['published_at'] ?? item['created_at'] ?? '').toString();
    return '${id}_$pub';
  }

  static Future<Set<String>> getReadKeys() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_prefKey) ?? const []).toSet();
  }

  static Future<void> markRead(Map<String, dynamic> item) async {
    final prefs = await SharedPreferences.getInstance();
    final set = (prefs.getStringList(_prefKey) ?? const []).toSet();
    set.add(keyFor(item));
    // Batasi maksimal 200 key terakhir agar storage tetap ringan
    final list = set.length > 200 ? set.skip(set.length - 200).toList() : set.toList();
    await prefs.setStringList(_prefKey, list);
  }

  static Future<void> markAllRead(List<Map<String, dynamic>> items) async {
    if (items.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final set = (prefs.getStringList(_prefKey) ?? const []).toSet();
    for (final item in items) {
      set.add(keyFor(item));
    }
    final list = set.length > 200 ? set.skip(set.length - 200).toList() : set.toList();
    await prefs.setStringList(_prefKey, list);
  }

  static Future<List<Map<String, dynamic>>> filterUnread(
    List<Map<String, dynamic>> items,
  ) async {
    final readKeys = await getReadKeys();
    return items.where((item) => !readKeys.contains(keyFor(item))).toList();
  }
}

