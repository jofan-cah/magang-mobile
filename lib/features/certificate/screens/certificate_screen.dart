import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/api/magang_api.dart';
import '../../../shared/models/certificate.dart';

class _C {
  static const primary      = Color(0xFFDC2626);
  static const gold         = Color(0xFFD97706);
  static const goldBg       = Color(0xFFFEF3C7);
  static const background   = Color(0xFFF1F5F9);
  static const surface      = Color(0xFFFFFFFF);
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF64748B);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
  static const successBg    = Color(0xFFDCFCE7);
}

class CertificateScreen extends ConsumerStatefulWidget {
  const CertificateScreen({super.key});

  @override
  ConsumerState<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends ConsumerState<CertificateScreen> {
  MagangCertificate? _certificate;
  bool _loading = true;
  bool _loadingPdf = false;
  bool _saving = false;
  String? _error;
  String? _pdfPath;
  int _totalPages = 0;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _pdfPath = null;
    });

    try {
      final resp = await ref.read(magangApiProvider).getMyCertificate();
      final data = resp['data'] as Map<String, dynamic>?;
      final certMap = data?['certificate'] as Map<String, dynamic>?;
      final downloadUrl = data?['download_url'] as String?;

      if (certMap == null) {
        if (mounted) {
          setState(() {
            _certificate = null;
            _loading = false;
          });
        }
        return;
      }

      final cert = MagangCertificate.fromJson(certMap, downloadUrl: downloadUrl);
      if (mounted) {
        setState(() {
          _certificate = cert;
          _loading = false;
        });
      }

      if (cert.isIssued && downloadUrl != null && downloadUrl.isNotEmpty) {
        await _loadPdfPreview(downloadUrl, cert.certificateNumber);
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _certificate = null;
          _loading = false;
          // 404 berarti sertifikat belum terbit (bukan error jaringan)
          if (e.response?.statusCode != 404) {
            _error = e.response?.data is Map
                ? (e.response!.data['message'] as String? ?? 'Gagal memuat data sertifikat.')
                : 'Gagal memuat data sertifikat.';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Gagal memuat data sertifikat.';
        });
      }
    }
  }

  Future<void> _loadPdfPreview(String url, String certNumber) async {
    setState(() => _loadingPdf = true);
    try {
      final bytes = await ref.read(magangApiProvider).downloadFromUrl(url);
      final dir = await getTemporaryDirectory();
      final safeName = certNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${dir.path}/sertifikat_$safeName.pdf');
      await file.writeAsBytes(bytes, flush: true);
      if (mounted) {
        setState(() {
          _pdfPath = file.path;
          _loadingPdf = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingPdf = false);
    }
  }

  Future<void> _savePdf() async {
    final cert = _certificate;
    final url = cert?.downloadUrl;
    if (cert == null || url == null || url.isEmpty) return;

    setState(() => _saving = true);
    try {
      final bytes = _pdfPath != null && await File(_pdfPath!).exists()
          ? await File(_pdfPath!).readAsBytes()
          : await ref.read(magangApiProvider).downloadFromUrl(url);

      final dir = await getApplicationDocumentsDirectory();
      final safeName = cert.certificateNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${dir.path}/sertifikat_$safeName.pdf');
      await file.writeAsBytes(bytes, flush: true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Sertifikat PDF berhasil disimpan (${file.path.split('/').last}).',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _C.success,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menyimpan file PDF sertifikat.',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _C.primary,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openFullScreenPdf() {
    if (_pdfPath == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullScreenPdfPage(
          pdfPath: _pdfPath!,
          title: _certificate?.certificateNumber ?? 'Sertifikat Magang',
        ),
      ),
    );
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('d MMMM yyyy', 'id_ID').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Sertifikat Magang',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 21),
            tooltip: 'Muat Ulang',
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5))
          : RefreshIndicator(
              color: _C.primary,
              onRefresh: _load,
              child: _error != null
                  ? _buildErrorState()
                  : _certificate == null || !_certificate!.isIssued
                      ? _buildEmptyState()
                      : _buildIssuedBody(_certificate!),
            ),
    );
  }

  Widget _buildErrorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 80),
        const Icon(Icons.error_outline_rounded, size: 52, color: _C.onSurfaceVar),
        const SizedBox(height: 12),
        Text(
          _error!,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(fontSize: 14, color: _C.onSurfaceVar),
        ),
        const SizedBox(height: 16),
        Center(
          child: FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba Lagi'),
            style: FilledButton.styleFrom(
              backgroundColor: _C.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 56),
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _C.outlineVar),
          ),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: _C.goldBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  size: 38,
                  color: _C.gold,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Sertifikat Belum Tersedia',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sertifikat magang akan otomatis muncul di sini setelah program magang selesai dan diterbitkan oleh admin.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  height: 1.5,
                  color: _C.onSurfaceVar,
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Cek Ulang Status'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _C.onSurface,
                  side: const BorderSide(color: _C.outlineVar),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIssuedBody(MagangCertificate cert) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
      children: [
        // ── Status & Info Card ─────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.14),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: Color(0xFFFBBF24),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _C.successBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_rounded, size: 12, color: _C.success),
                              const SizedBox(width: 4),
                              Text(
                                'Resmi Terbit',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: _C.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cert.certificateNumber.isNotEmpty ? cert.certificateNumber : 'Sertifikat PKL',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(color: Colors.white.withValues(alpha: 0.12), height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.calendar_today_rounded, size: 14, color: Colors.white.withValues(alpha: 0.65)),
                  const SizedBox(width: 6),
                  Text(
                    'Diterbitkan: ${_formatDate(cert.issuedAt)}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── Preview PDF Card ───────────────────────────────────────────
        Container(
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _C.outlineVar),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
                child: Row(
                  children: [
                    const Icon(Icons.picture_as_pdf_rounded, size: 18, color: _C.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _totalPages > 0
                            ? 'Preview Sertifikat (Hal ${_currentPage + 1}/$_totalPages)'
                            : 'Preview Sertifikat',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _C.onSurface,
                        ),
                      ),
                    ),
                    if (_pdfPath != null)
                      TextButton.icon(
                        onPressed: _openFullScreenPdf,
                        icon: const Icon(Icons.fullscreen_rounded, size: 18),
                        label: const Text('Layar Penuh'),
                        style: TextButton.styleFrom(
                          foregroundColor: _C.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          textStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, color: _C.outlineVar),
              SizedBox(
                height: 290,
                child: _loadingPdf
                    ? const Center(child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5))
                    : _pdfPath != null
                        ? PDFView(
                            filePath: _pdfPath!,
                            enableSwipe: true,
                            swipeHorizontal: true,
                            autoSpacing: true,
                            pageFling: true,
                            fitPolicy: FitPolicy.BOTH,
                            onRender: (pages) {
                              if (mounted) setState(() => _totalPages = pages ?? 0);
                            },
                            onPageChanged: (page, total) {
                              if (mounted) {
                                setState(() {
                                  _currentPage = page ?? 0;
                                  _totalPages = total ?? _totalPages;
                                });
                              }
                            },
                          )
                        : Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                'Preview PDF belum dapat dimuat. Tekan tombol Simpan PDF di bawah untuk mengunduh.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(fontSize: 12.5, color: _C.onSurfaceVar),
                              ),
                            ),
                          ),
              ),
              if (_totalPages > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: Text(
                      'Geser ke kiri/kanan untuk melihat halaman Daftar Nilai',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.onSurfaceVar),
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── Action Buttons ─────────────────────────────────────────────
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _saving || cert.downloadUrl == null ? null : _savePdf,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded, size: 19),
            label: Text(_saving ? 'Menyimpan...' : 'Unduh Sertifikat (PDF)'),
            style: FilledButton.styleFrom(
              backgroundColor: _C.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FullScreenPdfPage extends StatelessWidget {
  const _FullScreenPdfPage({required this.pdfPath, required this.title});

  final String pdfPath;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: Text(
          title,
          style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      body: PDFView(
        filePath: pdfPath,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: false,
        fitPolicy: FitPolicy.BOTH,
      ),
    );
  }
}

