import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/utils/date_format.dart';
import '../provider/report_provider.dart';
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
}

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});
  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with SingleTickerProviderStateMixin {
  String? _statusFilter;
  late TabController _tabController;

  static const _tabs = [
    (null,        'Semua'),
    ('draft',     'Draft'),
    ('submitted', 'Dikirim'),
    ('reviewed',  'Direview'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _statusFilter = _tabs[_tabController.index].$1);
      }
    });
    Future.microtask(() => ref.read(reportProvider.notifier).load());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(reportProvider);
    final filtered = _statusFilter == null
        ? s.items
        : s.items.where((r) => r.status == _statusFilter).toList();

    // Stats
    final total    = s.items.length;
    final draft    = s.items.where((r) => r.status == 'draft').length;
    final reviewed = s.items.where((r) => r.status == 'reviewed').length;

    return Scaffold(
      backgroundColor: _C.background,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 64),
        child: FloatingActionButton.extended(
          backgroundColor: _C.primary,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onPressed: () => context.push('/report/create')
              .then((_) => ref.read(reportProvider.notifier).load()),
          icon: const Icon(Icons.add_rounded, size: 22),
          label: Text(
            'Buat Laporan',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: _C.primary,
        onRefresh: () async => ref.read(reportProvider.notifier).load(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── Premium App Bar ───────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 140,
              pinned: true,
              backgroundColor: const Color(0xFF0F172A),
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                  ),
                  onPressed: () => ref.read(reportProvider.notifier).load(),
                ),
                const SizedBox(width: 12),
              ],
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
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.description_rounded, color: Colors.white, size: 20),
                                const SizedBox(width: 10),
                                Text(
                                  'Laporan Harian',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const Spacer(),
                                if (total > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      '$total laporan',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Mini stats row
                            Row(
                              children: [
                                _MiniStat(value: '$total', label: 'Total', color: Colors.white),
                                const SizedBox(width: 8),
                                _MiniStat(value: '$draft', label: 'Draft', color: Colors.white.withValues(alpha: 0.85)),
                                const SizedBox(width: 8),
                                _MiniStat(value: '$reviewed', label: 'Reviewed', color: Colors.white.withValues(alpha: 0.85)),
                              ],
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

            // ── Sticky Tab Filter Bar ─────────────────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabHeaderDelegate(
                child: Container(
                  color: _C.background,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelColor: _C.primary,
                      unselectedLabelColor: _C.onSurfaceVar,
                      labelStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      unselectedLabelStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      tabs: _tabs.map((t) => Tab(text: t.$2)).toList(),
                    ),
                  ),
                ),
              ),
            ),

            // ── Content ───────────────────────────────────────────────────
            if (s.isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5),
                ),
              )
            else if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmpty(),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _ReportCard(
                      filtered[i],
                      onTap: () => context
                          .push('/report/${filtered[i].id}')
                          .then((_) => ref.read(reportProvider.notifier).load()),
                    ),
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                color: _C.primaryFixed,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.description_outlined, size: 44, color: _C.primary),
            ),
            const SizedBox(height: 18),
            Text(
              'Belum Ada Laporan',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _C.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _statusFilter != null
                  ? 'Tidak ada laporan dengan status "$_statusFilter".'
                  : 'Catat aktivitas magang harian kamu dengan tombol di kanan bawah.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: _C.onSurfaceVar,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── PERSISTENT TAB BAR DELEGATE ──────────────────────────────────────────────
class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _TabHeaderDelegate({required this.child});
  final Widget child;

  @override
  double get minExtent => 56;
  @override
  double get maxExtent => 56;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) => true;
}

// ── MINI STAT ─────────────────────────────────────────────────────────────────
class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label, required this.color});
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

// ── REPORT CARD ───────────────────────────────────────────────────────────────
class _ReportCard extends StatelessWidget {
  const _ReportCard(this.r, {required this.onTap});
  final MagangReport r;
  final VoidCallback onTap;

  Color _statusColor(String status) => switch (status) {
        'draft'     => const Color(0xFF64748B),
        'submitted' => const Color(0xFF2563EB),
        'reviewed'  => const Color(0xFF16A34A),
        'rejected'  => const Color(0xFFDC2626),
        _           => const Color(0xFF64748B),
      };

  String _statusLabel(String status) => switch (status) {
        'draft'     => 'Draft',
        'submitted' => 'Dikirim',
        'reviewed'  => 'Direview',
        'rejected'  => 'Ditolak',
        _           => status,
      };

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(r.status);
    final label = _statusLabel(r.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _C.outlineVar, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Calendar Date Block
                Container(
                  width: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: _C.outlineVar),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        decoration: const BoxDecoration(
                          color: _C.primaryFixed,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          DateFmt.monthShort(r.date).toUpperCase(),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: _C.primary,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Text(
                          r.date.day.toString().padLeft(2, '0'),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: _C.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFmt.dateFull(r.date),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _C.onSurface,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              label,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Description
                      Text(
                        r.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: _C.onSurfaceVar,
                          height: 1.45,
                        ),
                      ),

                      // Supervisor note
                      if (r.supervisorNote != null && r.supervisorNote!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _C.successBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _C.success.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.chat_bubble_outline_rounded,
                                  size: 13, color: _C.success),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  r.supervisorNote!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    color: _C.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Color(0xFFCBD5E1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
