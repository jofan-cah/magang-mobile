import '../../core/env.dart';

class MagangReport {
  const MagangReport({
    required this.id,
    required this.date,
    required this.content,
    required this.status,
    this.photo,
    this.supervisorNote,
    this.reviewedAt,
  });

  final String id;
  final DateTime date;
  final String content;
  final String status; // draft | submitted | reviewed
  final String? photo;
  final String? supervisorNote;
  final DateTime? reviewedAt;

  bool get isDraft     => status == 'draft';
  bool get isSubmitted => status == 'submitted';
  bool get isReviewed  => status == 'reviewed';

  factory MagangReport.fromJson(Map<String, dynamic> j) {
    final rawPhoto = (j['photo_url'] ?? j['photo']) as String?;
    String? formattedPhoto = rawPhoto;
    if (rawPhoto != null && rawPhoto.trim().isNotEmpty && !rawPhoto.startsWith('http')) {
      final baseStorage = Env.apiUrl.replaceAll(RegExp(r'/api/v1/?$'), '');
      final cleanPath = rawPhoto.startsWith('/') ? rawPhoto.substring(1) : rawPhoto;
      final withStorage = cleanPath.startsWith('storage/') ? cleanPath : 'storage/$cleanPath';
      formattedPhoto = '$baseStorage/$withStorage';
    }

    return MagangReport(
      id:             j['id'] as String,
      date:           DateTime.parse((j['date'] as String).substring(0, 10)),
      content:        j['content'] as String? ?? '',
      status:         j['status']  as String? ?? 'draft',
      photo:          formattedPhoto,
      supervisorNote: j['supervisor_note'] as String?,
      reviewedAt:     j['reviewed_at'] != null ? DateTime.tryParse(j['reviewed_at'] as String) : null,
    );
  }
}
