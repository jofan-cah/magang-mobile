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
}

String _formatRp(int amount) {
  final s      = amount.toString();
  final result = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) result.write('.');
    result.write(s[i]);
  }
  return 'Rp ${result.toString()}';
}

class ReimbursementScreen extends ConsumerStatefulWidget {
  const ReimbursementScreen({super.key});
  @override
  ConsumerState<ReimbursementScreen> createState() => _ReimbursementScreenState();
}

class _ReimbursementScreenState extends ConsumerState<ReimbursementScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final resp = await ref.read(magangApiProvider).getMyReimbursements();
      setState(() {
        _items   = List<Map<String, dynamic>>.from(resp['data'] as List? ?? []);
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  int get _totalPending => _items
      .where((i) => (i['status'] as String?) == 'pending')
      .fold<int>(0, (s, i) => s + ((i['amount'] as num?)?.toInt() ?? 0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: _C.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => context.push('/reimbursement/create').then((_) => _load()),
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
                  'Klaim Reimbursement',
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
                        '${_items.length} klaim',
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

              // Summary — total pending
              if (_items.isNotEmpty && _totalPending > 0)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: _C.primaryFixed,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _C.primary.withValues(alpha: 0.2)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.pending_actions_rounded, color: _C.primary, size: 18),
                        const SizedBox(width: 10),
                        Text('Menunggu persetujuan: ',
                            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.primary)),
                        Text(_formatRp(_totalPending),
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 13, fontWeight: FontWeight.w700, color: _C.primary)),
                      ]),
                    ),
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
                        child: const Icon(Icons.receipt_long_outlined, size: 40, color: _C.onSurfaceVar),
                      ),
                      const SizedBox(height: 16),
                      Text('Belum ada pengajuan',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 16, fontWeight: FontWeight.w700, color: _C.onSurface)),
                      const SizedBox(height: 6),
                      Text('Tap tombol + untuk buat pengajuan reimbursement',
                          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: _C.onSurfaceVar),
                          textAlign: TextAlign.center),
                    ]),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _ReimburseCard(_items[i]),
                      childCount: _items.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
    );
  }
}

class _ReimburseCard extends StatelessWidget {
  const _ReimburseCard(this.item);
  final Map<String, dynamic> item;

  static const _typeIcons = {
    'transport':  Icons.directions_car_rounded,
    'cetak':      Icons.print_rounded,
    'akomodasi':  Icons.hotel_rounded,
    'lainnya':    Icons.receipt_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final status = item['status'] as String? ?? 'pending';
    final color  = statusColor(status);
    final amount = (item['amount'] as num?)?.toInt() ?? 0;
    final type   = item['type'] as String? ?? 'lainnya';
    final icon   = _typeIcons[type] ?? Icons.receipt_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color: _C.primaryFixed,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: _C.primary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item['description'] as String? ?? '',
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700, fontSize: 13, color: _C.onSurface),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(
              '${statusLabel(type)} • ${DateFmt.date(DateTime.parse(item['date'] as String))}',
              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.onSurfaceVar),
            ),
            const SizedBox(height: 4),
            Text(_formatRp(amount),
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 14, fontWeight: FontWeight.w800, color: _C.onSurface)),
            if (item['notes'] != null) ...[
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 11, color: _C.outline),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(item['notes'] as String,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, color: _C.outline, fontStyle: FontStyle.italic),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ]),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(statusLabel(status),
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ),
      ]),
    );
  }
}
