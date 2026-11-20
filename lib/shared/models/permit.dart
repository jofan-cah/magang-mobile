class MagangPermit {
  const MagangPermit({
    required this.id,
    required this.date,
    required this.type,
    required this.reason,
    required this.status,
    this.attachment,
    this.notes,
    this.reviewedAt,
  });

  final String id;
  final DateTime date;
  final String type;   // sakit | dispensasi | lainnya
  final String reason;
  final String status; // pending | approved | rejected
  final String? attachment;
  final String? notes;
  final DateTime? reviewedAt;

  bool get isPending  => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  factory MagangPermit.fromJson(Map<String, dynamic> j) => MagangPermit(
    id:         j['id']     as String,
    date:       DateTime.parse(j['date'] as String),
    type:       j['type']   as String? ?? 'lainnya',
    reason:     j['reason'] as String? ?? '',
    status:     j['status'] as String? ?? 'pending',
    attachment: j['attachment'] as String?,
    notes:      j['notes']      as String?,
    reviewedAt: j['reviewed_at'] != null ? DateTime.tryParse(j['reviewed_at'] as String) : null,
  );
}
