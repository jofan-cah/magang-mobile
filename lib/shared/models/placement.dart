class MagangPlacement {
  const MagangPlacement({
    required this.id,
    required this.status,
    this.appliedAt,
    this.startedAt,
    this.endedAt,
    this.rejectionReason,
    this.pembimbingName,
    this.program,
    this.company,
    this.division,
  });

  final String id;
  final String status; // pending | active | completed | rejected
  final DateTime? appliedAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final String? rejectionReason;
  final String? pembimbingName;
  final Map<String, dynamic>? program;
  final Map<String, dynamic>? company;
  final Map<String, dynamic>? division;

  bool get isPending   => status == 'pending';
  bool get isActive    => status == 'active';
  bool get isCompleted => status == 'completed';
  bool get isRejected  => status == 'rejected';

  factory MagangPlacement.fromJson(Map<String, dynamic> j) => MagangPlacement(
    id:               j['id'] as String,
    status:           j['status'] as String? ?? 'pending',
    appliedAt:        j['applied_at'] != null ? DateTime.tryParse(j['applied_at'] as String) : null,
    startedAt:        j['started_at'] != null ? DateTime.tryParse(j['started_at'] as String) : null,
    endedAt:          j['ended_at']   != null ? DateTime.tryParse(j['ended_at']   as String) : null,
    rejectionReason:  j['rejection_reason'] as String?,
    pembimbingName:   j['pembimbing_name']  as String?,
    program:          j['program']  as Map<String, dynamic>?,
    company:          j['company']  as Map<String, dynamic>?,
    division:         j['division'] as Map<String, dynamic>?,
  );
}
