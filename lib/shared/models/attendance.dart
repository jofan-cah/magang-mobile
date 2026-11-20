class MagangAttendance {
  const MagangAttendance({
    required this.id,
    required this.date,
    required this.status,
    this.clockIn,
    this.clockInPhoto,
    this.clockInLat,
    this.clockInLng,
    this.clockInAddress,
    this.clockOut,
    this.clockOutPhoto,
    this.clockOutLat,
    this.clockOutLng,
    this.clockOutAddress,
    this.workHours,
    this.isAnomaly = false,
    this.shift,
  });

  final String id;
  final DateTime date;
  final String status; // scheduled|present|late|absent|excused
  final DateTime? clockIn;
  final String? clockInPhoto;
  final double? clockInLat;
  final double? clockInLng;
  final String? clockInAddress;
  final DateTime? clockOut;
  final String? clockOutPhoto;
  final double? clockOutLat;
  final double? clockOutLng;
  final String? clockOutAddress;
  final double? workHours;
  final bool isAnomaly;
  final Map<String, dynamic>? shift;

  bool get hasClockedIn  => clockIn != null;
  bool get hasClockedOut => clockOut != null;

  static double? _d(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  factory MagangAttendance.fromJson(Map<String, dynamic> j) => MagangAttendance(
    id:             j['id'] as String,
    date:           DateTime.parse(j['date'] as String).toLocal(),
    status:         j['status'] as String? ?? 'scheduled',
    clockIn:        j['clock_in']  != null ? DateTime.tryParse(j['clock_in']  as String)?.toLocal() : null,
    clockInPhoto:   j['clock_in_photo']   as String?,
    clockInLat:     _d(j['clock_in_lat']),
    clockInLng:     _d(j['clock_in_lng']),
    clockInAddress: j['clock_in_address'] as String?,
    clockOut:       j['clock_out'] != null ? DateTime.tryParse(j['clock_out'] as String)?.toLocal() : null,
    clockOutPhoto:  j['clock_out_photo']   as String?,
    clockOutLat:    _d(j['clock_out_lat']),
    clockOutLng:    _d(j['clock_out_lng']),
    clockOutAddress:j['clock_out_address'] as String?,
    workHours:      _d(j['work_hours']),
    isAnomaly:      j['is_anomaly'] as bool? ?? false,
    shift:          (j['schedule'] as Map<String, dynamic>?)?['shift'] as Map<String, dynamic>?,
  );
}
