import 'dart:io';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/api/magang_api.dart';
import '../../auth/provider/auth_provider.dart';
import '../../dashboard/provider/dashboard_provider.dart';

class _C {
  static const primary      = Color(0xFFDC2626);
  static const background   = Color(0xFFF8FAFC);
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF475569);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
  static const successBg    = Color(0xFFF0FDF4);
  static const error        = Color(0xFFDC2626);
  static const errorBg      = Color(0xFFFEF2F2);
}

class IdCardScreen extends ConsumerStatefulWidget {
  const IdCardScreen({super.key});

  @override
  ConsumerState<IdCardScreen> createState() => _IdCardScreenState();
}

class _IdCardScreenState extends ConsumerState<IdCardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _flipCtrl;
  late Animation<double> _flipAnim;

  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _placement;
  bool _loadingProfile = true;
  bool _downloading = false;
  bool _uploadingPhoto = false;
  String? _downloadError;
  String? _savedPath;
  bool _isBack = false;

  @override
  void initState() {
    super.initState();
    _flipCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _flipAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipCtrl, curve: Curves.easeInOutCubic),
    );
    _loadProfile();
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loadingProfile = true);
    try {
      final profileResp = await ref.read(magangApiProvider).getProfile();
      Map<String, dynamic>? plData;
      try {
        final plResp = await ref.read(magangApiProvider).getMyPlacement();
        plData = plResp['data'] as Map<String, dynamic>?;
      } catch (_) {}

      if (mounted) {
        setState(() {
          _profile = profileResp['data'] as Map<String, dynamic>?;
          _placement = plData;
          _loadingProfile = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  void _flipCard() {
    if (_isBack) {
      _flipCtrl.reverse();
    } else {
      _flipCtrl.forward();
    }
    setState(() => _isBack = !_isBack);
  }

  void _showSide(bool back) {
    if (_isBack == back) return;
    _flipCard();
  }

  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Perbarui Foto ID Card',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: _C.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFF1F5F9),
                  child: Icon(Icons.camera_alt_rounded, color: _C.primary),
                ),
                title: Text('Ambil Foto Kamera',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFF1F5F9),
                  child: Icon(Icons.photo_library_rounded, color: _C.primary),
                ),
                title: Text('Pilih dari Galeri',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    final img = await picker.pickImage(
      source: source,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 85,
      maxWidth: 800,
      maxHeight: 1200,
    );

    if (img == null || !mounted) return;

    setState(() => _uploadingPhoto = true);
    try {
      await ref.read(magangApiProvider).updateBasicProfile(fotoPath: img.path);
      await _loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto ID Card berhasil diperbarui!'),
            backgroundColor: _C.success,
          ),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        final msg = (e.response?.data as Map?)?['message'] as String? ?? 'Gagal upload foto.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: _C.error),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _download() async {
    setState(() {
      _downloading = true;
      _downloadError = null;
    });
    try {
      final bytes = await ref.read(magangApiProvider).downloadIdCard();
      final dir   = await getApplicationDocumentsDirectory();
      final file  = File('${dir.path}/id-card-magang.pdf');
      await file.writeAsBytes(bytes);
      setState(() => _savedPath = file.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ID Card PDF berhasil diunduh ke perangkat.'),
            backgroundColor: _C.success,
          ),
        );
      }
    } catch (_) {
      setState(() => _downloadError = 'File PDF ID Card belum di-generate oleh admin.');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  // Getters with fallbacks to AuthState
  String get _name {
    final fromProfile = _profile?['name'] as String?;
    if (fromProfile != null && fromProfile.trim().isNotEmpty) return fromProfile.trim();
    return ref.watch(authProvider).userName ?? 'PESERTA MAGANG';
  }

  String get _nisn {
    final fromProfile = _profile?['nisn'] as String?;
    if (fromProfile != null && fromProfile.trim().isNotEmpty) return fromProfile.trim();
    return ref.watch(authProvider).userNisn ?? '-';
  }

  String get _division {
    // 1. Check local _placement fetched from /my/placement
    final d1 = _extractDivisionName(_placement);
    if (d1 != null && d1.isNotEmpty) return d1;

    // 2. Check active dashboard placement from dashboardProvider
    final d2 = _extractDivisionName(ref.watch(dashboardProvider).placement);
    if (d2 != null && d2.isNotEmpty) return d2;

    // 3. Check profile placement from /my/profile
    final d3 = _extractDivisionName(_profile?['placement'] as Map?);
    if (d3 != null && d3.isNotEmpty) return d3;

    // 4. Check direct profile division
    final d4 = _extractDivisionName(_profile);
    if (d4 != null && d4.isNotEmpty) return d4;

    // 5. Fallback division matching template g1 reference (Teknisi)
    return 'Teknisi';
  }

  String? _extractDivisionName(Map? map) {
    if (map == null) return null;
    final div = map['division'];
    if (div is Map) {
      final name = div['name'] as String?;
      if (name != null && name.trim().isNotEmpty) return name.trim();
    } else if (div is String && div.trim().isNotEmpty) {
      return div.trim();
    }
    final divName = map['division_name'] as String?;
    if (divName != null && divName.trim().isNotEmpty) return divName.trim();
    return null;
  }

  String get _school {
    final sch = (_profile?['school'] as Map?)?['name'] as String?
        ?? _profile?['school_name'] as String?;
    return sch ?? 'SMK Mitra Rasi Bintang';
  }

  String? get _photoUrl => _profile?['profile_photo'] as String?;

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    // Horizontal Landscape Card matching rectReal.png (Ratio 979 x 624 -> 1.5689)
    final cardW = math.min(screenW - 32, 380.0);
    final cardH = cardW * (624.0 / 979.0);

    return Scaffold(
      backgroundColor: _C.background,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ── Premium App Bar ─────────────────────────────────────────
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
            actions: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                ),
                tooltip: 'Muat Ulang',
                onPressed: _loadProfile,
              ),
              const SizedBox(width: 8),
            ],
            title: Text(
              'ID Card Magang',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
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
                ],
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(16),
              child: Container(
                height: 16,
                decoration: const BoxDecoration(
                  color: _C.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
              ),
            ),
          ),

          // ── Main Content ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              child: Column(
                children: [
                  if (_loadingProfile)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(
                        color: _C.primary,
                        backgroundColor: Color(0xFFE2E8F0),
                        minHeight: 2,
                      ),
                    ),

                  // Side Switcher Pill
                  _buildSideSwitcher(),
                  const SizedBox(height: 16),

                  // 3D Flippable Card
                  Center(
                    child: GestureDetector(
                      onTap: _flipCard,
                      child: AnimatedBuilder(
                        animation: _flipAnim,
                        builder: (context, child) {
                          final angle = _flipAnim.value * math.pi;
                          final isUnder = angle > (math.pi / 2);

                          return Transform(
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.001) // perspective
                              ..rotateY(angle),
                            alignment: Alignment.center,
                            child: isUnder
                                ? Transform(
                                    transform: Matrix4.identity()..rotateY(math.pi),
                                    alignment: Alignment.center,
                                    child: _buildBackCard(cardW, cardH),
                                  )
                                : _buildFrontCard(cardW, cardH),
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Flip Hint Pill
                  InkWell(
                    onTap: _flipCard,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _C.outlineVar),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.sync_rounded, size: 16, color: _C.primary),
                          const SizedBox(width: 6),
                          Text(
                            _isBack
                                ? 'Ketuk untuk melihat Tampak Depan'
                                : 'Ketuk untuk membalik ke Tampak Belakang',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _C.onSurfaceVar,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Actions Section: Change Photo & Download PDF
                  _buildActionControls(),

                  const SizedBox(height: 18),

                  // Saved path / Download notification
                  if (_savedPath != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _C.successBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _C.success.withValues(alpha: 0.25)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.check_circle_rounded, color: _C.success, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('File PDF Tersimpan',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12, fontWeight: FontWeight.w700, color: _C.success)),
                              Text(_savedPath!,
                                  style: GoogleFonts.plusJakartaSans(fontSize: 10.5, color: _C.success),
                                  overflow: TextOverflow.ellipsis, maxLines: 2),
                            ],
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (_downloadError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _C.errorBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _C.error.withValues(alpha: 0.25)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.info_outline_rounded, color: _C.error, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_downloadError!,
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12, color: _C.error, height: 1.4)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Details Card
                  _buildStudentInfoCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Switcher Pill ──────────────────────────────────────────────────────────
  Widget _buildSideSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _switcherTab('Tampak Depan', Icons.badge_outlined, !_isBack, () => _showSide(false)),
          _switcherTab('Tampak Belakang', Icons.article_outlined, _isBack, () => _showSide(true)),
        ],
      ),
    );
  }

  Widget _switcherTab(String title, IconData icon, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: active ? _C.primary : _C.onSurfaceVar),
            const SizedBox(width: 6),
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? _C.onSurface : _C.onSurfaceVar,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── FRONT CARD (rect1.png + rectReal.png reference layout) ─────────────────
  Widget _buildFrontCard(double w, double h) {
    // Smart name splitting & adaptive sizing to prevent any overlap with photo circle
    final rawName = _name.trim().toUpperCase();
    final nameWords = rawName.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final List<String> nameLines = [];
    if (nameWords.isEmpty) {
      nameLines.add('PESERTA MAGANG');
    } else if (nameWords.length == 1) {
      nameLines.add(nameWords.first);
    } else if (nameWords.length == 2) {
      nameLines.add(nameWords[0]);
      nameLines.add(nameWords[1]);
    } else if (nameWords.length == 3) {
      if (nameWords[0].length + nameWords[1].length <= 11) {
        nameLines.add('${nameWords[0]} ${nameWords[1]}');
        nameLines.add(nameWords[2]);
      } else {
        nameLines.add(nameWords[0]);
        nameLines.add('${nameWords[1]} ${nameWords[2]}');
      }
    } else if (nameWords.length == 4) {
      nameLines.add('${nameWords[0]} ${nameWords[1]}');
      nameLines.add('${nameWords[2]} ${nameWords[3]}');
    } else {
      final mid = (nameWords.length / 2).ceil();
      nameLines.add(nameWords.sublist(0, mid).join(' '));
      nameLines.add(nameWords.sublist(mid).join(' '));
    }

    // Adaptive font size based on the longest text line
    final longestLen = nameLines.fold<int>(0, (max, l) => l.length > max ? l.length : max);
    final double nameFontSize;
    if (longestLen <= 7) {
      nameFontSize = w * 0.064;
    } else if (longestLen <= 11) {
      nameFontSize = w * 0.054;
    } else if (longestLen <= 15) {
      nameFontSize = w * 0.046;
    } else {
      nameFontSize = w * 0.040;
    }

    final division = _division.trim();
    final qrData = _nisn.trim().isNotEmpty && _nisn != '-' ? _nisn.trim() : '0000000000';

    // Circle photo size & position exactly matching rectReal.png
    final photoDiameter = w * 0.345;
    // Safe text container width: leaves a clear margin before the circle's outer red ring (which starts at ~0.439 * w)
    final textContainerWidth = w * 0.335;

    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background Template (rect1.png)
            Image.asset(
              'assets/images/rect1.png',
              fit: BoxFit.cover,
              width: w,
              height: h,
            ),

            // Student Photo inside Circular Cutout Frame
            Positioned(
              left: w * 0.464,
              top: h * 0.228,
              width: photoDiameter,
              height: photoDiameter,
              child: _buildStudentPhoto(w, h, photoDiameter, photoDiameter),
            ),

            // #BintangnyaInternet Badge Overlay (in front of photo, matching rectReal.png)
            Positioned(
              left: w * 0.638,
              top: h * 0.655,
              width: w * 0.170,
              height: h * 0.125,
              child: Image.asset(
                'assets/images/bintangnya_badge.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const SizedBox(),
              ),
            ),

            // Name & Division Block on the Left Side (Strictly bounded so it never collides with circle)
            Positioned(
              left: w * 0.078,
              top: h * 0.28,
              width: textContainerWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final line in nameLines) ...[
                    SizedBox(
                      width: textContainerWidth,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          line,
                          maxLines: 1,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: nameFontSize,
                            fontWeight: FontWeight.w900,
                            height: 1.10,
                            color: const Color(0xFF0F172A),
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  SizedBox(height: h * 0.016),
                  SizedBox(
                    width: textContainerWidth,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RichText(
                        maxLines: 1,
                        text: TextSpan(
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: w * 0.030,
                            color: const Color(0xFF1E293B),
                            fontWeight: FontWeight.w700,
                          ),
                          children: [
                            const TextSpan(text: 'Peserta Magang '),
                            TextSpan(
                              text: division,
                              style: const TextStyle(
                                color: Color(0xFFDC2626),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // QR Code on Bottom-Left (matching rectReal.png)
            Positioned(
              left: w * 0.078,
              bottom: h * 0.085,
              width: w * 0.155,
              height: w * 0.155,
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  padding: EdgeInsets.zero,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF0F172A),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Student Photo Component ───────────────────────────────────────────────
  Widget _buildStudentPhoto(double w, double h, double photoW, double photoH) {
    if (_uploadingPhoto) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            shape: BoxShape.circle,
          ),
          child: const CircularProgressIndicator(color: _C.primary, strokeWidth: 2.5),
        ),
      );
    }

    if (_photoUrl != null && _photoUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          _photoUrl!,
          width: photoW,
          height: photoH,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (context, error, stackTrace) => _buildPhotoFallback(photoW),
        ),
      );
    }

    return _buildPhotoFallback(photoW);
  }

  Widget _buildPhotoFallback(double size) {
    return GestureDetector(
      onTap: _pickAndUploadPhoto,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          border: Border.all(color: _C.primary.withValues(alpha: 0.35), width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, size: size * 0.22, color: _C.primary),
            const SizedBox(height: 3),
            Text(
              'Unggah Foto',
              style: GoogleFonts.plusJakartaSans(
                fontSize: size * 0.08,
                fontWeight: FontWeight.w700,
                color: _C.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── BACK CARD (rect2.png layout) ──────────────────────────────────────────
  Widget _buildBackCard(double w, double h) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background Template (rect2.png)
            Image.asset(
              'assets/images/rect2.png',
              fit: BoxFit.cover,
              width: w,
              height: h,
            ),

            // Left Red Graphics Info
            Positioned(
              left: w * 0.05,
              bottom: h * 0.08,
              width: w * 0.28,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'PT RASI BINTANG',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: w * 0.025,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                  Text(
                    'Internet Service Provider',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: w * 0.019,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ),

            // Right White Area Content (Terms & Credentials)
            Positioned(
              left: w * 0.36,
              right: w * 0.06,
              top: h * 0.07,
              bottom: h * 0.26,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Title Bar
                  Row(
                    children: [
                      Container(
                        width: 3,
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'KETENTUAN KARTU IDENTITAS',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: w * 0.026,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF0F172A),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),

                  // Terms list
                  _ruleRow(w, '1', 'Kartu tanda pengenal sah magang PT Rasi Bintang Perkasa.'),
                  _ruleRow(w, '2', 'Wajib dipakai selama jam dinas & operasional lapangan.'),
                  _ruleRow(w, '3', 'Dilarang memindahtangankan kartu kepada pihak lain.'),
                  _ruleRow(w, '4', 'Kehilangan segera lapor ke admin / koordinator magang.'),

                  // Student Mini Credential Card
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
                    ),
                    child: Column(
                      children: [
                        _credRow(w, 'NISN', _nisn),
                        const SizedBox(height: 2),
                        _credRow(w, 'Sekolah', _school),
                        const SizedBox(height: 2),
                        _credRow(w, 'Divisi', _division),
                        const SizedBox(height: 2),
                        _credRow(w, 'Status', 'AKTIF • TERVERIFIKASI', isSuccess: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ruleRow(double w, String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.only(top: 1, right: 6),
            decoration: const BoxDecoration(
              color: Color(0xFF0F172A),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              num,
              style: GoogleFonts.plusJakartaSans(
                fontSize: w * 0.024,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.plusJakartaSans(
                fontSize: w * 0.026,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _credRow(double w, String label, String val, {bool isSuccess = false}) {
    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: w * 0.024,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF475569),
          ),
        ),
        const Spacer(),
        Text(
          val,
          style: GoogleFonts.plusJakartaSans(
            fontSize: w * 0.025,
            fontWeight: FontWeight.w900,
            color: isSuccess ? const Color(0xFF15803D) : const Color(0xFF0F172A),
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // ── Action Controls (Change Photo & Download PDF) ──────────────────────────
  Widget _buildActionControls() {
    return Row(
      children: [
        // Update Photo Button
        Expanded(
          child: OutlinedButton.icon(
            icon: _uploadingPhoto
                ? const SizedBox(
                    width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: _C.primary))
                : const Icon(Icons.camera_alt_outlined, size: 18),
            label: Text(
              _uploadingPhoto ? 'Mengunggah...' : 'Ganti Foto',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: _uploadingPhoto ? null : _pickAndUploadPhoto,
            style: OutlinedButton.styleFrom(
              foregroundColor: _C.onSurface,
              side: const BorderSide(color: _C.outlineVar, width: 1.2),
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Download PDF Button
        Expanded(
          child: ElevatedButton.icon(
            icon: _downloading
                ? const SizedBox(
                    width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.download_rounded, size: 18),
            label: Text(
              _downloading ? 'Mengunduh...' : 'Unduh PDF',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: _downloading ? null : _download,
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _C.primary.withValues(alpha: 0.6),
              disabledForegroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ),
      ],
    );
  }

  // ── Student Info Summary Card ──────────────────────────────────────────────
  Widget _buildStudentInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.outlineVar),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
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
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.verified_user_rounded, color: _C.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Informasi ID Magang',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _C.onSurface,
                    ),
                  ),
                  Text(
                    'Terdaftar di sistem PT Rasi Bintang Perkasa',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: _C.onSurfaceVar,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: _C.outlineVar),
          const SizedBox(height: 12),
          _detailRow(Icons.person_outline_rounded, 'Nama Lengkap', _name),
          const SizedBox(height: 10),
          _detailRow(Icons.badge_outlined, 'NISN Siswa', _nisn),
          const SizedBox(height: 10),
          _detailRow(Icons.work_outline_rounded, 'Divisi / Program', _division),
          const SizedBox(height: 10),
          _detailRow(Icons.school_outlined, 'Asal Sekolah', _school),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _C.onSurfaceVar),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: _C.onSurfaceVar,
          ),
        ),
        const Spacer(),
        Expanded(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _C.onSurface,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
