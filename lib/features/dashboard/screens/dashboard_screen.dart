import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/api/magang_api.dart';
import '../../announcement/announcement_read_store.dart';
import '../../auth/provider/auth_provider.dart';
import '../../profile/widgets/profile_menu_sheet.dart';
import '../provider/dashboard_provider.dart';

// ── DESIGN TOKENS ───────────────────────────────────────────────────────────
class _C {
  static const primary        = Color(0xFFDC2626);
  static const primaryFixed   = Color(0xFFFEE2E2);
  static const background     = Color(0xFFF1F5F9);
  static const surface        = Color(0xFFFFFFFF);
  static const onSurface      = Color(0xFF0F172A);
  static const onSurfaceVar   = Color(0xFF64748B);
  static const outline        = Color(0xFF94A3B8);
  static const outlineVariant = Color(0xFFE2E8F0);
  static const success        = Color(0xFF16A34A);
  static const successBg      = Color(0xFFDCFCE7);
  static const warning        = Color(0xFFD97706);
  static const warningBg      = Color(0xFFFEF3C7);
  static const error          = Color(0xFFDC2626);
  static const errorBg        = Color(0xFFFEE2E2);
  static const purple         = Color(0xFF7C3AED);
  static const purpleBg       = Color(0xFFEDE9FE);
  static const info           = Color(0xFF2563EB);
  static const infoBg         = Color(0xFFDBEAFE);
}

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _headerAnim;
  late AnimationController _cardAnim;
  late Animation<double> _headerFade;
  late Animation<Offset> _cardSlide;

  String? _profilePhoto;
  String? _studentNisn;
  String? _studentDivision;
  int _unreadAnnouncementCount = 0;
  bool _hasShownUnreadPopup = false;

  @override
  void initState() {
    super.initState();
    _headerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _cardAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _headerFade = CurvedAnimation(parent: _headerAnim, curve: Curves.easeOut);
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _cardAnim, curve: Curves.easeOutCubic));

    _headerAnim.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _cardAnim.forward();
    });
    Future.microtask(() {
      ref.read(dashboardProvider.notifier).load();
      _loadUserProfile();
      _checkUnreadAnnouncements(showPopup: true);
    });
  }

  Future<void> _checkUnreadAnnouncements({bool showPopup = false}) async {
    try {
      final resp = await ref.read(magangApiProvider).getAnnouncements();
      final items = (resp['data'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      final unread = await AnnouncementReadStore.filterUnread(items);
      if (!mounted) return;
      setState(() => _unreadAnnouncementCount = unread.length);

      if (showPopup && unread.isNotEmpty && !_hasShownUnreadPopup) {
        _hasShownUnreadPopup = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showUnreadAnnouncementDialog(unread);
        });
      }
    } catch (_) {}
  }

  void _showUnreadAnnouncementDialog(List<Map<String, dynamic>> unread) {
    final latest = unread.first;
    final cat = latest['category'] as String? ?? 'pengumuman';
    final (catLabel, catBg, catFg) = switch (cat) {
      'libur'        => ('Info Libur',   const Color(0xFFCCFBF1), const Color(0xFF0F766E)),
      'surat_edaran' => ('Surat Edaran', const Color(0xFFFEF3C7), const Color(0xFFB45309)),
      'penting'      => ('Penting',      const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
      _              => ('Pengumuman',   const Color(0xFFE0E7FF), const Color(0xFF4338CA)),
    };
    final hasAttachment = ((latest['attachment_url'] as String?) ?? '').isNotEmpty;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: catBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    catLabel,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: catFg,
                    ),
                  ),
                ),
                if (unread.length > 1) ...[
                  const SizedBox(width: 6),
                  Text(
                    '+${unread.length - 1} lainnya',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _C.onSurfaceVar,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              latest['title'] as String? ?? 'Pengumuman Baru',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _C.onSurface,
                height: 1.3,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              latest['content'] as String? ?? '',
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                height: 1.5,
                color: const Color(0xFF475569),
              ),
            ),
            if (hasAttachment) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.picture_as_pdf_rounded, size: 14, color: _C.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Tersedia lampiran surat edaran',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _C.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await AnnouncementReadStore.markRead(latest);
              if (ctx.mounted) Navigator.of(ctx).pop();
              _checkUnreadAnnouncements(showPopup: false);
            },
            child: Text(
              'Sudah Baca',
              style: GoogleFonts.plusJakartaSans(
                color: _C.onSurfaceVar,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton(
            onPressed: () async {
              await AnnouncementReadStore.markRead(latest);
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (mounted) {
                await context.push('/announcements');
                _checkUnreadAnnouncements(showPopup: false);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: _C.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            child: const Text('Buka Pengumuman'),
          ),
        ],
      ),
    );
  }

  Future<void> _loadUserProfile() async {
    try {
      final resp = await ref.read(magangApiProvider).getProfile();
      final d = resp['data'] as Map<String, dynamic>?;
      if (mounted && d != null) {
        setState(() {
          _profilePhoto = d['profile_photo'] as String?;
          _studentNisn = d['nisn'] as String?;
          final pl = d['placement'] as Map?;
          _studentDivision = (pl?['division'] as Map?)?['name'] as String?;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _headerAnim.dispose();
    _cardAnim.dispose();
    super.dispose();
  }

  String _getTimeGreeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat Pagi';
    if (h < 15) return 'Selamat Siang';
    if (h < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      final d = DateTime.parse(dateStr);
      const m = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
      return '${d.day} ${m[d.month - 1]} ${d.year}';
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(dashboardProvider);

    return Scaffold(
      backgroundColor: _C.background,
      body: RefreshIndicator(
        color: _C.primary,
        strokeWidth: 2.5,
        onRefresh: () async {
          await Future.wait([
            ref.read(dashboardProvider.notifier).load(),
            _loadUserProfile(),
          ]);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildAppBar(s),
            if (s.isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5),
                ),
              )
            else if (s.error != null)
              SliverFillRemaining(child: _buildError(s.error!))
            else
              SliverToBoxAdapter(
                child: FadeTransition(
                  opacity: _headerFade,
                  child: SlideTransition(
                    position: _cardSlide,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildGreetingRow(s),
                          const SizedBox(height: 12),
                          _buildStatusCard(s),
                          if (s.state == 'active') ...[
                            const SizedBox(height: 10),
                            _buildStatsRow(s),
                            const SizedBox(height: 10),
                            _buildAttendanceBanner(context),
                            const SizedBox(height: 14),
                            _buildQuickActions(context),
                          ] else if (s.state == null || s.state == 'incomplete') ...[
                            const SizedBox(height: 10),
                            _buildIncompleteCard(),
                          ],
                          if (s.announcements.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _buildSectionHeader('Pengumuman', Icons.campaign_rounded),
                            const SizedBox(height: 10),
                            ...s.announcements.map(
                              (a) => _buildAnnouncementCard(a as Map<String, dynamic>),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── APP BAR — AESTHETIC CYBER BANNER HEADER ─────────────────────────────
  Widget _buildAppBar(DashboardState s) {
    final name = s.student?['name'] as String? ?? 'Siswa';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'M';
    final today = DateTime.now();
    final days = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
    final months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    final dateStr = '${days[today.weekday % 7]}, ${today.day} ${months[today.month - 1]} ${today.year}';

    return SliverAppBar(
      expandedHeight: 145,
      pinned: true,
      backgroundColor: const Color(0xFF0F172A),
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Cyber Fiber-Optic Artwork Background
            Image.asset(
              'assets/images/dashboard_banner.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
            // Cinematic dark gradient vignette overlay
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
            // Content
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Compact Logo Pill
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6, height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4ADE80),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'SUPORT BY RASI BINTANG PERKASA',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Notification
                        _HeaderAction(
                          icon: Icons.notifications_outlined,
                          badge: true,
                          onTap: () {},
                        ),
                        const SizedBox(width: 10),
                        // Circular Profile Avatar (Tap to open Quick Profile Menu)
                        GestureDetector(
                          onTap: () {
                            final placement = s.placement;
                            final div = (placement?['division'] as Map?)?['name'] as String?
                                ?? _studentDivision
                                ?? 'Teknisi';
                            final photo = _profilePhoto ?? (s.student?['profile_photo'] as String?);
                            final nisn = _studentNisn ?? ref.read(authProvider).userNisn;

                            showProfileMenuSheet(
                              context: context,
                              ref: ref,
                              name: name,
                              nisn: nisn,
                              division: div,
                              photoUrl: photo,
                              onRefresh: () {
                                ref.read(dashboardProvider.notifier).load();
                                _loadUserProfile();
                              },
                            );
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: (_profilePhoto ?? (s.student?['profile_photo'] as String?)) != null &&
                                      (_profilePhoto ?? (s.student?['profile_photo'] as String?))!.isNotEmpty
                                  ? Image.network(
                                      (_profilePhoto ?? (s.student?['profile_photo'] as String?))!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => _buildAvatarFallback(initial),
                                    )
                                  : _buildAvatarFallback(initial),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _getTimeGreeting(),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.75),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 11, color: Color(0xBBFFFFFF)),
                        const SizedBox(width: 5),
                        Text(
                          dateStr,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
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
        preferredSize: const Size.fromHeight(0),
        child: Container(
          height: 16,
          decoration: const BoxDecoration(
            color: _C.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarFallback(String initial) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  // ── GREETING ROW (Compact Status Badge) ─────────────────────────────
  Widget _buildGreetingRow(DashboardState s) {
    final state = s.state ?? 'incomplete';
    final (label, color, bg) = switch (state) {
      'active'    => ('● AKTIF',        _C.success, _C.successBg),
      'pending'   => ('● MENUNGGU',     _C.warning, _C.warningBg),
      'completed' => ('● SELESAI',      _C.purple,  _C.purpleBg),
      'rejected'  => ('● DITOLAK',      _C.error,   _C.errorBg),
      _           => ('● BELUM LENGKAP', _C.outline, const Color(0xFFF8FAFC)),
    };

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ringkasan Magang',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Pantau aktivitas & status PKL kamu',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  color: _C.onSurfaceVar,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.3), width: 0.8),
          ),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  // ── STATS ROW — 3 Compact Aesthetic Metric Cards ────────────────────
  Widget _buildStatsRow(DashboardState s) {
    final hadir    = s.hadirCount;
    final izin     = s.izinCount;
    final progress = s.progressPct;
    return Row(
      children: [
        Expanded(child: _StatCard(
          label: 'Hadir',
          value: '$hadir',
          unit: 'hari',
          icon: Icons.check_circle_rounded,
          color: _C.success,
          bg: _C.successBg,
          progress: progress / 100,
        )),
        const SizedBox(width: 8),
        Expanded(child: _StatCard(
          label: 'Izin',
          value: '$izin',
          unit: 'hari',
          icon: Icons.event_busy_rounded,
          color: _C.warning,
          bg: _C.warningBg,
          progress: hadir > 0 ? (izin / hadir).clamp(0.0, 1.0) : 0.0,
        )),
        const SizedBox(width: 8),
        Expanded(child: _StatCard(
          label: 'Progress',
          value: '$progress',
          unit: '%',
          icon: Icons.trending_up_rounded,
          color: _C.info,
          bg: _C.infoBg,
          progress: progress / 100,
        )),
      ],
    );
  }

  // ── STATUS CARD ────────────────────────────────────────────────────
  Widget _buildStatusCard(DashboardState s) {
    return switch (s.state ?? 'incomplete') {
      'pending'   => _buildPendingCard(s.placement),
      'active'    => _buildActiveCard(s.placement!),
      'completed' => _buildCompletedCard(s.placement!),
      'rejected'  => _buildRejectedCard(s.placement),
      _           => const SizedBox.shrink(),
    };
  }

  // ── INCOMPLETE CARD (Compact & Sleek) ──────────────────────────────
  Widget _buildIncompleteCard() {
    return Builder(builder: (context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVariant, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: _C.primary.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(Icons.person_add_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lengkapi Profil',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _C.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Data diri & berkas magang belum lengkap',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: _C.onSurfaceVar,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => context.push('/complete-profile'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: _C.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Lengkapi',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    ));
  }

  // ── PENDING CARD ────────────────────────────────────────────────────
  Widget _buildPendingCard(Map<String, dynamic>? p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.warning.withValues(alpha: 0.3), width: 0.9),
        boxShadow: [
          BoxShadow(
            color: _C.warning.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _C.warningBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.hourglass_top_rounded, color: _C.warning, size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Menunggu Review HRD',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _C.onSurface,
                    ),
                  ),
                  Text(
                    'Sedang dalam proses peninjauan berkas',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: _C.onSurfaceVar,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _C.warningBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'PENDING',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: _C.warning,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _C.warningBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              'Pendaftaran magang Anda sedang ditinjau. Harap tunggu konfirmasi dari tim HR / Koordinator.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                color: _C.warning,
                height: 1.4,
              ),
            ),
          ),
          if (p?['program'] != null) ...[
            const SizedBox(height: 8),
            _InfoRow(Icons.work_outline_rounded, 'Program', (p!['program'] as Map)['name'].toString(), _C.warning),
          ],
        ],
      ),
    );
  }

  // ── ACTIVE HERO CARD — SLIM & COMPACT EXECUTIVE CARD ───────────────
  Widget _buildActiveCard(Map<String, dynamic> p) {
    final company    = (p['company']  as Map?)?['name']  as String? ?? 'Rasi Bintang Perkasa';
    final division   = (p['division'] as Map?)?['name']  as String? ?? 'Divisi Magang';
    final supervisor = p['pembimbing_name']               as String? ?? '-';
    final start      = p['started_at']                    as String?;
    final end        = p['ended_at']                      as String?;
    final program    = (p['program']  as Map?)?['name']  as String?;

    String period = '-';
    if (start != null && end != null) {
      period = '${_formatDate(start)} – ${_formatDate(end)}';
    }

    double progress = 0.0;
    if (start != null && end != null) {
      try {
        final startDate = DateTime.parse(start);
        final endDate   = DateTime.parse(end);
        final now       = DateTime.now();
        final total     = endDate.difference(startDate).inDays;
        final done      = now.difference(startDate).inDays;
        progress = (total > 0) ? (done / total).clamp(0.0, 1.0) : 0.0;
      } catch (_) {}
    }
    final pct = (progress * 100).round();

    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVariant, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sleek top crimson accent line
          Container(
            height: 3,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _C.successBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _C.success.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5, height: 5,
                            decoration: const BoxDecoration(
                              color: _C.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'PKL AKTIF',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: _C.success,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (program != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _C.purpleBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _C.purple.withValues(alpha: 0.25)),
                        ),
                        child: Text(
                          program,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            color: _C.purple,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  company,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _C.onSurface,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  division,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: _C.onSurfaceVar,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ActiveInfoTile(
                        icon: Icons.person_outline_rounded,
                        label: 'Pembimbing',
                        value: supervisor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActiveInfoTile(
                        icon: Icons.date_range_outlined,
                        label: 'Periode',
                        value: period,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Progress Magang',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: _C.onSurfaceVar,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$pct%',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: _C.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: const AlwaysStoppedAnimation<Color>(_C.primary),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── COMPLETED CARD ──────────────────────────────────────────────────
  Widget _buildCompletedCard(Map<String, dynamic> p) {
    final company = (p['company'] as Map?)?['name'] as String? ?? '-';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.purple.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: _C.purple.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _C.purpleBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.emoji_events_rounded, color: _C.purple, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PKL Selesai 🎉',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _C.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Program magang di $company telah selesai',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: _C.onSurfaceVar,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── REJECTED CARD ───────────────────────────────────────────────────
  Widget _buildRejectedCard(Map<String, dynamic>? p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.error.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: _C.error.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _C.errorBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.cancel_rounded, color: _C.error, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pendaftaran Ditolak',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _C.onSurface,
                  ),
                ),
                if (p?['rejection_reason'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Alasan: ${p!['rejection_reason']}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: _C.error,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── ATTENDANCE BANNER (Compact & Sleek) ─────────────────────────────
  Widget _buildAttendanceBanner(BuildContext context) {
    final now = DateTime.now();
    final h = now.hour;
    final isWorkHour = h >= 7 && h <= 18;
    final timeStr = '${h.toString().padLeft(2,'0')}:${now.minute.toString().padLeft(2,'0')}';

    return GestureDetector(
      onTap: () => context.push('/clock'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.outlineVariant, width: 0.9),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(11),
                boxShadow: [
                  BoxShadow(
                    color: _C.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.fingerprint_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Presensi Magang',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _C.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 6, height: 6,
                        decoration: BoxDecoration(
                          color: isWorkHour ? _C.success : _C.outline,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isWorkHour ? 'Jam aktif · $timeStr' : 'Luar jam kerja · $timeStr',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: _C.onSurfaceVar,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: _C.primary,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: _C.primary.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'Absen',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── QUICK ACTIONS — Compact Professional Aesthetic Grid ─────────────────
  Widget _buildQuickActions(BuildContext context) {
    const features = [
      (Icons.video_library_rounded, 'Tugas PKL',  '/learning-assignments', Color(0xFF4F46E5), Color(0xFF3730A3)),
      (Icons.draw_rounded,          'Kontrak',    '/contracts',      Color(0xFFE11D48), Color(0xFFBE123C)),
      (Icons.task_alt_rounded,      'Onboarding', '/onboarding',     Color(0xFF10B981), Color(0xFF059669)),
      (Icons.alarm_on_rounded,      'Timesheet',  '/timesheets',     Color(0xFFF59E0B), Color(0xFFD97706)),
      (Icons.calendar_month_rounded,'Jadwal',     '/schedules',      Color(0xFF3B82F6), Color(0xFF1D4ED8)),
      (Icons.event_busy_rounded,    'Izin',       '/permits',        Color(0xFF8B5CF6), Color(0xFF6D28D9)),
      (Icons.receipt_long_rounded,  'Reimburse',  '/reimbursements', Color(0xFFF97316), Color(0xFFC2410C)),
      (Icons.badge_rounded,         'ID Card',    '/idcard',         Color(0xFF14B8A6), Color(0xFF0F766E)),
      (Icons.workspace_premium_rounded, 'Sertifikat', '/certificate', Color(0xFFD97706), Color(0xFFB45309)),
      (Icons.campaign_rounded,          'Pengumuman', '/announcements', Color(0xFF0284C7), Color(0xFF0369A1)),
      (Icons.edit_note_rounded,     'Laporan',    '/report/create',  Color(0xFFEC4899), Color(0xFFBE185D)),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVariant, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4.5),
                    decoration: BoxDecoration(
                      color: _C.primaryFixed,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: const Icon(Icons.grid_view_rounded, size: 12, color: _C.primary),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Menu Cepat',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _C.onSurface,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: _C.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _C.outlineVariant, width: 0.6),
                ),
                child: Text(
                  '${features.length} Layanan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: _C.onSurfaceVar,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 4,
            childAspectRatio: 1.05,
            children: features.map((f) {
              final showUnreadBadge = f.$3 == '/announcements' && _unreadAnnouncementCount > 0;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    await context.push(f.$3);
                    if (f.$3 == '/announcements' && mounted) {
                      _checkUnreadAnnouncements(showPopup: false);
                    }
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [f.$4, f.$5],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: f.$4.withValues(alpha: 0.28),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Icon(f.$1, color: Colors.white, size: 19),
                          ),
                          if (showUnreadBadge)
                            Positioned(
                              top: -4,
                              right: -5,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: _C.primary,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: Colors.white, width: 1.5),
                                ),
                                child: Text(
                                  _unreadAnnouncementCount > 9 ? '9+' : '$_unreadAnnouncementCount',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        f.$2,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF334155),
                          letterSpacing: -0.1,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── ANNOUNCEMENT CARD (Compact) ────────────────────────────────────
  Widget _buildAnnouncementCard(Map<String, dynamic> a) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.outlineVariant, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 3.5,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFEF4444), Color(0xFF991B1B)],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: _C.primaryFixed,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.campaign_rounded, size: 10, color: _C.primary),
                                const SizedBox(width: 4),
                                Text(
                                  'Pengumuman',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: _C.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        a['title'] as String? ?? '',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _C.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        a['content'] as String? ?? '',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: _C.onSurfaceVar,
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── SECTION HEADER ───────────────────────────────────────────────────
  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: _C.primaryFixed,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 12, color: _C.primary),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: _C.onSurface,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }

  // ── ERROR STATE ────────────────────────────────────────────────────
  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: _C.primaryFixed,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded, size: 36, color: _C.primary),
            ),
            const SizedBox(height: 16),
            Text(
              'Koneksi Bermasalah',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _C.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                color: _C.onSurfaceVar,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => ref.read(dashboardProvider.notifier).load(),
              style: FilledButton.styleFrom(
                backgroundColor: _C.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(
                'Coba Lagi',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── HELPER WIDGETS ─────────────────────────────────────────────────────────

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.icon, this.badge = false, this.onTap});
  final IconData icon;
  final bool badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32, height: 32,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 17),
            if (badge)
              Positioned(
                top: 6, right: 6,
                child: Container(
                  width: 6, height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFDE047),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
    required this.bg,
    required this.progress,
  });

  final String label, value, unit;
  final IconData icon;
  final Color color, bg;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.9),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 13, color: color),
              ),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  color: const Color(0xFF94A3B8),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.3,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 3,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveInfoTile extends StatelessWidget {
  const _ActiveInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _C.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: _C.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: _C.onSurfaceVar,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _C.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.value, this.color);
  final IconData icon;
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            color: const Color(0xFF64748B),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
