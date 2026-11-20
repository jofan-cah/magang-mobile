class MagangCertificate {
  const MagangCertificate({
    required this.id,
    required this.certificateNumber,
    required this.status,
    this.issuedAt,
    this.qrToken,
    this.downloadUrl,
  });

  final String id;
  final String certificateNumber;
  final String status; // pending | issued | revoked
  final DateTime? issuedAt;
  final String? qrToken;
  final String? downloadUrl;

  bool get isIssued  => status == 'issued';
  bool get isRevoked => status == 'revoked';

  factory MagangCertificate.fromJson(Map<String, dynamic> j, {String? downloadUrl}) =>
      MagangCertificate(
        id:                j['id']                 as String,
        certificateNumber: j['certificate_number'] as String? ?? '',
        status:            j['status']             as String? ?? 'pending',
        issuedAt:          j['issued_at'] != null ? DateTime.tryParse(j['issued_at'] as String) : null,
        qrToken:           j['qr_token']  as String?,
        downloadUrl:       downloadUrl,
      );
}
