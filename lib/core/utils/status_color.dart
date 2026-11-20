import 'package:flutter/material.dart';

class StatusColor {
  static const _map = <String, Color>{
    'incomplete': Color(0xFFD97706),
    'pending':    Color(0xFFD97706),
    'active':     Color(0xFF16A34A),
    'completed':  Color(0xFF6B5E52),
    'rejected':   Color(0xFFDC2626),
    'scheduled':  Color(0xFF8C7B6B),
    'present':    Color(0xFF16A34A),
    'late':       Color(0xFFD97706),
    'absent':     Color(0xFFDC2626),
    'excused':    Color(0xFF6B5E52),
    'draft':      Color(0xFF8C7B6B),
    'submitted':  Color(0xFF6B5E52),
    'reviewed':   Color(0xFF16A34A),
    'approved':   Color(0xFF16A34A),
    'rejected2':  Color(0xFFDC2626),
    'normal':     Color(0xFF16A34A),
    'cancelled':  Color(0xFFDC2626),
    'holiday':    Color(0xFF8C7B6B),
    'issued':     Color(0xFF16A34A),
    'revoked':    Color(0xFFDC2626),
  };

  static Color of(String status) => _map[status] ?? const Color(0xFF8C7B6B);
}
