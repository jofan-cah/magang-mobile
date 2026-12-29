import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api/magang_api.dart';
import 'app_version.dart';

/// Helper terpusat untuk cek versi aplikasi ke backend (`GET /public/app-version`).
/// Seluruh keputusan `needs_update` dan `force_update` 100% berasal dari backend.
class AppUpdateGuard {
  static bool _showingDialog = false;

  /// Mengembalikan `true` jika aplikasi diblokir oleh `force_update` (jangan lanjutkan aksi/navigasi).
  static Future<bool> checkAndShow(BuildContext context, WidgetRef ref) async {
    if (_showingDialog) return true;

    try {
      final resp = await ref.read(magangApiProvider).getAppVersion(
        version: AppVersion.version,
        build: AppVersion.buildNumber,
        platform: Platform.isIOS ? 'ios' : 'android',
      );
      final data = resp['data'] as Map<String, dynamic>?;
      if (data == null || !context.mounted) return false;

      if (data['needs_update'] != true) return false;

      final forceUpdate = data['force_update'] == true;
      final title = (data['title'] as String?)?.trim() ??
          (forceUpdate ? 'Pembaruan Wajib' : 'Pembaruan Tersedia');
      final message = (data['message'] as String?)?.trim() ??
          'Pembaruan aplikasi tersedia.';
      final storeUrl = (data['store_url'] as String?)?.trim() ?? '';
      final storeLabel = (data['store_label'] as String?)?.trim() ??
          (Platform.isIOS ? 'App Store' : 'Play Store');
      final notes = (data['notes'] as String?)?.trim() ?? '';

      _showingDialog = true;
      try {
        await showDialog<void>(
          context: context,
          barrierDismissible: !forceUpdate,
          builder: (ctx) => PopScope(
            canPop: !forceUpdate,
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.system_update_rounded,
                      color: Color(0xFFDC2626),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      height: 1.5,
                      color: const Color(0xFF475569),
                    ),
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        notes,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          height: 1.45,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                if (!forceUpdate)
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'Nanti Saja',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                FilledButton.icon(
                  onPressed: () async {
                    if (storeUrl.isNotEmpty) {
                      final uri = Uri.tryParse(storeUrl);
                      if (uri != null) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: Text('Update di $storeLabel'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } finally {
        _showingDialog = false;
      }

      return forceUpdate;
    } catch (_) {
      return false;
    }
  }
}

