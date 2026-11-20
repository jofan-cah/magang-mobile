import 'package:flutter/material.dart';

const kBg      = Color(0xFFEAE4D9);
const kSurface = Colors.white;
const kPrimary = Color(0xFF1A1A1A);
const kIndigo  = Color(0xFF4F46E5);
const kBrand   = Color(0xFFDC2626);
const kSuccess = Color(0xFF16A34A);
const kWarning = Color(0xFFD97706);
const kError   = Color(0xFFDC2626);
const kMuted   = Color(0xFF94A3B8);

Color statusColor(String status) => switch (status) {
  'present'   => kSuccess,
  'late'      => kWarning,
  'absent'    => kError,
  'excused'   => kIndigo,
  'scheduled' => kMuted,
  'active'    => kSuccess,
  'pending'   => kWarning,
  'completed' => kIndigo,
  'rejected'  => kError,
  'draft'     => kMuted,
  'submitted' => kIndigo,
  'reviewed'  => kSuccess,
  'approved'  => kSuccess,
  _           => kMuted,
};

String statusLabel(String status) => switch (status) {
  'present'   => 'Hadir',
  'late'      => 'Telat',
  'absent'    => 'Absen',
  'excused'   => 'Ijin',
  'scheduled' => 'Terjadwal',
  'active'    => 'Aktif',
  'pending'   => 'Menunggu',
  'completed' => 'Selesai',
  'rejected'  => 'Ditolak',
  'draft'     => 'Draft',
  'submitted' => 'Dikirim',
  'reviewed'  => 'Direview',
  'approved'  => 'Disetujui',
  'sakit'     => 'Sakit',
  'dispensasi'=> 'Dispensasi',
  'lainnya'   => 'Lainnya',
  _           => status,
};
