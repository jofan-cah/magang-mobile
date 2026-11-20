import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../provider/ticket_provider.dart';
import '../../auth/provider/auth_provider.dart';

// ── DESIGN TOKENS ────────────────────────────────────────────────────────────
class _C {
  static const primary      = Color(0xFFDC2626);
  static const primaryFixed = Color(0xFFFEE2E2);
  static const background   = Color(0xFFF1F5F9);
  static const surface      = Color(0xFFFFFFFF);
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF64748B);
  static const outline      = Color(0xFF94A3B8);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const warning      = Color(0xFFD97706);
  static const warningBg    = Color(0xFFFEF3C7);
}

class TodayTicketsScreen extends ConsumerWidget {
  const TodayTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(todayTicketsProvider);
    final nisn         = ref.watch(authProvider).userNisn;

    final tickets = ticketsAsync.valueOrNull ?? [];
    final total = tickets.length;
    final inProgress = tickets.where((t) => t['stage'] == 'in_progress').length;
    final inReview = tickets.where((t) => t['stage'] == 'review' || t['stage'] == 'noc_review').length;

    return Scaffold(
      backgroundColor: _C.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            forceElevated: innerBoxIsScrolled,
            backgroundColor: const Color(0xFF0F172A),
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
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
                              const Icon(Icons.assignment_rounded, color: Colors.white, size: 20),
                              const SizedBox(width: 10),
                              Text(
                                'Ticket Hari Ini',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const Spacer(),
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
                                onPressed: () => ref.invalidate(todayTicketsProvider),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // Mini stats chips
                          Row(
                            children: [
                              _MiniStat(label: 'Total', value: '$total', color: Colors.white.withValues(alpha: 0.95)),
                              const SizedBox(width: 8),
                              _MiniStat(label: 'Dikerjakan', value: '$inProgress', color: Colors.white.withValues(alpha: 0.8)),
                              const SizedBox(width: 8),
                              _MiniStat(label: 'Review', value: '$inReview', color: Colors.white.withValues(alpha: 0.8)),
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
        ],
        body: nisn == null || nisn.isEmpty
            ? _emptyNisn(context)
            : ticketsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5),
                ),
                error: (e, _) => _errorView(ref, e.toString()),
                data: (ticketList) => ticketList.isEmpty
                    ? _emptyTickets()
                    : RefreshIndicator(
                        color: _C.primary,
                        onRefresh: () async => ref.invalidate(todayTicketsProvider),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          itemCount: ticketList.length,
                          separatorBuilder: (_, index) => const SizedBox(height: 12),
                          itemBuilder: (_, i) => _TicketCard(ticket: ticketList[i]),
                        ),
                      ),
              ),
      ),
    );
  }

  Widget _emptyNisn(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _C.warningBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.badge_outlined, size: 48, color: _C.warning),
              ),
              const SizedBox(height: 16),
              Text(
                'NISN Belum Diisi',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: _C.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Lengkapi profil kamu untuk melihat ticket penugasan.',
                style: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.push('/complete-profile'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                child: Text(
                  'Lengkapi Profil',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _emptyTickets() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.outlineVar),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.assignment_turned_in_outlined, size: 44, color: _C.outline),
              ),
              const SizedBox(height: 16),
              Text(
                'Tidak Ada Ticket Hari Ini',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: _C.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Ticket penugasan magang yang kamu ikuti akan otomatis tampil di sini.',
                style: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );

  Widget _errorView(WidgetRef ref, String msg) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _C.primaryFixed,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.wifi_off_rounded, size: 40, color: _C.primary),
              ),
              const SizedBox(height: 16),
              Text(
                'Gagal Memuat Ticket',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: _C.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                msg,
                style: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => ref.invalidate(todayTicketsProvider),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});
  final Map<String, dynamic> ticket;

  static const _stageColors = {
    'in_progress':       Color(0xFF2563EB),
    'revision':          Color(0xFFD97706),
    'assigning':         Color(0xFF7C3AED),
    'noc_review':        Color(0xFF0891B2),
    'review':            Color(0xFF16A34A),
    'adm_prep':          Color(0xFF64748B),
    'finance_prep':      Color(0xFF64748B),
    'scheduling':        Color(0xFF64748B),
    'install_assigning': Color(0xFF7C3AED),
  };

  static const _prioritasColors = {
    'low':      Color(0xFF64748B),
    'medium':   Color(0xFF2563EB),
    'high':     Color(0xFFD97706),
    'urgent':   Color(0xFFDC2626),
    'critical': Color(0xFFDC2626),
  };

  @override
  Widget build(BuildContext context) {
    final stage       = ticket['stage']    as String? ?? '';
    final prioritas   = ticket['prioritas'] as String? ?? '';
    final customer    = ticket['customer']  as Map<String, dynamic>?;
    final stageColor  = _stageColors[stage] ?? _C.onSurfaceVar;
    final prioColor   = _prioritasColors[prioritas] ?? _C.onSurfaceVar;
    final nomor       = ticket['nomor'] as String? ?? '-';
    final tipeLabel   = ticket['tipe_label'] as String? ?? '';
    final deskripsi   = ticket['deskripsi'] as String? ?? '-';

    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _C.outlineVar, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top accent strip indicating priority
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: prioColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: nomor + badges
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _C.background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        nomor,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: _C.onSurface,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (tipeLabel.isNotEmpty) ...[
                      _Badge(label: tipeLabel, color: _C.onSurface, bg: const Color(0xFFF1F5F9)),
                      const SizedBox(width: 6),
                    ],
                    _Badge(
                      label: _stageLabel(stage),
                      color: stageColor,
                      bg: stageColor.withValues(alpha: 0.1),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Deskripsi
                Text(
                  deskripsi,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _C.onSurface,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                // Customer info box
                if (customer != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _C.outlineVar),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.person_outline_rounded, size: 14, color: _C.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                customer['nama'] as String? ?? '-',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _C.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (customer['alamat'] != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on_outlined, size: 14, color: _C.onSurfaceVar),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  customer['alamat'] as String? ?? '-',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    color: _C.onSurfaceVar,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                const Divider(height: 1, color: _C.outlineVar),
                const SizedBox(height: 10),

                // Footer: scheduled time + teknisi + priority tag
                Row(
                  children: [
                    if (ticket['scheduled_time'] != null) ...[
                      const Icon(Icons.schedule_rounded, size: 13, color: _C.onSurfaceVar),
                      const SizedBox(width: 4),
                      Text(
                        (ticket['scheduled_time'] as String).substring(0, 5),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _C.onSurfaceVar,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Builder(builder: (_) {
                      final team = (ticket['team'] as List?)
                          ?.cast<Map<String, dynamic>>() ?? [];
                      if (team.isEmpty) return const Spacer();
                      final names = team.map((m) => m['name'] as String).join(', ');
                      return Expanded(child: Row(children: [
                        const Icon(Icons.engineering_outlined, size: 13, color: _C.onSurfaceVar),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            names,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: _C.onSurfaceVar,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]));
                    }),
                    _Badge(
                      label: prioritas.toUpperCase(),
                      color: prioColor,
                      bg: prioColor.withValues(alpha: 0.1),
                      small: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _stageLabel(String stage) => switch (stage) {
        'in_progress'       => 'Dikerjakan',
        'revision'          => 'Revisi',
        'assigning'         => 'Penugasan',
        'install_assigning' => 'Penugasan',
        'noc_review'        => 'NOC Review',
        'review'            => 'Review',
        'adm_prep'          => 'Admin Prep',
        'finance_prep'      => 'Finance',
        'scheduling'        => 'Penjadwalan',
        _                   => stage,
      };
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
    required this.bg,
    this.small = false,
  });

  final String label;
  final Color color;
  final Color bg;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 10,
        vertical: small ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: small ? 10 : 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
