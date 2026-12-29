import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/api/magang_api.dart';
import '../../../features/auth/provider/auth_provider.dart';
import '../../dashboard/provider/dashboard_provider.dart';
import '../widgets/change_password_sheet.dart';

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
  static const success      = Color(0xFF16A34A);
  static const successBg    = Color(0xFFDCFCE7);
  static const warning      = Color(0xFFD97706);
  static const warningBg    = Color(0xFFFEF3C7);
  static const error        = Color(0xFFDC2626);
  static const errorBg      = Color(0xFFFEE2E2);
  static const info         = Color(0xFF2563EB);
  static const infoBg       = Color(0xFFDBEAFE);
}

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Map<String, dynamic>? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final resp = await ref.read(magangApiProvider).getProfile();
      setState(() {
        _profile = resp['data'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  String get _name     => _profile?['name']  as String? ?? '—';
  String get _email    => _profile?['email'] as String? ?? '';
  String get _initials => _name.trim().split(' ')
      .where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.background,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5))
          : RefreshIndicator(
              color: _C.primary,
              onRefresh: () async => _load(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // ── Premium App Bar ─────────────────────────────────────────
                  SliverAppBar(
                    expandedHeight: 120,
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
                          child: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 20),
                        ),
                        tooltip: 'Edit Profil',
                        onPressed: _showEditSheet,
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.logout_rounded, color: Colors.white, size: 18),
                        ),
                        tooltip: 'Keluar',
                        onPressed: () => ref.read(authProvider.notifier).logout(),
                      ),
                      const SizedBox(width: 8),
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
                              child: Row(
                                children: [
                                  const Icon(Icons.account_circle_rounded, color: Colors.white, size: 22),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Profil Siswa',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: -0.3,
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

                  // ── Body ────────────────────────────────────────────────────
                  if (_profile == null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 44, color: _C.outline),
                            const SizedBox(height: 12),
                            Text(
                              'Gagal memuat profil.',
                              style: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: _load,
                              style: FilledButton.styleFrom(
                                backgroundColor: _C.primary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Text(
                                'Coba Lagi',
                                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate(_buildBody()),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildBody() {
    final placement = _profile!['placement'] as Map?;
    final dashboardPlacement = ref.watch(dashboardProvider).placement;
    final status = placement?['status'] as String? ?? dashboardPlacement?['status'] as String?;

    final companyName = (placement?['company'] as Map?)?['name'] as String?
        ?? (dashboardPlacement?['company'] as Map?)?['name'] as String?
        ?? (placement?['company_name'] as String?)
        ?? 'PT Rasi Bintang Perkasa';

    final divisionName = (placement?['division'] as Map?)?['name'] as String?
        ?? (dashboardPlacement?['division'] as Map?)?['name'] as String?
        ?? (placement?['division_name'] as String?)
        ?? 'Teknisi FTTH';

    final programName = ((placement?['program'] ?? dashboardPlacement?['program']) as Map?)?['name'] as String?
        ?? 'Program Magang FTTH';

    final pembimbingName = placement?['pembimbing_name'] as String?
        ?? dashboardPlacement?['pembimbing_name'] as String?
        ?? _profile!['supervisor_name'] as String?;

    return [
      // ── Hero Profile Card ──────────────────────────────────────────
      _buildProfileHeroCard(status),

      const SizedBox(height: 16),

      // ── Data Diri Card ─────────────────────────────────────────────
      _Card(
        title: 'Data Diri Siswa',
        icon: Icons.person_rounded,
        children: [
          _InfoRow(icon: Icons.badge_outlined, label: 'NISN', value: _profile!['nisn'] as String?),
          _InfoRow(icon: Icons.phone_outlined, label: 'No. Handphone', value: _profile!['phone'] as String?),
          _InfoRow(icon: Icons.contact_phone_outlined, label: 'No. Darurat', value: _profile!['emergency_phone'] as String?),
          _InfoRow(icon: Icons.school_outlined, label: 'Jurusan', value: _profile!['major'] as String?),
          _InfoRow(
            icon: Icons.account_balance_outlined,
            label: 'Asal Sekolah',
            value: (_profile!['school'] as Map?)?['name'] as String? ?? _profile!['school_name'] as String?,
          ),
          _InfoRow(icon: Icons.health_and_safety_outlined, label: 'No. BPJS Ketenagakerjaan', value: _profile!['bpjs_number'] as String?),
        ],
      ),

      const SizedBox(height: 16),

      // ── Penempatan PKL ─────────────────────────────────────────────
      if (placement != null || dashboardPlacement != null) ...[
        _Card(
          title: 'Penempatan PKL',
          icon: Icons.business_center_rounded,
          children: [
            _InfoRow(icon: Icons.domain_rounded, label: 'Perusahaan', value: companyName),
            _InfoRow(icon: Icons.groups_rounded, label: 'Divisi', value: divisionName),
            _InfoRow(icon: Icons.work_outline_rounded, label: 'Program Magang', value: programName),
            if (pembimbingName != null && pembimbingName.trim().isNotEmpty && pembimbingName != '-')
              _InfoRow(icon: Icons.person_pin_rounded, label: 'Pembimbing Lapangan', value: pembimbingName),
            _InfoRow(icon: Icons.verified_user_outlined, label: 'Status Penempatan', value: _statusLabel(status)),
            if ((placement?['rejection_reason'] ?? dashboardPlacement?['rejection_reason']) != null)
              _InfoRow(icon: Icons.error_outline_rounded, label: 'Alasan Tolak', value: (placement?['rejection_reason'] ?? dashboardPlacement?['rejection_reason']) as String?),
          ],
        ),
        const SizedBox(height: 16),
      ],

      // ── Kelengkapan Dokumen ────────────────────────────────────────
      _Card(
        title: 'Kelengkapan Dokumen',
        icon: Icons.folder_shared_rounded,
        children: [
          _DocItem(label: 'Kartu Pelajar / KTP', uploaded: _profile!['ktm_path'] != null),
          _DocItem(label: 'Foto Buku Rekening', uploaded: _profile!['rekening_path'] != null),
          if (placement != null) ...[
            _DocItem(label: 'Curriculum Vitae (CV)', uploaded: placement['docs']?['cv'] != null),
            _DocItem(label: 'Surat Pengantar PKL', uploaded: placement['docs']?['surat_pkl'] != null),
            _DocItem(label: 'Portfolio Siswa', uploaded: placement['docs']?['portfolio'] != null),
          ],
        ],
      ),

      const SizedBox(height: 16),

      // ── Status Action / Banners ────────────────────────────────────
      if (status == 'pending') ...[
        _ActionBtn(
          icon: Icons.edit_rounded,
          label: 'Edit Data Pendaftaran PKL',
          onTap: () => context.push('/complete-profile?edit=true').then((_) => _load()),
        ),
        const SizedBox(height: 12),
      ],

      if (status == 'active') ...[
        _InfoBanner(
          icon: Icons.info_outline_rounded,
          text: 'Data pendaftaran terkunci selama PKL aktif. Hubungi pembimbing jika ada perubahan penting.',
          color: _C.info,
          bg: _C.infoBg,
        ),
        const SizedBox(height: 12),
      ],

      if (status == 'rejected') ...[
        _InfoBanner(
          icon: Icons.cancel_outlined,
          text: 'Pendaftaran ditolak. Silakan periksa kembali data berkas kamu dan ajukan pendaftaran ulang.',
          color: _C.error,
          bg: _C.errorBg,
        ),
        const SizedBox(height: 12),
      ],

      // ── Keluar Akun ────────────────────────────────────────────────
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.outlineVar),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => ref.read(authProvider.notifier).logout(),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.logout_rounded, color: _C.error, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Keluar dari Akun',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _C.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      const SizedBox(height: 8),

      // ── Hapus Akun ─────────────────────────────────────────────────────
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.error.withValues(alpha: 0.25)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _confirmDeleteAccount,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.delete_forever_rounded, color: _C.error, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Hapus Akun & Data Saya',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _C.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  // ── Profile Hero Card ──────────────────────────────────────────────────────
  Widget _buildProfileHeroCard(String? status) {
    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.outlineVar, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top accent strip
          Container(
            height: 4,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Avatar with Camera Edit button
                Center(
                  child: Stack(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFF1F5F9), width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: _profile?['profile_photo'] != null
                              ? Image.network(
                                  _profile!['profile_photo'] as String,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, e, stack) => _avatarFallback(),
                                )
                              : _avatarFallback(),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _pickAndUploadPhoto,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: _C.primary.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Name
                Text(
                  _name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _C.onSurface,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 3),

                // Email
                Text(
                  _email,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: _C.onSurfaceVar,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 10),

                // Status Badge
                _StatusBadge(status),

                const SizedBox(height: 16),
                const Divider(height: 1, color: _C.outlineVar),
                const SizedBox(height: 14),

                // Quick Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _showEditSheet,
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit Profil'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _C.onSurface,
                          side: const BorderSide(color: _C.outlineVar),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => context.push('/idcard'),
                        icon: const Icon(Icons.badge_outlined, size: 16),
                        label: const Text('ID Card'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _C.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/certificate'),
                    icon: const Icon(Icons.workspace_premium_rounded, size: 17, color: Color(0xFFD97706)),
                    label: const Text('Sertifikat Magang'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _C.onSurface,
                      side: const BorderSide(color: _C.outlineVar),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => showChangePasswordSheet(context),
                    icon: const Icon(Icons.lock_reset_rounded, size: 17, color: Color(0xFF7C3AED)),
                    label: const Text('Ubah Kata Sandi (Password)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _C.onSurface,
                      side: const BorderSide(color: _C.outlineVar),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Kamera / Upload Foto ───────────────────────────────────────────────────
  Future<void> _pickAndUploadPhoto() async {
    final img = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 80,
      maxWidth: 600,
      maxHeight: 600,
    );
    if (img == null || !mounted) return;

    try {
      await ref.read(magangApiProvider).updateBasicProfile(fotoPath: img.path);
      await _load();
      if (mounted) _showSnack('Foto profil berhasil diperbarui.', success: true);
    } on DioException catch (e) {
      if (mounted) {
        _showSnack(
          (e.response?.data as Map?)?['message'] as String? ?? 'Gagal upload foto.',
        );
      }
    }
  }

  // ── Edit Sheet ─────────────────────────────────────────────────────────────
  void _showEditSheet() {
    final nisn      = TextEditingController(text: _profile?['nisn']            as String? ?? '');
    final phone     = TextEditingController(text: _profile?['phone']           as String? ?? '');
    final emergency = TextEditingController(text: _profile?['emergency_phone'] as String? ?? '');
    final major     = TextEditingController(text: _profile?['major']           as String? ?? '');
    final bpjs      = TextEditingController(text: _profile?['bpjs_number']     as String? ?? '');
    final schoolManual = TextEditingController(
      text: (_profile?['school'] as Map?)?['name'] as String?
          ?? _profile?['school_name'] as String? ?? '');
    String? schoolId = _profile?['school_id'] as String?;
    bool saving = false;
    String? ktmPath;
    String? ktmName;
    String? rekeningPath;
    String? rekeningName;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (ctx, scrollCtrl) => StatefulBuilder(
          builder: (ctx, set) {
            Future<void> pickFile(String field) async {
              final result = await FilePicker.platform.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
              );
              if (result == null || result.files.single.path == null) return;
              final path = result.files.single.path!;
              final name = result.files.single.name;
              set(() {
                if (field == 'ktm') {
                  ktmPath = path;
                  ktmName = name;
                } else {
                  rekeningPath = path;
                  rekeningName = name;
                }
              });
            }

            return Container(
              decoration: const BoxDecoration(
                color: _C.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Handle + header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: _C.outlineVar,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(Icons.edit_rounded, color: _C.primary, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Edit Data Profil',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _C.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Perubahan langsung tersimpan ke sistem magang kamu.',
                          style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar),
                        ),
                        const Divider(height: 24),
                      ],
                    ),
                  ),

                  // Scrollable body
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      padding: EdgeInsets.fromLTRB(
                        20,
                        0,
                        20,
                        MediaQuery.of(ctx).viewInsets.bottom + 32,
                      ),
                      children: [
                        _SectionLabel('Data Diri'),
                        const SizedBox(height: 8),
                        _Field(label: 'NISN', ctrl: nisn, hint: 'Nomor Induk Siswa Nasional', type: TextInputType.number),
                        const SizedBox(height: 12),
                        _Field(label: 'Jurusan', ctrl: major, hint: 'Contoh: Rekayasa Perangkat Lunak', type: TextInputType.text),
                        const SizedBox(height: 20),

                        _SectionLabel('Kontak & Komunikasi'),
                        const SizedBox(height: 8),
                        _Field(label: 'No. Handphone / WhatsApp', ctrl: phone, hint: 'Contoh: 081234567890', type: TextInputType.phone),
                        const SizedBox(height: 12),
                        _Field(label: 'No. Kontak Darurat (Orang Tua)', ctrl: emergency, hint: 'Contoh: 081298765432', type: TextInputType.phone),
                        const SizedBox(height: 20),

                        _SectionLabel('Informasi Sekolah'),
                        const SizedBox(height: 8),
                        _Field(label: 'Nama Sekolah', ctrl: schoolManual, hint: 'Nama Lengkap SMK / Sekolah', type: TextInputType.text),
                        const SizedBox(height: 20),

                        _SectionLabel('Jaminan Sosial'),
                        const SizedBox(height: 8),
                        _Field(label: 'No. BPJS Ketenagakerjaan (Jika Ada)', ctrl: bpjs, hint: 'Nomor Kartu BPJS', type: TextInputType.number),
                        const SizedBox(height: 20),

                        _SectionLabel('Unggah Berkas Pendukung'),
                        const SizedBox(height: 8),
                        _FileTile(
                          label: 'Kartu Pelajar / KTP',
                          existingName: _profile?['ktm_path'] != null ? 'ktm_terupload' : null,
                          pickedName: ktmName,
                          onPick: () => pickFile('ktm'),
                        ),
                        const SizedBox(height: 10),
                        _FileTile(
                          label: 'Buku Rekening',
                          existingName: _profile?['rekening_path'] != null ? 'rekening_terupload' : null,
                          pickedName: rekeningName,
                          onPick: () => pickFile('rekening'),
                        ),
                        const SizedBox(height: 24),

                        // Tombol Simpan
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: saving ? null : () async {
                              set(() => saving = true);
                              try {
                                final schoolManualText = schoolManual.text.trim();
                                await ref.read(magangApiProvider).updateBasicProfile(
                                  nisn:          nisn.text.trim(),
                                  phone:         phone.text.trim(),
                                  emergencyPhone: emergency.text.trim(),
                                  major:         major.text.trim(),
                                  bpjsNumber:    bpjs.text.trim(),
                                  schoolId:      schoolId,
                                  schoolName:    schoolId == null && schoolManualText.isNotEmpty ? schoolManualText : null,
                                  ktmPath:       ktmPath,
                                  rekeningPath:  rekeningPath,
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                await _load();
                                if (mounted) _showSnack('Profil berhasil diperbarui.', success: true);
                              } on DioException catch (e) {
                                final msg = (e.response?.data as Map?)?['message'] as String? ?? 'Gagal menyimpan.';
                                if (ctx.mounted) _showSnackInCtx(ctx, msg);
                              } finally {
                                set(() => saving = false);
                              }
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: _C.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: saving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                  )
                                : Text(
                                    'Simpan Perubahan',
                                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  Widget _avatarFallback() {
    return Container(
      color: _C.primaryFixed,
      alignment: Alignment.center,
      child: Text(
        _initials.isEmpty ? 'S' : _initials,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: _C.primary,
        ),
      ),
    );
  }

  String _statusLabel(String? s) => switch (s) {
        'active'    => 'Aktif Magang',
        'pending'   => 'Menunggu Approval',
        'completed' => 'Selesai',
        'rejected'  => 'Ditolak',
        _           => '—',
      };

  void _showSnack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.plusJakartaSans()),
      backgroundColor: success ? _C.success : _C.error,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _showSnackInCtx(BuildContext ctx, String msg) {
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.plusJakartaSans()),
      backgroundColor: _C.error,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: _C.error, size: 22),
            const SizedBox(width: 8),
            Text(
              'Hapus Akun?',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: _C.onSurface,
              ),
            ),
          ],
        ),
        content: Text(
          'Seluruh data kamu — absensi, laporan, dokumen, dan riwayat PKL — akan dihapus secara permanen dan tidak dapat dipulihkan.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: _C.onSurfaceVar, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Batal', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: _C.onSurfaceVar)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: _C.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Ya, Hapus', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(magangApiProvider).deleteMyAccount();
      if (!mounted) return;
      await ref.read(authProvider.notifier).logout();
    } on DioException catch (e) {
      if (mounted) {
        _showSnack(
          (e.response?.data as Map?)?['message'] as String? ?? 'Gagal menghapus akun.',
        );
      }
    }
  }
}

// ── Shared widgets ─────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.status);
  final String? status;
  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (status) {
      'active'    => ('● PKL Aktif',        _C.success, _C.successBg),
      'pending'   => ('● Menunggu Review',  _C.warning, _C.warningBg),
      'completed' => ('● PKL Selesai',      _C.primary, _C.primaryFixed),
      'rejected'  => ('● Pendaftaran Ditolak', _C.error, _C.errorBg),
      _           => ('● Belum Lengkap',    _C.outline, const Color(0xFFF1F5F9)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.outlineVar, width: 1.2),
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
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _C.primaryFixed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: _C.primary),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: _C.onSurfaceVar),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: _C.onSurfaceVar,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value != null && value!.isNotEmpty ? value! : '—',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _C.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocItem extends StatelessWidget {
  const _DocItem({required this.label, required this.uploaded});
  final String label;
  final bool uploaded;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Row(
        children: [
          Icon(
            uploaded ? Icons.check_circle_rounded : Icons.pending_outlined,
            size: 18,
            color: uploaded ? _C.success : _C.outline,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _C.onSurface,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: uploaded ? _C.successBg : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              uploaded ? 'Sudah Diunggah' : 'Belum Ada',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: uploaded ? _C.success : _C.outline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: _C.primary),
        label: Text(
          label,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: _C.primary),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: _C.primaryFixed,
          side: BorderSide(color: _C.primary.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text, required this.color, required this.bg});
  final IconData icon;
  final String text;
  final Color color, bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: color,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.ctrl, required this.hint, required this.type});
  final String label, hint;
  final TextEditingController ctrl;
  final TextInputType type;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _C.onSurfaceVar,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: type,
          style: GoogleFonts.plusJakartaSans(fontSize: 14, color: _C.onSurface),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: _C.outline),
            filled: true,
            fillColor: _C.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: _C.primary,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _FileTile extends StatelessWidget {
  const _FileTile({
    required this.label,
    required this.existingName,
    required this.pickedName,
    required this.onPick,
  });

  final String label;
  final String? existingName;
  final String? pickedName;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final hasPicked   = pickedName != null;
    final hasExisting = existingName != null && existingName!.isNotEmpty;
    final displayName = hasPicked
        ? pickedName!
        : (hasExisting ? existingName! : null);
    final statusColor  = hasPicked ? _C.primary : (hasExisting ? _C.success : _C.outline);
    final statusBg     = hasPicked ? _C.primaryFixed : (hasExisting ? _C.successBg : _C.outlineVar.withValues(alpha: 0.4));

    return GestureDetector(
      onTap: onPick,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: statusBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: statusColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(
              hasPicked
                  ? Icons.check_circle_rounded
                  : (hasExisting ? Icons.description_rounded : Icons.upload_file_rounded),
              size: 20,
              color: statusColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _C.onSurface,
                    ),
                  ),
                  if (displayName != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      displayName,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: statusColor,
                        fontWeight: hasPicked ? FontWeight.w600 : FontWeight.w400,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ] else ...[
                    const SizedBox(height: 2),
                    Text(
                      'Belum diupload — ketuk untuk pilih file',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.outline),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: statusColor),
          ],
        ),
      ),
    );
  }
}
