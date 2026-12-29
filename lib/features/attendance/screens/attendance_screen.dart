import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/api/magang_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../shared/models/attendance.dart';
import '../../../shared/models/schedule.dart';
import '../provider/attendance_provider.dart';
import 'face_attendance_camera_screen.dart';

// Dashboard-aligned design tokens.
class _C {
  static const primary = Color(0xFFDC2626);
  static const primaryFixed = Color(0xFFFEE2E2);
  static const background = Color(0xFFF1F5F9);
  static const surface = Colors.white;
  static const onSurface = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF64748B);
  static const outline = Color(0xFF94A3B8);
  static const outlineVar = Color(0xFFE2E8F0);
  static const success = Color(0xFF16A34A);
  static const successBg = Color(0xFFF0FDF4);
  static const warning = Color(0xFFD97706);
  static const warningBg = Color(0xFFFFFBEB);
  static const warningText = Color(0xFF92400E);
  static const error = Color(0xFFDC2626);
  static const errorBg = Color(0xFFFEF2F2);
}

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});
  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  // Data
  MagangAttendance? _today;
  MagangSchedule? _todaySchedule;
  String? _loadError;
  bool _isLoading = true;

  // Permission state
  LocationPermission _locationPerm = LocationPermission.denied;
  bool _locationServiceEnabled = true;

  // Clock in/out state
  bool _isProcessing = false;
  String _currentAddress = '';

  // Live clock stream
  final Stream<DateTime> _timeStream = Stream.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  ).asBroadcastStream();

  @override
  void initState() {
    super.initState();
    _loadToday();
    _checkAndRequestPermissions();
  }

  // ── PERMISSION CHECK ON LOAD ─────────────────
  Future<void> _checkAndRequestPermissions() async {
    // Cek GPS service
    final svcOn = await Geolocator.isLocationServiceEnabled();
    // Cek status permission saat ini
    var perm = await Geolocator.checkPermission();

    // Kalau belum pernah diminta → minta sekarang
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }

    if (mounted) {
      setState(() {
        _locationServiceEnabled = svcOn;
        _locationPerm = perm;
      });
    }
  }

  // ── DATA ────────────────────────────────────
  Future<void> _loadToday() async {
    setState(() => _isLoading = true);
    try {
      final api = ref.read(magangApiProvider);
      final month = DateFmt.api(DateTime.now()).substring(0, 7);
      final responses = await Future.wait([
        api.getMyAttendance(month: month),
        api.getMySchedule(month: month),
      ]);

      final attendanceList = (responses[0]['data'] as List? ?? [])
          .map((e) => MagangAttendance.fromJson(e as Map<String, dynamic>))
          .toList();
      final scheduleList = (responses[1]['data'] as List? ?? [])
          .map((e) => MagangSchedule.fromJson(e as Map<String, dynamic>))
          .toList();

      final todayStr = DateFmt.api(DateTime.now());
      final attendance = attendanceList.cast<MagangAttendance?>().firstWhere(
        (a) => DateFmt.api(a!.date) == todayStr,
        orElse: () => null,
      );
      final schedule = scheduleList.cast<MagangSchedule?>().firstWhere(
        (s) => DateFmt.api(s!.date) == todayStr,
        orElse: () => null,
      );
      final todayAttendance =
          attendance ??
          (schedule?.status == 'normal'
              ? MagangAttendance(
                  id: schedule!.id,
                  date: schedule.date,
                  status: 'scheduled',
                  shift: schedule.shift,
                )
              : null);
      if (mounted) {
        setState(() {
          _today = todayAttendance;
          _todaySchedule = schedule;
          _loadError = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = 'Gagal memeriksa jadwal hari ini. Tarik untuk mencoba lagi.';
          _isLoading = false;
        });
      }
    }
  }

  bool get _hasSchedule => _todaySchedule != null
      ? _todaySchedule!.status == 'normal'
      : _today != null;
  bool get _canClockIn => _hasSchedule && !_today!.hasClockedIn;
  bool get _isDone =>
      _hasSchedule && _today!.hasClockedIn && _today!.hasClockedOut;

  // ── CLOCK IN/OUT ────────────────────────────
  Future<void> _doClock(bool isClockin) async {
    setState(() => _isProcessing = true);
    try {
      // 1. Lokasi dulu (termasuk minta permission)
      final pos = await _getLocation();
      if (pos == null) {
        setState(() => _isProcessing = false);
        return;
      }
      if (!mounted) return;

      // 2. Foto selfie dengan custom in-app camera (Hover & Biometric Face Scan Overlay)
      final String? photoPath = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => FaceAttendanceCameraScreen(
            isClockin: isClockin,
            address: _currentAddress,
            latitude: pos.latitude,
            longitude: pos.longitude,
            accuracy: pos.accuracy,
          ),
        ),
      );

      if (photoPath == null) {
        setState(() => _isProcessing = false);
        return;
      }

      // 3. Submit
      final api = ref.read(magangApiProvider);
      final Map<String, dynamic> resp;
      if (isClockin) {
        resp = await api.clockIn(
          photoPath: photoPath,
          lat: pos.latitude,
          lng: pos.longitude,
          address: _currentAddress,
          accuracy: pos.accuracy,
          isMocked: pos.isMocked,
        );
      } else {
        resp = await api.clockOut(
          photoPath: photoPath,
          lat: pos.latitude,
          lng: pos.longitude,
          address: _currentAddress,
          accuracy: pos.accuracy,
          isMocked: pos.isMocked,
        );
      }
      if (mounted) {
        _showSuccess(isClockin ? 'Clock In berhasil!' : 'Clock Out berhasil!');
        // Update _today langsung dari response API — jangan tunggu _loadToday
        final data = resp['data'];
        if (data is Map<String, dynamic>) {
          setState(() => _today = MagangAttendance.fromJson(data));
        }
        // Refresh penuh di background untuk riwayat
        _loadToday();
        ref
            .read(attendanceProvider.notifier)
            .load(month: DateFmt.api(DateTime.now()).substring(0, 7));
      }
    } catch (e) {
      if (mounted) _showError('Gagal menyimpan absensi. Coba lagi.');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<Position?> _getLocation() async {
    try {
      // 1. Cek apakah GPS service aktif
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          _showLocationDialog(
            'GPS tidak aktif',
            'Aktifkan layanan lokasi (GPS) di pengaturan perangkat untuk melanjutkan absensi.',
            onSettings: () => Geolocator.openLocationSettings(),
          );
        }
        return null;
      }

      // 2. Cek & minta izin lokasi
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        if (mounted) {
          _showLocationDialog(
            'Izin Lokasi Ditolak Permanen',
            'Izin lokasi telah ditolak permanen. Buka pengaturan aplikasi untuk mengaktifkannya.',
            onSettings: () => Geolocator.openAppSettings(),
          );
        }
        return null;
      }
      if (perm == LocationPermission.denied) {
        if (mounted) _showError('Izin lokasi diperlukan untuk absensi.');
        return null;
      }

      // 3. Ambil posisi dengan timeout
      final pos =
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
            ),
          ).timeout(
            const Duration(seconds: 20),
            onTimeout: () =>
                throw Exception('GPS timeout — coba pindah ke area terbuka.'),
          );

      if (pos.isMocked) {
        if (mounted) {
          _showError('Fake GPS terdeteksi. Nonaktifkan aplikasi fake GPS.');
        }
        return null;
      }

      // 4. Reverse geocode (optional, boleh gagal)
      try {
        final pm = await placemarkFromCoordinates(pos.latitude, pos.longitude);
        final p = pm.first;
        _currentAddress = [
          p.street,
          p.subLocality,
          p.locality,
          p.administrativeArea,
        ].where((s) => s != null && s.isNotEmpty).join(', ');
      } catch (_) {
        _currentAddress =
            'Lat: ${pos.latitude.toStringAsFixed(5)}, Lng: ${pos.longitude.toStringAsFixed(5)}';
      }
      return pos;
    } on Exception catch (e) {
      if (mounted) _showError(e.toString().replaceFirst('Exception: ', ''));
      return null;
    } catch (_) {
      if (mounted) _showError('Gagal mendapatkan lokasi. Pastikan GPS aktif.');
      return null;
    }
  }

  void _showLocationDialog(
    String title,
    String message, {
    required VoidCallback onSettings,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.location_off_outlined, color: _C.error, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            height: 1.5,
            color: _C.onSurfaceVar,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar),
            ),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              onSettings();
            },
            style: FilledButton.styleFrom(backgroundColor: _C.primary),
            child: Text(
              'Buka Pengaturan',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: _C.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: _C.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── BUILD ────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.background,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _C.primary))
          : RefreshIndicator(
              color: _C.primary,
              onRefresh: _loadToday,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _buildAppBar(),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildLiveClock(),
                        const SizedBox(height: 16),
                        if (!_locationServiceEnabled ||
                            _locationPerm == LocationPermission.denied ||
                            _locationPerm == LocationPermission.deniedForever)
                          _buildPermissionBanner(),
                        if (_hasSchedule) ...[
                          _buildClockTimesCard(),
                          const SizedBox(height: 16),
                          _buildShiftInfoCard(),
                          const SizedBox(height: 20),
                          _buildActionButton(),
                          const SizedBox(height: 16),
                          _buildLocationCard(),
                          const SizedBox(height: 8),
                          _buildRiwayatButton(context),
                        ] else if (_loadError != null) ...[
                          _buildScheduleLoadError(),
                        ] else ...[
                          _buildNoScheduleCard(),
                        ],
                      ]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  // ── PERMISSION BANNER ────────────────────────
  Widget _buildPermissionBanner() {
    final isPermanent = _locationPerm == LocationPermission.deniedForever;
    final isServiceOff = !_locationServiceEnabled;

    final title = isServiceOff
        ? 'GPS Tidak Aktif'
        : isPermanent
        ? 'Izin Lokasi Ditolak Permanen'
        : 'Izin Lokasi Diperlukan';

    final subtitle = isServiceOff
        ? 'Aktifkan layanan lokasi (GPS) di pengaturan perangkat.'
        : isPermanent
        ? 'Buka pengaturan aplikasi dan aktifkan izin lokasi secara manual.'
        : 'Aplikasi memerlukan izin lokasi untuk melakukan absensi.';

    final btnLabel = isServiceOff || isPermanent
        ? 'Buka Pengaturan'
        : 'Berikan Izin';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.warningBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.location_off_outlined, color: _C.warning, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _C.warningText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _C.warningText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      if (isServiceOff) {
                        await Geolocator.openLocationSettings();
                      } else if (isPermanent) {
                        await Geolocator.openAppSettings();
                      } else {
                        // Minta permission lagi
                        final perm = await Geolocator.requestPermission();
                        if (mounted) setState(() => _locationPerm = perm);
                      }
                      // Setelah kembali dari settings, recheck
                      await _checkAndRequestPermissions();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _C.warning,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(btnLabel),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── APP BAR — PREMIUM GRADIENT HEADER ─────────
  Widget _buildAppBar() {
    final String zoneLabel;
    final Color zoneColor;

    if (_isDone) {
      zoneLabel = '● Terverifikasi';
      zoneColor = const Color(0xFF4ADE80);
    } else if (_hasSchedule) {
      zoneLabel = '● Ada Jadwal';
      zoneColor = Colors.white;
    } else {
      zoneLabel = '● Tidak Ada Jadwal';
      zoneColor = Colors.white.withValues(alpha: 0.65);
    }

    final today = DateTime.now();
    final days = ['Minggu','Senin','Selasa','Rabu','Kamis','Jumat','Sabtu'];
    final months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    final dateStr = '${days[today.weekday % 7]}, ${today.day} ${months[today.month - 1]} ${today.year}';

    return SliverAppBar(
      expandedHeight: 130,
      pinned: true,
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
                        const Icon(Icons.fingerprint_rounded, color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          'Absensi',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            zoneLabel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: zoneColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 12, color: Color(0xBBFFFFFF)),
                        const SizedBox(width: 5),
                        Text(
                          dateStr,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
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
          height: 20,
          decoration: const BoxDecoration(
            color: _C.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
        ),
      ),
    );
  }

  // ── LIVE CLOCK ───────────────────────────────
  Widget _buildLiveClock() {
    return StreamBuilder<DateTime>(
      stream: _timeStream,
      builder: (_, snap) {
        final now = snap.data ?? DateTime.now();
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _C.outlineVar, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: _C.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'WAKTU SISTEM PRESENSI (WIB)',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _C.onSurfaceVar,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                DateFormat('HH:mm:ss').format(now),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: _C.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(now),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _C.onSurfaceVar,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── CLOCK TIMES CARD ─────────────────────────
  Widget _buildClockTimesCard() {
    final t = _today!;
    final ciStr = t.clockIn != null ? DateFmt.time(t.clockIn!) : null;
    final coStr = t.clockOut != null ? DateFmt.time(t.clockOut!) : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _timeBox('Clock In', ciStr, Icons.login_rounded)),
              const SizedBox(width: 12),
              Expanded(
                child: _timeBox('Clock Out', coStr, Icons.logout_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _statusBadge(t.status),
          if (t.workHours != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              decoration: BoxDecoration(
                color: _C.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _C.outlineVar),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 16,
                    color: _C.onSurfaceVar,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Total Jam Kerja: ${DateFmt.workHours(t.workHours!)}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _C.onSurfaceVar,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (t.clockInPhotoUrl != null || t.clockOutPhotoUrl != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: t.clockInPhotoUrl != null
                      ? _AttendancePhotoTile(
                          label: 'Foto Masuk',
                          time: ciStr,
                          url: t.clockInPhotoUrl!,
                          address: t.clockInAddress,
                        )
                      : const _EmptyPhotoSlot(label: 'Foto Masuk'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: t.clockOutPhotoUrl != null
                      ? _AttendancePhotoTile(
                          label: 'Foto Pulang',
                          time: coStr,
                          url: t.clockOutPhotoUrl!,
                          address: t.clockOutAddress,
                        )
                      : const _EmptyPhotoSlot(label: 'Foto Pulang'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _timeBox(String label, String? time, IconData icon) {
    final has = time != null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: has ? _C.primaryFixed : _C.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: has ? _C.primary.withValues(alpha: 0.3) : _C.outlineVar,
          width: has ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: has ? _C.primary : _C.outline, size: 22),
          const SizedBox(height: 8),
          Text(
            time ?? '--:--',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: has ? _C.primary : _C.outline,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: has ? _C.onSurfaceVar : _C.outline,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    final (label, bg, fg, icon) = switch (status.toLowerCase()) {
      'present' => (
        'Hadir',
        _C.successBg,
        _C.success,
        Icons.check_circle_outline,
      ),
      'late' => (
        'Terlambat',
        _C.warningBg,
        _C.warningText,
        Icons.schedule_outlined,
      ),
      'absent' => ('Tidak Hadir', _C.errorBg, _C.error, Icons.cancel_outlined),
      'scheduled' => (
        'Terjadwal',
        _C.primaryFixed,
        _C.primary,
        Icons.event_available_outlined,
      ),
      _ => (
        'Belum Absen',
        _C.outlineVar,
        _C.onSurfaceVar,
        Icons.pending_outlined,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              color: fg,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ── SHIFT INFO CARD ──────────────────────────
  Widget _buildShiftInfoCard() {
    final shift = _today?.shift;
    if (shift == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.work_outline_rounded,
                color: _C.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Informasi Shift',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _infoRow(
            Icons.badge_outlined,
            'Shift',
            shift['name']?.toString() ?? '-',
          ),
          _infoRow(
            Icons.schedule_outlined,
            'Jam Kerja',
            '${shift['start_time'] ?? '-'} – ${shift['end_time'] ?? '-'}',
          ),
          if (shift['break_duration'] != null)
            _infoRow(
              Icons.coffee_outlined,
              'Istirahat',
              '${shift['break_duration']} menit',
            ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: _C.outline),
          const SizedBox(width: 10),
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: _C.onSurfaceVar,
              ),
            ),
          ),
          Text('·  ', style: const TextStyle(color: _C.outline)),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _C.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── ACTION BUTTON ────────────────────────────
  Widget _buildActionButton() {
    if (_isDone) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _C.successBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded, color: _C.success, size: 28),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Absen Hari Ini Selesai',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _C.success,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Terima kasih atas kerja keras kamu!',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _C.success.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final isClockin = _canClockIn;
    final label = isClockin ? 'Clock In Sekarang' : 'Clock Out Sekarang';
    final btnColor = isClockin ? _C.success : _C.warning;
    final btnIcon = isClockin ? Icons.login_rounded : Icons.logout_rounded;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: _isProcessing ? null : () => _doClock(isClockin),
        style: FilledButton.styleFrom(
          backgroundColor: btnColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _C.outlineVar,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        icon: _isProcessing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Icon(btnIcon, size: 22),
        label: Text(_isProcessing ? 'Memproses...' : label),
      ),
    );
  }

  // ── LOCATION CARD ────────────────────────────
  Widget _buildLocationCard() {
    final addr = _currentAddress.isNotEmpty
        ? _currentAddress
        : _today?.clockOutAddress ?? _today?.clockInAddress ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: _C.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Lokasi Absen',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          addr.isNotEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _C.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _C.outlineVar),
                  ),
                  child: Text(
                    addr,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: _C.onSurface,
                      height: 1.5,
                    ),
                  ),
                )
              : Row(
                  children: [
                    const Icon(
                      Icons.location_off_outlined,
                      size: 20,
                      color: _C.outline,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Lokasi akan terdeteksi saat absen',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: _C.onSurfaceVar,
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  // ── RIWAYAT BUTTON ───────────────────────────
  Widget _buildRiwayatButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _showRiwayatSheet(context),
      icon: const Icon(Icons.history_rounded, size: 18),
      label: Text(
        'Lihat Riwayat Absensi',
        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: _C.primary,
        side: const BorderSide(color: _C.outlineVar, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        minimumSize: const Size(double.infinity, 0),
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ── NO SCHEDULE CARD ─────────────────────────
  Widget _buildNoScheduleCard() {
    final isHoliday = _todaySchedule?.status == 'holiday';
    final isCancelled = _todaySchedule?.status == 'cancelled';
    final title = isHoliday
        ? 'Hari Libur Terjadwal'
        : isCancelled
        ? 'Jadwal Hari Ini Dibatalkan'
        : 'Tidak Ada Jadwal Hari Ini';
    final message = isHoliday
        ? 'Hari ini ditandai sebagai hari libur pada jadwalmu.'
        : isCancelled
        ? 'Jadwal kerja hari ini telah dibatalkan.'
        : 'Kamu tidak memiliki jadwal kerja hari ini.\nHubungi pembimbing jika ada kesalahan.';

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: _C.outlineVar,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_busy_outlined,
              size: 48,
              color: _C.onSurfaceVar,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _C.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: _C.onSurfaceVar,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _C.primaryFixed,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.wb_sunny_outlined,
                  color: _C.primary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'Nikmati hari istirahatmu!',
                  style: GoogleFonts.plusJakartaSans(
                    color: _C.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleLoadError() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(children: [
        const Icon(Icons.cloud_off_outlined, size: 40, color: _C.warning),
        const SizedBox(height: 12),
        Text(
          'Jadwal belum dapat diperiksa',
          style: GoogleFonts.plusJakartaSans(
              fontSize: 16, fontWeight: FontWeight.w700, color: _C.onSurface),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          _loadError!,
          style: GoogleFonts.plusJakartaSans(
              fontSize: 13, color: _C.onSurfaceVar, height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: _loadToday,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba lagi'),
          style: TextButton.styleFrom(foregroundColor: _C.primary),
        ),
      ]),
    );
  }

  // ── RIWAYAT BOTTOM SHEET ─────────────────────
  void _showRiwayatSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _RiwayatSheet(),
    );
  }
}

// ── RIWAYAT BOTTOM SHEET ───────────────────────
class _RiwayatSheet extends ConsumerStatefulWidget {
  const _RiwayatSheet();
  @override
  ConsumerState<_RiwayatSheet> createState() => _RiwayatSheetState();
}

class _RiwayatSheetState extends ConsumerState<_RiwayatSheet> {
  String _month = _currentMonth();

  static String _currentMonth() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(attendanceProvider.notifier).load(month: _month),
    );
  }

  void _changeMonth(int delta) {
    final dt = DateTime.parse('$_month-01');
    final next = DateTime(dt.year, dt.month + delta);
    if (next.isAfter(DateTime.now())) return;
    final m = '${next.year}-${next.month.toString().padLeft(2, '0')}';
    setState(() => _month = m);
    ref.read(attendanceProvider.notifier).load(month: m);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(attendanceProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: _C.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _C.outlineVar,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Text(
                    'Riwayat Absensi',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _C.onSurface,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      size: 20,
                      color: _C.onSurfaceVar,
                    ),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            // Month picker
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: _C.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _C.outlineVar),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.chevron_left_rounded,
                        color: _C.primary,
                      ),
                      onPressed: () => _changeMonth(-1),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          DateFmt.monthYear(DateTime.parse('$_month-01')),
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: _C.onSurface,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.chevron_right_rounded,
                        color: _C.primary,
                      ),
                      onPressed: () => _changeMonth(1),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: s.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: _C.primary),
                    )
                  : s.items.isEmpty
                  ? Center(
                      child: Text(
                        'Belum ada data absensi.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          color: _C.onSurfaceVar,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: ctrl,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: s.items.length,
                      itemBuilder: (_, i) => _RiwayatCard(s.items[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RiwayatCard extends StatelessWidget {
  const _RiwayatCard(this.a);
  final MagangAttendance a;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(a.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              a.date.day.toString(),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFmt.dateFull(a.date),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _C.onSurface,
                  ),
                ),
                if (a.shift?['name'] != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    a.shift!['name'] as String,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: _C.onSurfaceVar,
                    ),
                  ),
                ],
                if (a.hasClockedIn) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.login_rounded,
                        size: 12,
                        color: _C.outline,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFmt.time(a.clockIn!),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: _C.onSurfaceVar,
                        ),
                      ),
                      if (a.hasClockedOut) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.logout_rounded,
                          size: 12,
                          color: _C.outline,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          DateFmt.time(a.clockOut!),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: _C.onSurfaceVar,
                          ),
                        ),
                      ],
                      if (a.workHours != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          DateFmt.workHours(a.workHours!),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _C.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                if (a.clockInPhotoUrl != null || a.clockOutPhotoUrl != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (a.clockInPhotoUrl != null)
                        _PhotoChip(
                          label: 'Foto Masuk',
                          onTap: () => _showAttendancePhotoDialog(
                            context,
                            url: a.clockInPhotoUrl!,
                            title: 'Foto Absen Masuk',
                            subtitle: a.clockIn != null
                                ? '${DateFmt.dateFull(a.date)} · ${DateFmt.time(a.clockIn!)}'
                                : DateFmt.dateFull(a.date),
                            address: a.clockInAddress,
                          ),
                        ),
                      if (a.clockOutPhotoUrl != null)
                        _PhotoChip(
                          label: 'Foto Pulang',
                          onTap: () => _showAttendancePhotoDialog(
                            context,
                            url: a.clockOutPhotoUrl!,
                            title: 'Foto Absen Pulang',
                            subtitle: a.clockOut != null
                                ? '${DateFmt.dateFull(a.date)} · ${DateFmt.time(a.clockOut!)}'
                                : DateFmt.dateFull(a.date),
                            address: a.clockOutAddress,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              statusLabel(a.status),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPhotoSlot extends StatelessWidget {
  const _EmptyPhotoSlot({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _C.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.outlineVar),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.photo_camera_outlined, size: 22, color: _C.outline),
                const SizedBox(height: 4),
                Text(
                  'Belum ada',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: _C.outline,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                const Icon(Icons.photo_camera_outlined, size: 13, color: _C.outline),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _C.outline,
                    ),
                    overflow: TextOverflow.ellipsis,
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

class _AttendancePhotoTile extends StatelessWidget {
  const _AttendancePhotoTile({
    required this.label,
    required this.url,
    this.time,
    this.address,
  });

  final String label;
  final String url;
  final String? time;
  final String? address;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showAttendancePhotoDialog(
        context,
        url: url,
        title: label,
        subtitle: time != null ? 'Pukul $time WIB' : null,
        address: address,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: _C.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _C.outlineVar),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, _) => const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _C.primary,
                    ),
                  ),
                ),
                errorWidget: (_, _, _) => const Center(
                  child: Icon(Icons.broken_image_outlined, color: _C.outline),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Row(
                children: [
                  const Icon(Icons.photo_camera_outlined, size: 13, color: _C.onSurfaceVar),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      label,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _C.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.open_in_full_rounded, size: 12, color: _C.outline),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoChip extends StatelessWidget {
  const _PhotoChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _C.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _C.outlineVar),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.photo_outlined, size: 13, color: _C.primary),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _C.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showAttendancePhotoDialog(
  BuildContext context, {
  required String url,
  required String title,
  String? subtitle,
  String? address,
}) {
  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _C.onSurface,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: _C.onSurfaceVar,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.6,
              ),
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, _) => const SizedBox(
                    height: 220,
                    child: Center(
                      child: CircularProgressIndicator(color: _C.primary),
                    ),
                  ),
                  errorWidget: (_, _, _) => const SizedBox(
                    height: 180,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_outlined, size: 36, color: _C.outline),
                          SizedBox(height: 6),
                          Text('Foto tidak dapat dimuat'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (address != null && address.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 15, color: _C.onSurfaceVar),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        address,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: _C.onSurfaceVar,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
