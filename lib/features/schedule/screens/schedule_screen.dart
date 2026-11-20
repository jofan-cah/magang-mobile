import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../shared/models/schedule.dart';
import '../provider/schedule_provider.dart';

class _C {
  static const primary      = Color(0xFFDC2626);
  static const background   = Color(0xFFF8F9FA);
  static const surface      = Colors.white;
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF475569);
  static const outline      = Color(0xFF94A3B8);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
  static const successBg    = Color(0xFFF0FDF4);
  static const warning      = Color(0xFFD97706);
  static const warningBg    = Color(0xFFFFFBEB);
}

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});
  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  String _month = _currentMonth();

  static String _currentMonth() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(scheduleProvider.notifier).load(month: _month));
  }

  void _changeMonth(int delta) {
    final dt   = DateTime.parse('$_month-01');
    final next = DateTime(dt.year, dt.month + delta);
    final m = '${next.year}-${next.month.toString().padLeft(2, '0')}';
    setState(() => _month = m);
    ref.read(scheduleProvider.notifier).load(month: m);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(scheduleProvider);

    return Scaffold(
      backgroundColor: _C.background,
      body: RefreshIndicator(
        color: _C.primary,
        onRefresh: () => ref.read(scheduleProvider.notifier).load(month: _month),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(child: _buildMonthPicker()),
            if (s.isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: _C.primary)),
              )
            else if (s.error != null)
              SliverFillRemaining(child: _buildEmpty(s.error!))
            else if (s.items.isEmpty)
              SliverFillRemaining(child: _buildEmpty('Belum ada jadwal bulan ini.'))
            else ...[
              SliverToBoxAdapter(child: _buildSummary(s.items)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _ScheduleCard(s.items[i]),
                    childCount: s.items.length,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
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
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
      ),
      title: Text(
        'Jadwal',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: -0.3,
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
    );
  }

  Widget _buildMonthPicker() {
    final dt = DateTime.parse('$_month-01');
    return Container(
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
                DateFmt.monthYear(dt),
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
    );
  }

  Widget _buildSummary(List<MagangSchedule> items) {
    int normal = 0, cancelled = 0, holiday = 0;
    for (final s in items) {
      switch (s.status) {
        case 'normal':    normal++;    break;
        case 'cancelled': cancelled++; break;
        case 'holiday':   holiday++;   break;
      }
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(children: [
        _statChip(normal.toString(),    'Kerja',   _C.primary,  const Color(0xFFFEE2E2)),
        const SizedBox(width: 8),
        _statChip(cancelled.toString(), 'Libur',   _C.warning,  _C.warningBg),
        const SizedBox(width: 8),
        _statChip(holiday.toString(),   'Hari Raya', _C.success, _C.successBg),
      ]),
    );
  }

  Widget _statChip(String val, String label, Color color, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text(val, style: GoogleFonts.plusJakartaSans(
              fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label, style: GoogleFonts.plusJakartaSans(
              fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ]),
      ),
    );
  }

  Widget _buildEmpty(String msg) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.calendar_month_outlined, size: 48, color: _C.outline),
        const SizedBox(height: 12),
        Text(msg, style: GoogleFonts.plusJakartaSans(fontSize: 14, color: _C.onSurfaceVar)),
      ]),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard(this.s);
  final MagangSchedule s;

  @override
  Widget build(BuildContext context) {
    final isHoliday   = s.status == 'holiday';
    final isCancelled = s.status == 'cancelled';
    final isToday     = _isToday(s.date);

    final (color, bg) = switch (s.status) {
      'holiday'   => (_C.success, _C.successBg),
      'cancelled' => (_C.warning, _C.warningBg),
      _           => (_C.primary, const Color(0xFFFEE2E2)),
    };

    final shift = s.shift;
    final att   = s.attendance;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isToday ? _C.primary : _C.outlineVar,
          width: isToday ? 1.5 : 1,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(children: [
          // Date bar
          Container(
            width: 56,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(13)),
            ),
            alignment: Alignment.center,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(
                DateFormat('EEE', 'id_ID').format(s.date).toUpperCase(),
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 10, fontWeight: FontWeight.w700, color: color),
              ),
              Text(
                s.date.day.toString(),
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 22, fontWeight: FontWeight.w800, color: color),
              ),
            ]),
          ),

          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(children: [
                    if (isToday) ...[
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _C.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text('Hari Ini',
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                    ],
                    Expanded(
                      child: Text(
                        isHoliday ? 'Hari Raya / Libur Nasional'
                            : isCancelled ? 'Libur'
                            : shift?['name'] as String? ?? 'Jadwal Kerja',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 13, fontWeight: FontWeight.w600, color: _C.onSurface),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ]),
                  if (!isHoliday && !isCancelled && shift != null) ...[
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.schedule_outlined, size: 12, color: _C.outline),
                      const SizedBox(width: 4),
                      Text(
                        '${shift['start_time'] ?? '--:--'} – ${shift['end_time'] ?? '--:--'}',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar),
                      ),
                    ]),
                  ],
                  if (att != null) ...[
                    const SizedBox(height: 6),
                    _AttBadge(att['status'] as String? ?? 'scheduled'),
                  ],
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }
}

class _AttBadge extends StatelessWidget {
  const _AttBadge(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 6, height: 6,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(
        statusLabel(status),
        style: GoogleFonts.plusJakartaSans(
            fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    ]);
  }
}
