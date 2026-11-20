import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/api/magang_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';

class _C {
  static const primary      = Color(0xFFDC2626);
  static const primaryFixed = Color(0xFFFEE2E2);
  static const background   = Color(0xFFF8F9FA);
  static const surface      = Colors.white;
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF475569);
  static const outline      = Color(0xFF94A3B8);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
  static const successBg    = Color(0xFFF0FDF4);
  static const error        = Color(0xFFDC2626);
  static const errorBg      = Color(0xFFFEF2F2);
}

class TimesheetScreen extends ConsumerStatefulWidget {
  const TimesheetScreen({super.key});
  @override
  ConsumerState<TimesheetScreen> createState() => _TimesheetScreenState();
}

class _TimesheetScreenState extends ConsumerState<TimesheetScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String _month = _currentMonth();

  static String _currentMonth() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final resp = await ref.read(magangApiProvider).getMyTimesheets(month: _month);
      setState(() {
        _items = List<Map<String, dynamic>>.from(resp['data'] as List? ?? []);
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _changeMonth(int delta) {
    final dt   = DateTime.parse('$_month-01');
    final next = DateTime(dt.year, dt.month + delta);
    if (delta > 0 && next.isAfter(DateTime.now().add(const Duration(days: 31)))) return;
    setState(() => _month = '${next.year}-${next.month.toString().padLeft(2, '0')}');
    _load();
  }

  Future<void> _submit(String id) async {
    try {
      await ref.read(magangApiProvider).submitTimesheet(id);
      _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Timesheet dikirim ke mentor.'), backgroundColor: _C.success),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal submit timesheet.'), backgroundColor: _C.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalEst = _items.fold<double>(0, (s, t) => s + _toDouble(t['estimated_hours']));
    final totalAct = _items.fold<double>(0, (s, t) => s + _toDouble(t['actual_hours']));

    return Scaffold(
      backgroundColor: _C.background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: _C.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => context.push('/timesheet/create').then((_) => _load()),
        child: const Icon(Icons.add_rounded, size: 26),
      ),
      body: RefreshIndicator(
        color: _C.primary,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
              SliverAppBar(
                expandedHeight: 110,
                pinned: true,
                backgroundColor: const Color(0xFF0F172A),
                surfaceTintColor: Colors.transparent,
                centerTitle: true,
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 15),
                  ),
                  onPressed: () => context.pop(),
                ),
                title: Text(
                  'Timesheet Harian',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.pin,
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
                    ],
                  ),
                ),
                actions: [
                  if (_items.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(right: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        '${_items.length} aktivitas',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(20),
                  child: Container(
                    height: 20,
                    decoration: const BoxDecoration(
                      color: _C.background,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                  ),
                ),
              ),

              // Month picker
              SliverToBoxAdapter(
                child: Container(
                  color: _C.background,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _C.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _C.outlineVar),
                    ),
                    child: Row(children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, color: _C.primary),
                        onPressed: () => _changeMonth(-1),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            DateFmt.monthYear(DateTime.parse('$_month-01')),
                            style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700, fontSize: 15, color: _C.onSurface),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded, color: _C.primary),
                        onPressed: () => _changeMonth(1),
                      ),
                    ]),
                  ),
                ),
              ),

              // Summary chips (only when there are items)
              if (_items.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(children: [
                      _statChip('${totalEst.toStringAsFixed(1)}j', 'Estimasi',  _C.primary,  _C.primaryFixed),
                      const SizedBox(width: 8),
                      _statChip('${totalAct.toStringAsFixed(1)}j', 'Aktual',    _C.success,  _C.successBg),
                      const SizedBox(width: 8),
                      _statChip(
                        '${(totalAct - totalEst).toStringAsFixed(1)}j',
                        'Selisih',
                        totalAct >= totalEst ? _C.success : _C.error,
                        totalAct >= totalEst ? _C.successBg : _C.errorBg,
                      ),
                    ]),
                  ),
                ),

              if (_loading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: _C.primary)),
                )
              else if (_items.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: const BoxDecoration(color: _C.outlineVar, shape: BoxShape.circle),
                        child: const Icon(Icons.assignment_outlined, size: 40, color: _C.onSurfaceVar),
                      ),
                      const SizedBox(height: 16),
                      Text('Belum ada timesheet bulan ini',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 16, fontWeight: FontWeight.w700, color: _C.onSurface)),
                      const SizedBox(height: 6),
                      Text('Tap tombol + untuk buat timesheet',
                          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: _C.onSurfaceVar)),
                    ]),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _TimesheetCard(
                        item: _items[i],
                        onSubmit: () => _submit(_items[i]['id'] as String),
                      ),
                      childCount: _items.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
    );
  }

  Widget _statChip(String val, String label, Color color, Color bg) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Text(val, style: GoogleFonts.plusJakartaSans(
            fontSize: 16, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.plusJakartaSans(
            fontSize: 10, fontWeight: FontWeight.w600, color: color)),
      ]),
    ),
  );
}

double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

class _TimesheetCard extends StatelessWidget {
  const _TimesheetCard({required this.item, required this.onSubmit});
  final Map<String, dynamic> item;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final status = item['status'] as String? ?? 'draft';
    final color  = statusColor(status);
    final est    = _toDouble(item['estimated_hours']);
    final act    = _toDouble(item['actual_hours']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(item['project_name'] as String? ?? '',
                  style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700, fontSize: 14, color: _C.onSurface)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(statusLabel(status),
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            ),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.calendar_today_outlined, size: 12, color: _C.outline),
            const SizedBox(width: 4),
            Text(DateFmt.date(DateTime.parse(item['date'] as String)),
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar)),
          ]),
          if (item['description'] != null) ...[
            const SizedBox(height: 6),
            Text(item['description'] as String,
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar, height: 1.5),
                maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
          const SizedBox(height: 10),
          Row(children: [
            _HourBadge('Est: ${est.toStringAsFixed(1)}j',   _C.primary, _C.primaryFixed),
            const SizedBox(width: 6),
            _HourBadge('Aktual: ${act.toStringAsFixed(1)}j', _C.success, _C.successBg),
            const SizedBox(width: 6),
            _HourBadge(
              'Δ ${(act - est).toStringAsFixed(1)}j',
              act >= est ? _C.success : _C.error,
              act >= est ? _C.successBg : _C.errorBg,
            ),
          ]),
          if (item['mentor_note'] != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _C.successBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _C.success.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 12, color: _C.success),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(item['mentor_note'] as String,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.success)),
                ),
              ]),
            ),
          ],
          if (status == 'draft') ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.send_rounded, size: 16),
                label: Text('Kirim ke Mentor',
                    style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600)),
                onPressed: onSubmit,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _C.primary,
                  side: const BorderSide(color: _C.primary),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HourBadge extends StatelessWidget {
  const _HourBadge(this.text, this.color, this.bg);
  final String text;
  final Color  color, bg;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
    child: Text(text,
        style: GoogleFonts.plusJakartaSans(
            fontSize: 11, color: color, fontWeight: FontWeight.w600)),
  );
}
