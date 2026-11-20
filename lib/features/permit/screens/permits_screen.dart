import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../provider/permit_provider.dart';
import '../../../shared/models/permit.dart';

class _C {
  static const primary      = Color(0xFFDC2626);
  static const background   = Color(0xFFF8F9FA);
  static const surface      = Colors.white;
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF475569);
  static const outline      = Color(0xFF94A3B8);
  static const outlineVar   = Color(0xFFE2E8F0);
}

class PermitsScreen extends ConsumerStatefulWidget {
  const PermitsScreen({super.key});
  @override
  ConsumerState<PermitsScreen> createState() => _PermitsScreenState();
}

class _PermitsScreenState extends ConsumerState<PermitsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(permitProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(permitProvider);

    return Scaffold(
      backgroundColor: _C.background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: _C.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => context.push('/permit/create')
            .then((_) => ref.read(permitProvider.notifier).load()),
        child: const Icon(Icons.add_rounded, size: 26),
      ),
      body: RefreshIndicator(
        color: _C.primary,
        onRefresh: () => ref.read(permitProvider.notifier).load(),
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
                  'Izin Absensi',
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
                  if (s.items.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(right: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        '${s.items.length} riwayat',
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
              if (s.isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: _C.primary)),
                )
              else if (s.items.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: const BoxDecoration(color: _C.outlineVar, shape: BoxShape.circle),
                        child: const Icon(Icons.event_busy_outlined, size: 40, color: _C.onSurfaceVar),
                      ),
                      const SizedBox(height: 16),
                      Text('Belum ada pengajuan ijin',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 16, fontWeight: FontWeight.w700, color: _C.onSurface)),
                      const SizedBox(height: 6),
                      Text('Tap tombol + untuk buat pengajuan',
                          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: _C.onSurfaceVar)),
                    ]),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _PermitCard(s.items[i]),
                      childCount: s.items.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
    );
  }
}

class _PermitCard extends StatelessWidget {
  const _PermitCard(this.p);
  final MagangPermit p;

  static const _outlineVar = _C.outlineVar;

  IconData _typeIcon(String type) => switch (type) {
    'sakit'      => Icons.local_hospital_rounded,
    'dispensasi' => Icons.event_note_rounded,
    _            => Icons.notes_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final color = statusColor(p.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _outlineVar),
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(_typeIcon(p.type), color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(DateFmt.date(p.date),
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700, fontSize: 14, color: _C.onSurface)),
            const SizedBox(height: 2),
            Text(statusLabel(p.type),
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar)),
            const SizedBox(height: 2),
            Text(p.reason,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar)),
            if (p.notes != null && p.notes!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 12, color: _C.outline),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(p.notes!,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, color: _C.outline, fontStyle: FontStyle.italic)),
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
          child: Text(statusLabel(p.status),
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ),
      ]),
    );
  }
}
