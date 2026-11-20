import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/api/magang_api.dart';
import '../../../core/utils/date_format.dart';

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
  static const error        = Color(0xFFDC2626);
  static const errorBg      = Color(0xFFFEE2E2);
}

class TimesheetFormScreen extends ConsumerStatefulWidget {
  const TimesheetFormScreen({super.key});
  @override
  ConsumerState<TimesheetFormScreen> createState() => _TimesheetFormScreenState();
}

class _TimesheetFormScreenState extends ConsumerState<TimesheetFormScreen> {
  final _projectCtrl = TextEditingController();
  final _descCtrl    = TextEditingController();
  DateTime _date     = DateTime.now();
  double _estimated  = 8.0;
  double _actual     = 8.0;
  bool _submitting   = false;
  String? _error;

  @override
  void dispose() {
    _projectCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_projectCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nama aktivitas atau project wajib diisi.');
      return;
    }
    setState(() { _submitting = true; _error = null; });
    try {
      await ref.read(magangApiProvider).createTimesheet(
        date: DateFmt.api(_date),
        projectName: _projectCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        estimatedHours: _estimated,
        actualHours: _actual,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Timesheet berhasil disimpan.',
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
        _error = 'Gagal menyimpan timesheet. Silakan coba lagi.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final diff = _actual - _estimated;

    return Scaffold(
      backgroundColor: _C.background,
      body: CustomScrollView(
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
                            'Catat Timesheet',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Rekam jam kerja dan aktivitas tugas magang',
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

          // ── Form Body ─────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Tanggal Card
                _buildDateCard(),

                const SizedBox(height: 16),

                // Informasi Project & Kegiatan Card
                _buildProjectCard(),

                const SizedBox(height: 16),

                // Jam Kerja (Estimasi & Realisasi) Card
                _buildHoursCard(diff),

                // Error Banner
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

                const SizedBox(height: 24),

                // Submit Button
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
                                'Simpan Timesheet',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ]),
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
          onTap: () async {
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
                        'Tanggal Timesheet',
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _C.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _C.outlineVar),
                  ),
                  child: Text(
                    'Pilih',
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

  // ── Project & Description Card ─────────────────────────────────────────────
  Widget _buildProjectCard() {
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
              const Icon(Icons.business_center_outlined, color: _C.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Aktivitas & Project',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _projectCtrl,
            style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: _C.onSurface),
            decoration: InputDecoration(
              labelText: 'Nama Project / Pekerjaan *',
              hintText: 'Contoh: Instalasi FTTH Cluster Bintang',
              labelStyle: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar, fontSize: 13),
              hintStyle: GoogleFonts.plusJakartaSans(color: const Color(0xFF94A3B8), fontSize: 13),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _C.outlineVar),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _C.outlineVar),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _C.primary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            style: GoogleFonts.plusJakartaSans(fontSize: 13.5, color: _C.onSurface),
            decoration: InputDecoration(
              labelText: 'Keterangan Tambahan (Opsional)',
              hintText: 'Rincian lingkup tugas yang dikerjakan...',
              labelStyle: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar, fontSize: 13),
              hintStyle: GoogleFonts.plusJakartaSans(color: const Color(0xFF94A3B8), fontSize: 13),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _C.outlineVar),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _C.outlineVar),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _C.primary, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Hours Stepper Card ─────────────────────────────────────────────────────
  Widget _buildHoursCard(double diff) {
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
              const Icon(Icons.timer_outlined, color: _C.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Alokasi Waktu Kerja',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildHourPicker('Estimasi (Jam)', _estimated, (v) => setState(() => _estimated = v)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildHourPicker('Aktual (Jam)', _actual, (v) => setState(() => _actual = v)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: diff >= 0 ? _C.successBg : _C.errorBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: (diff >= 0 ? _C.success : _C.error).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  diff >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  color: diff >= 0 ? _C.success : _C.error,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'Selisih Waktu: ${diff >= 0 ? "+" : ""}${diff.toStringAsFixed(1)} Jam',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: diff >= 0 ? _C.success : _C.error,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHourPicker(String label, double value, ValueChanged<double> onChange) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _C.onSurfaceVar,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove_circle_outline_rounded, color: _C.primary, size: 20),
                onPressed: value > 0.5 ? () => onChange(double.parse((value - 0.5).toStringAsFixed(1))) : null,
              ),
              Text(
                value.toStringAsFixed(1),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add_circle_outline_rounded, color: _C.primary, size: 20),
                onPressed: value < 16 ? () => onChange(double.parse((value + 0.5).toStringAsFixed(1))) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
