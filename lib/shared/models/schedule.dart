class MagangSchedule {
  const MagangSchedule({
    required this.id,
    required this.date,
    required this.status,
    this.shift,
    this.attendance,
  });

  final String id;
  final DateTime date;
  final String status; // normal | cancelled | holiday
  final Map<String, dynamic>? shift;
  final Map<String, dynamic>? attendance;

  factory MagangSchedule.fromJson(Map<String, dynamic> j) => MagangSchedule(
    id:         j['id'] as String,
    date:       DateTime.parse(j['date'] as String),
    status:     j['status'] as String? ?? 'normal',
    shift:      j['shift']      as Map<String, dynamic>?,
    attendance: j['attendance'] as Map<String, dynamic>?,
  );
}
