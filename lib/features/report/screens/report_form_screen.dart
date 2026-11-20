import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/api/magang_api.dart';
import '../../../core/utils/date_format.dart';
import '../../../shared/models/report.dart';

// ── DESIGN TOKENS ────────────────────────────────────────────────────────────
class _C {
  static const primary      = Color(0xFFDC2626);
  static const primaryFixed = Color(0xFFFEE2E2);
  static const background   = Color(0xFFF1F5F9);
  static const surface      = Color(0xFFFFFFFF);
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF64748B);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
  static const successBg    = Color(0xFFDCFCE7);
  static const info         = Color(0xFF2563EB);
  static const infoBg       = Color(0xFFDBEAFE);
  static const warning      = Color(0xFFD97706);
  static const warningBg    = Color(0xFFFEF3C7);
  static const error        = Color(0xFFDC2626);
  static const errorBg      = Color(0xFFFEE2E2);
}

class ReportFormScreen extends ConsumerStatefulWidget {
  const ReportFormScreen({super.key, this.reportId});
  final String? reportId;

  @override
  ConsumerState<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends ConsumerState<ReportFormScreen> {
  final _contentCtrl = TextEditingController();
  DateTime _date     = DateTime.now();
  String? _photoPath;
  bool _loading      = false;
  bool _submitting   = false;
  MagangReport? _existing;
  String? _error;

  bool get isEdit => widget.reportId != null;
  bool get isReadOnly => isEdit && _existing != null && !_existing!.isDraft;

  @override
  void initState() {
    super.initState();
    if (isEdit) _loadExisting();
  }

  @override
  void dispose() {
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);
    try {
      final resp = await ref.read(magangApiProvider).getReport(widget.reportId!);
      final r    = MagangReport.fromJson(resp['data'] as Map<String, dynamic>);
      setState(() {
        _existing = r;
        _date     = r.date;
        _contentCtrl.text = r.content;
        _loading  = false;
      });
    } catch (_) {
      setState(() {
        _error   = 'Gagal memuat laporan.';
        _loading = false;
      });
    }
  }

