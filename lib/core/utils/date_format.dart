import 'package:intl/intl.dart';

class DateFmt {
  static final _date       = DateFormat('d MMMM yyyy', 'id_ID');
  static final _dateFull   = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  static final _dateShort  = DateFormat('d MMM yyyy', 'id_ID');
  static final _monthShort = DateFormat('MMM', 'id_ID');
  static final _datetime  = DateFormat('d MMM yyyy, HH:mm', 'id_ID');
  static final _time      = DateFormat('HH:mm');
  static final _api       = DateFormat('yyyy-MM-dd');
  static final _monthYear = DateFormat('MMMM yyyy', 'id_ID');

  static String date(DateTime d)       => _date.format(d);
  static String dateFull(DateTime d)   => _dateFull.format(d);
  static String dateShort(DateTime d)  => _dateShort.format(d);
  static String monthShort(DateTime d) => _monthShort.format(d);
  static String datetime(DateTime d)  => _datetime.format(d);
  static String time(DateTime d)      => _time.format(d);
  static String api(DateTime d)       => _api.format(d);
  static String monthYear(DateTime d) => _monthYear.format(d);

  static String? dateOrNull(DateTime? d)     => d == null ? null : date(d);
  static String? datetimeOrNull(DateTime? d) => d == null ? null : datetime(d);

  /// Format decimal jam ke "X Jam Y Menit".
  /// Menit dibulatkan ke kelipatan 6 (0.1 jam = 6 menit).
  static String workHours(double hours) {
    final totalMinutes = (hours.abs() * 60).round();
    final h = totalMinutes ~/ 60;
    final rawMin = totalMinutes % 60;
    // Bulatin ke kelipatan 6 terdekat
    final m = ((rawMin / 6).round() * 6).clamp(0, 54);
    if (h == 0) return '$m Menit';
    if (m == 0) return '$h Jam';
    return '$h Jam $m Menit';
  }
}
