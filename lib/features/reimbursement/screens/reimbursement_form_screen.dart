import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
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
  static const error        = Color(0xFFDC2626);
  static const errorBg      = Color(0xFFFEE2E2);
}

class ReimbursementFormScreen extends ConsumerStatefulWidget {
  const ReimbursementFormScreen({super.key});
  @override
  ConsumerState<ReimbursementFormScreen> createState() => _ReimbursementFormScreenState();
}

class _ReimbursementFormScreenState extends ConsumerState<ReimbursementFormScreen> {
  final _descCtrl   = TextEditingController();
  final _amountCtrl = TextEditingController();
  DateTime _date    = DateTime.now();
  String _type      = 'transport';
  String? _filePath;
  String? _fileName;
  bool _submitting  = false;
  String? _error;

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result != null) {
      setState(() {
        _filePath = result.files.single.path;
        _fileName = result.files.single.name;
      });
    }
  }

  Future<void> _submit() async {
    final desc = _descCtrl.text.trim();
    final amountStr = _amountCtrl.text.trim().replaceAll('.', '');
    final amount = int.tryParse(amountStr) ?? 0;

    if (desc.isEmpty) {
      setState(() => _error = 'Deskripsi pengeluaran wajib diisi.');
      return;
    }
    if (amount <= 0) {
      setState(() => _error = 'Jumlah pengeluaran harus lebih dari Rp 0.');
      return;
    }

    setState(() { _submitting = true; _error = null; });
    try {
      await ref.read(magangApiProvider).createReimbursement(
        date: DateFmt.api(_date),
        type: _type,
        description: desc,
        amount: amount,
        receiptPath: _filePath,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pengajuan reimbursement berhasil diajukan.',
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
        _error = 'Gagal mengajukan reimbursement. Silakan coba lagi.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
                            'Ajukan Reimbursement',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Penggantian klaim biaya operasional magang',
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
                // Tanggal Pengeluaran Card
                _buildDateCard(),

                const SizedBox(height: 16),

                // Kategori Biaya Card
                _buildCategoryCard(),

                const SizedBox(height: 16),

                // Nominal & Deskripsi Card
                _buildExpenseDetailsCard(),

                const SizedBox(height: 16),

                // Upload Bukti Struk Card
                _buildReceiptCard(),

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
                    onPressed: _submitting ? null : _submit,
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
                              const Icon(Icons.receipt_long_rounded, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Kirim Pengajuan Klaim',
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
                        'Tanggal Transaksi / Pengeluaran',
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

  // ── Category Card ──────────────────────────────────────────────────────────
  Widget _buildCategoryCard() {
    final categories = [
      ('transport', 'Transport', Icons.directions_car_rounded),
      ('cetak', 'Cetak', Icons.print_rounded),
      ('akomodasi', 'Akomodasi', Icons.hotel_rounded),
      ('lainnya', 'Lainnya', Icons.receipt_rounded),
    ];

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
              const Icon(Icons.category_outlined, color: _C.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Kategori Biaya Operasional',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: categories.map((cat) {
              final isSelected = _type == cat.$1;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () => setState(() => _type = cat.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? _C.primaryFixed : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? _C.primary : _C.outlineVar,
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            cat.$3,
                            size: 20,
                            color: isSelected ? _C.primary : _C.onSurfaceVar,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            cat.$2,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? _C.primary : _C.onSurfaceVar,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Expense Details Card ───────────────────────────────────────────────────
  Widget _buildExpenseDetailsCard() {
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
              const Icon(Icons.payments_outlined, color: _C.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Rincian Biaya',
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
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _C.onSurface,
            ),
            decoration: InputDecoration(
              labelText: 'Nominal Biaya (Rp) *',
              prefixText: 'Rp ',
              prefixStyle: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _C.primary,
              ),
              hintText: '50000',
              labelStyle: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar, fontSize: 13),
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
              labelText: 'Keterangan Pengeluaran *',
              hintText: 'Contoh: Biaya transport ojek online ke lokasi instalasi pelanggan...',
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

  // ── Receipt Proof Card ─────────────────────────────────────────────────────
  Widget _buildReceiptCard() {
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
              const Icon(Icons.receipt_outlined, color: _C.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Bukti Struk / Nota Pembayaran (Opsional)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _pickFile,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _fileName != null ? _C.primaryFixed : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _fileName != null ? _C.primary.withValues(alpha: 0.4) : _C.outlineVar,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _fileName != null ? Icons.check_circle_rounded : Icons.cloud_upload_outlined,
                    color: _fileName != null ? _C.primary : _C.onSurfaceVar,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _fileName ?? 'Pilih foto struk / nota (JPG, PNG, PDF maks 5MB)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: _fileName != null ? FontWeight.w700 : FontWeight.w500,
                        color: _fileName != null ? _C.primary : _C.onSurfaceVar,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_fileName != null)
                    GestureDetector(
                      onTap: () => setState(() {
                        _filePath = null;
                        _fileName = null;
                      }),
                      child: const Icon(Icons.close_rounded, color: _C.primary, size: 18),
                    )
                  else
                    const Icon(Icons.chevron_right_rounded, color: Color(0xFFCBD5E1), size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