  Future<void> _pickPhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (img != null) {
      setState(() => _photoPath = img.path);
    }
  }

  Future<void> _save() async {
    if (_contentCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Isi laporan kegiatan tidak boleh kosong.');
      return;
    }
    setState(() { _submitting = true; _error = null; });
    try {
      final api = ref.read(magangApiProvider);
      if (isEdit) {
        await api.updateReport(widget.reportId!, content: _contentCtrl.text.trim(), photoPath: _photoPath);
      } else {
        await api.createReport(date: DateFmt.api(_date), content: _contentCtrl.text.trim(), photoPath: _photoPath);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEdit ? 'Laporan berhasil diperbarui.' : 'Draft laporan berhasil disimpan.',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: _C.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        context.pop();
      }
    } catch (e) {
      setState(() {
        _error = 'Gagal menyimpan. Laporan mungkin sudah ada untuk tanggal ini.';
        _submitting = false;
      });
    }
  }

  Future<void> _submit() async {
    if (widget.reportId == null) return;
    setState(() { _submitting = true; _error = null; });
    try {
      await ref.read(magangApiProvider).submitReport(widget.reportId!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Laporan berhasil dikirim ke pembimbing.',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: _C.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        context.pop();
      }
    } catch (_) {
      setState(() {
        _error = 'Gagal mengirim laporan ke pembimbing.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = isReadOnly
        ? 'Detail Laporan'
        : (isEdit ? 'Edit Laporan' : 'Buat Laporan Harian');

    return Scaffold(
      backgroundColor: _C.background,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5))
          : CustomScrollView(
              slivers: [
                // ── App Bar ───────────────────────────────────────────────
                SliverAppBar(
                  expandedHeight: 120,
                  pinned: true,
                  backgroundColor: const Color(0xFF0F172A),
                  surfaceTintColor: Colors.transparent,
                  leading: IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                    ),
                    onPressed: () => context.pop(),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.parallax,
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/dashboard_banner.jpg',
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0xFF0F172A).withValues(alpha: 0.55),
                                const Color(0xFF0F172A).withValues(alpha: 0.88),
                              ],
                            ),
                          ),
                        ),
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(60, 14, 20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isReadOnly
                                      ? 'Informasi lengkap laporan aktivitas magang'
                                      : 'Catat pekerjaan dan progres kamu hari ini',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(20),
                    child: Container(
                      height: 20,
                      decoration: const BoxDecoration(
                        color: _C.background,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                      ),
                    ),
                  ),
                ),

                // ── Body ──────────────────────────────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Status Banner (if viewing existing report)
                      if (_existing != null) ...[
                        _buildStatusBanner(_existing!),
                        const SizedBox(height: 16),
                      ],

                      // Supervisor Note Card (if any)
                      if (_existing?.supervisorNote != null && _existing!.supervisorNote!.isNotEmpty) ...[
                        _buildSupervisorNoteCard(_existing!.supervisorNote!),
                        const SizedBox(height: 16),
                      ],

                      // Tanggal Laporan Card
                      _buildDateCard(),

                      const SizedBox(height: 16),

                      // Konten Kegiatan Card
                      _buildContentCard(),

                      const SizedBox(height: 16),

                      // Lampiran Foto Card
                      _buildPhotoCard(),

                      // Error message if any
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _C.errorBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _C.error.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: _C.error, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12.5,
                                    color: _C.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Action Buttons (Only when editable)
                      if (!isReadOnly) ...[
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _submitting ? null : _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _C.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.save_rounded, size: 18),
                                      const SizedBox(width: 8),
                                      Text(
                                        isEdit ? 'Simpan Perubahan' : 'Simpan Draft Laporan',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),

                        if (isEdit && _existing?.isDraft == true) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed: _submitting ? null : _submit,
                              icon: const Icon(Icons.send_rounded, size: 18),
                              label: Text(
                                'Kirim ke Pembimbing',
                                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _C.primary,
                                side: const BorderSide(color: _C.primary, width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ]),
                  ),
                ),
              ],
            ),
    );
  }

  // ── Status Banner ──────────────────────────────────────────────────────────
  Widget _buildStatusBanner(MagangReport r) {
    final (label, color, bg, icon) = switch (r.status) {
      'reviewed'  => ('Laporan Telah Direview Pembimbing', _C.success, _C.successBg, Icons.check_circle_rounded),
      'submitted' => ('Laporan Terkirim & Menunggu Review', _C.info, _C.infoBg, Icons.schedule_send_rounded),
      'draft'     => ('Status: Draft (Belum Dikirim ke Pembimbing)', _C.warning, _C.warningBg, Icons.edit_note_rounded),
      'rejected'  => ('Laporan Ditolak / Perlu Revisi', _C.error, _C.errorBg, Icons.cancel_rounded),
      _           => (r.status, _C.onSurfaceVar, const Color(0xFFF1F5F9), Icons.info_outline_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Supervisor Note Card ───────────────────────────────────────────────────
  Widget _buildSupervisorNoteCard(String note) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.success.withValues(alpha: 0.3), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _C.successBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.chat_bubble_outline_rounded, color: _C.success, size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                'Catatan Pembimbing',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: _C.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _C.success.withValues(alpha: 0.15)),
            ),
            child: Text(
              note,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: const Color(0xFF14532D),
                height: 1.45,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Date Card ──────────────────────────────────────────────────────────────
  Widget _buildDateCard() {
    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.outlineVar, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEdit ? null : () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _date,
              firstDate: DateTime.now().subtract(const Duration(days: 30)),
              lastDate: DateTime.now(),
              builder: (ctx, child) {
                return Theme(
                  data: Theme.of(ctx).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: _C.primary,
                      onPrimary: Colors.white,
                      onSurface: _C.onSurface,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) setState(() => _date = picked);
          },
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _C.primaryFixed,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.calendar_month_rounded, color: _C.primary, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tanggal Kegiatan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _C.onSurfaceVar,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFmt.dateFull(_date),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _C.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isEdit)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _C.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _C.outlineVar),
                    ),
                    child: Text(
                      'Ubah',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _C.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Content Card ───────────────────────────────────────────────────────────
  Widget _buildContentCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.outlineVar, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.edit_note_rounded, color: _C.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Aktivitas & Pekerjaan Harian',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isReadOnly)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _C.outlineVar),
              ),
              child: Text(
                _contentCtrl.text,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  color: _C.onSurface,
                  height: 1.6,
                ),
              ),
            )
          else
            TextField(
              controller: _contentCtrl,
              maxLines: 8,
              minLines: 5,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                color: _C.onSurface,
                height: 1.5,
              ),
              decoration: InputDecoration(
                hintText: 'Jelaskan aktivitas, pekerjaan teknis, materi yang dipelajari, serta kendala yang kamu hadapi hari ini...',
                hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: const Color(0xFF94A3B8)),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _C.outlineVar),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _C.outlineVar),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _C.primary, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Photo Card ─────────────────────────────────────────────────────────────
  Widget _buildPhotoCard() {
    final existingPhoto = _existing?.photo;
    final hasNewPhoto   = _photoPath != null;
    final hasAnyPhoto   = hasNewPhoto || (existingPhoto != null && existingPhoto.isNotEmpty);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.outlineVar, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.photo_library_outlined, color: _C.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Dokumentasi Kegiatan (Opsional)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasAnyPhoto) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  if (hasNewPhoto)
                    Image.file(
                      File(_photoPath!),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  else
                    Image.network(
                      existingPhoto!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 140,
                        color: _C.background,
                        alignment: Alignment.center,
                        child: const Text('Gagal memuat foto'),
                      ),
                    ),
                  if (!isReadOnly)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: GestureDetector(
                        onTap: () => setState(() => _photoPath = null),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ] else if (!isReadOnly) ...[
            GestureDetector(
              onTap: _pickPhoto,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _C.outlineVar,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: _C.primaryFixed,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_a_photo_outlined, color: _C.primary, size: 24),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Pilih Foto Dokumentasi',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _C.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Format JPG, PNG (maksimal 5MB)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: _C.onSurfaceVar,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Text(
              'Tidak ada lampiran foto dokumentasi.',
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar),
            ),
          ],
        ],
      ),
    );
  }
}
