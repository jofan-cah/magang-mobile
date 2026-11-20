import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

class FaceAttendanceCameraScreen extends StatefulWidget {
  const FaceAttendanceCameraScreen({
    super.key,
    required this.isClockin,
    this.address,
    this.latitude,
    this.longitude,
    this.accuracy,
  });

  final bool isClockin;
  final String? address;
  final double? latitude;
  final double? longitude;
  final double? accuracy;

  @override
  State<FaceAttendanceCameraScreen> createState() => _FaceAttendanceCameraScreenState();
}

class _FaceAttendanceCameraScreenState extends State<FaceAttendanceCameraScreen>
    with TickerProviderStateMixin {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  bool _isInitializing = true;
  bool _isCapturing = false;
  bool _isPermissionDenied = false;
  String? _errorMessage;
  FlashMode _flashMode = FlashMode.off;

  late AnimationController _scanAnimCtrl;
  late Animation<double> _scanAnimation;

  late AnimationController _pulseAnimCtrl;
  late Animation<double> _pulseAnimation;

  late Timer _clockTimer;
  DateTime _currentTime = DateTime.now();

  @override
  void initState() {
    super.initState();

    // Scanner laser animation moving up & down
    _scanAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _scanAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanAnimCtrl, curve: Curves.easeInOut),
    );

    // Pulse animation for silhouette glow
    _pulseAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(parent: _pulseAnimCtrl, curve: Curves.easeInOut),
    );

    // Live clock ticker
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _currentTime = DateTime.now());
      }
    });

    _initCamera();
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _scanAnimCtrl.dispose();
    _pulseAnimCtrl.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      setState(() {
        _isInitializing = true;
        _errorMessage = null;
        _isPermissionDenied = false;
      });

      // 1. Minta izin kamera secara dinamis
      var status = await Permission.camera.status;
      if (!status.isGranted) {
        status = await Permission.camera.request();
      }

      if (!status.isGranted) {
        if (mounted) {
          setState(() {
            _isPermissionDenied = true;
            _errorMessage = 'Izin kamera diperlukan untuk mengambil foto presensi.';
            _isInitializing = false;
          });
        }
        return;
      }

      // 2. Ambil daftar kamera
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _errorMessage = 'Kamera tidak ditemukan pada perangkat ini.';
          _isInitializing = false;
        });
        return;
      }

      // Prioritas kamera depan (front-facing) untuk selfie presensi
      int frontIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _selectedCameraIndex = frontIndex != -1 ? frontIndex : 0;

      await _setupController(_cameras[_selectedCameraIndex]);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mengakses kamera: $e';
          _isInitializing = false;
        });
      }
    }
  }

  Future<void> _setupController(CameraDescription camera) async {
    final prevController = _controller;
    final newController = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    await prevController?.dispose();

    if (mounted) {
      setState(() {
        _controller = newController;
        _isInitializing = true;
      });
    }

    try {
      await newController.initialize();
      try {
        await newController.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } catch (_) {
        // Fallback jika device/emulator tidak mendukung locking
      }
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Gagal inisialisasi sensor kamera: $e';
        });
      }
    }
  }

  Future<void> _flipCamera() async {
    if (_cameras.length < 2 || _isCapturing) return;
    final nextIndex = (_selectedCameraIndex + 1) % _cameras.length;
    _selectedCameraIndex = nextIndex;
    await _setupController(_cameras[nextIndex]);
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      final nextMode = _flashMode == FlashMode.off
          ? FlashMode.torch
          : FlashMode.off;
      await _controller!.setFlashMode(nextMode);
      if (mounted) {
        setState(() => _flashMode = nextMode);
      }
    } catch (_) {}
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized || _isCapturing) return;

    try {
      setState(() => _isCapturing = true);

      // Ambil foto dari kamera in-app
      final xFile = await _controller!.takePicture();

      if (mounted) {
        Navigator.of(context).pop(xFile.path);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil foto: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final themeColor = widget.isClockin ? const Color(0xFF10B981) : const Color(0xFFE11D48);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Live Camera Preview
          if (!_isInitializing && _controller != null && _controller!.value.isInitialized)
            Center(
              child: CameraPreview(_controller!),
            )
          else if (_errorMessage != null)
            _buildErrorView()
          else
            const Center(
              child: CircularProgressIndicator(color: Color(0xFFE11D48), strokeWidth: 3),
            ),

          // 2. Futuristic Face Guide Overlay (Biometric Hover Effect & Silhouette)
          if (!_isInitializing && _controller != null && _controller!.value.isInitialized)
            AnimatedBuilder(
              animation: Listenable.merge([_scanAnimation, _pulseAnimation]),
              builder: (context, _) {
                return _FaceBiometricOverlay(
                  scanProgress: _scanAnimation.value,
                  pulseOpacity: _pulseAnimation.value,
                  themeColor: themeColor,
                );
              },
            ),

          // 3. Top Navigation & Action Controls
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Close button
                    _buildGlassActionBtn(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),

                    // Instruction Pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: themeColor.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.face_retouching_natural_rounded, color: themeColor, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Posisikan Wajah',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Action buttons (Flash & Flip)
                    Row(
                      children: [
                        if (_cameras.length > 1) ...[
                          _buildGlassActionBtn(
                            icon: Icons.flip_camera_ios_rounded,
                            onTap: _flipCamera,
                          ),
                          const SizedBox(width: 8),
                        ],
                        _buildGlassActionBtn(
                          icon: _flashMode == FlashMode.torch
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          color: _flashMode == FlashMode.torch ? const Color(0xFFFBBF24) : Colors.white,
                          onTap: _toggleFlash,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Bottom Telemetry & Shutter Action
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Live Telemetry Card (Watermark Info)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8, height: 8,
                                    decoration: BoxDecoration(
                                      color: themeColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    widget.isClockin ? 'PRESENSI MASUK' : 'PRESENSI KELUAR',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: themeColor,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${DateFormat('HH:mm:ss').format(_currentTime)} WIB',
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          if (widget.address != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded, size: 14, color: Color(0xFF94A3B8)),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    widget.address!,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      color: const Color(0xFFE2E8F0),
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
                    const SizedBox(height: 18),

                    // Shutter Trigger (Centered)
                    Center(
                      child: GestureDetector(
                        onTap: _isCapturing ? null : _takePicture,
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _isCapturing
                                  ? Colors.grey
                                  : themeColor.withValues(alpha: 0.8),
                              width: 4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: themeColor.withValues(alpha: 0.4),
                                blurRadius: 18,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(5),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            child: _isCapturing
                                ? Center(
                                    child: SizedBox(
                                      width: 28, height: 28,
                                      child: CircularProgressIndicator(
                                        color: themeColor,
                                        strokeWidth: 3,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt_rounded,
                                    color: Color(0xFF0F172A),
                                    size: 32,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassActionBtn({
    required IconData icon,
    required VoidCallback onTap,
    Color color = Colors.white,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 0.9),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.videocam_off_rounded, size: 48, color: Color(0xFFEF4444)),
            ),
            const SizedBox(height: 16),
            Text(
              _isPermissionDenied ? 'Izin Kamera Diperlukan' : 'Tidak Dapat Mengakses Kamera',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Pastikan izin kamera telah diberikan.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF94A3B8),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            if (_isPermissionDenied) ...[
              ElevatedButton.icon(
                onPressed: () async {
                  await openAppSettings();
                  _initCamera();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.settings_outlined),
                label: const Text('Buka Pengaturan Izin'),
              ),
            ] else ...[
              ElevatedButton.icon(
                onPressed: _initCamera,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE11D48),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── CUSTOM BIOMETRIC FACE SCANNER & SILHOUETTE OVERLAY ────────────────────────
class _FaceBiometricOverlay extends StatelessWidget {
  const _FaceBiometricOverlay({
    required this.scanProgress,
    required this.pulseOpacity,
    required this.themeColor,
  });

  final double scanProgress;
  final double pulseOpacity;
  final Color themeColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // Dimensi oval panduan wajah
        final ovalW = w * 0.72;
        final ovalH = ovalW * 1.35;
        final ovalRect = Rect.fromCenter(
          center: Offset(w / 2, h * 0.42),
          width: ovalW,
          height: ovalH,
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            // 1. Dark vignette mask outside oval
            CustomPaint(
              painter: _FaceMaskPainter(
                viewportRect: ovalRect,
                themeColor: themeColor,
              ),
            ),

            // 2. Siluet Garis Wajah (Face & Head Silhouette Outline)
            CustomPaint(
              painter: _FaceSilhouettePainter(
                viewportRect: ovalRect,
                themeColor: themeColor,
                opacity: pulseOpacity,
              ),
            ),

            // 3. Animated Laser Bar scanning up & down
            Positioned(
              left: ovalRect.left + 12,
              right: w - ovalRect.right + 12,
              top: ovalRect.top + (ovalRect.height * scanProgress),
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      themeColor.withValues(alpha: 0.8),
                      Colors.white,
                      themeColor.withValues(alpha: 0.8),
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: themeColor.withValues(alpha: 0.8),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ),

            // 4. Futuristic corner brackets [   ]
            Positioned.fromRect(
              rect: ovalRect.inflate(12),
              child: CustomPaint(
                painter: _CornerBracketsPainter(themeColor: themeColor),
              ),
            ),
          ],
        );
      },
    );
  }
}

// Painter for dark mask with oval cutout
class _FaceMaskPainter extends CustomPainter {
  _FaceMaskPainter({required this.viewportRect, required this.themeColor});

  final Rect viewportRect;
  final Color themeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final ovalPath = Path()..addOval(viewportRect);

    // Combine: cut out the oval from dark background
    final maskPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      ovalPath,
    );

    final maskPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.58)
      ..style = PaintingStyle.fill;

    canvas.drawPath(maskPath, maskPaint);

    // Subtle neon outline around oval
    final borderPaint = Paint()
      ..color = themeColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawOval(viewportRect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _FaceMaskPainter oldDelegate) =>
      oldDelegate.viewportRect != viewportRect || oldDelegate.themeColor != themeColor;
}

// Painter for Siluet Garis Wajah (Face Outline & Head Silhouette)
class _FaceSilhouettePainter extends CustomPainter {
  _FaceSilhouettePainter({
    required this.viewportRect,
    required this.themeColor,
    required this.opacity,
  });

  final Rect viewportRect;
  final Color themeColor;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = viewportRect.center.dx;
    final top = viewportRect.top;
    final bottom = viewportRect.bottom;
    final w = viewportRect.width;
    final h = viewportRect.height;

    final paint = Paint()
      ..color = themeColor.withValues(alpha: 0.35 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // ── Siluet Garis Kepala dan Dagu (Face & Chin contour) ────────────
    final facePath = Path();

    // Mulai dari dahi kiri
    facePath.moveTo(cx - (w * 0.32), top + (h * 0.28));
    // Lengkungan kepala atas (Dahi/Ubun-ubun)
    facePath.cubicTo(
      cx - (w * 0.30), top + (h * 0.08),
      cx + (w * 0.30), top + (h * 0.08),
      cx + (w * 0.32), top + (h * 0.28),
    );
    // Pipi kanan
    facePath.cubicTo(
      cx + (w * 0.35), top + (h * 0.52),
      cx + (w * 0.26), top + (h * 0.72),
      cx + (w * 0.14), top + (h * 0.82),
    );
    // Dagu bawah
    facePath.cubicTo(
      cx + (w * 0.08), top + (h * 0.85),
      cx - (w * 0.08), top + (h * 0.85),
      cx - (w * 0.14), top + (h * 0.82),
    );
    // Pipi kiri kembali ke dahi
    facePath.cubicTo(
      cx - (w * 0.26), top + (h * 0.72),
      cx - (w * 0.35), top + (h * 0.52),
      cx - (w * 0.32), top + (h * 0.28),
    );

    canvas.drawPath(facePath, paint);
    canvas.drawPath(facePath, glowPaint);

    // ── Garis Bahu Kiri & Kanan (Shoulder arcs at bottom) ────────────
    final shoulderPath = Path();
    // Bahu kiri
    shoulderPath.moveTo(cx - (w * 0.44), bottom - 2);
    shoulderPath.quadraticBezierTo(
      cx - (w * 0.22), bottom - (h * 0.08),
      cx - (w * 0.10), bottom - (h * 0.05),
    );
    // Bahu kanan
    shoulderPath.moveTo(cx + (w * 0.44), bottom - 2);
    shoulderPath.quadraticBezierTo(
      cx + (w * 0.22), bottom - (h * 0.08),
      cx + (w * 0.10), bottom - (h * 0.05),
    );
    canvas.drawPath(shoulderPath, paint);

    // ── Panduan Garis Mata / Crosshairs (Eye Level Guides) ────────────
    final eyeY = top + (h * 0.42);
    const crossSize = 7.0;

    // Crosshair Mata Kiri
    final eyeLeftX = cx - (w * 0.16);
    canvas.drawLine(Offset(eyeLeftX - crossSize, eyeY), Offset(eyeLeftX + crossSize, eyeY), paint);
    canvas.drawLine(Offset(eyeLeftX, eyeY - crossSize), Offset(eyeLeftX, eyeY + crossSize), paint);

    // Crosshair Mata Kanan
    final eyeRightX = cx + (w * 0.16);
    canvas.drawLine(Offset(eyeRightX - crossSize, eyeY), Offset(eyeRightX + crossSize, eyeY), paint);
    canvas.drawLine(Offset(eyeRightX, eyeY - crossSize), Offset(eyeRightX, eyeY + crossSize), paint);

    // Garis Hidung / Sumbu Tengah Kecil
    final noseY = top + (h * 0.54);
    canvas.drawLine(Offset(cx - 5, noseY), Offset(cx + 5, noseY), paint);

    // Garis Mulut/Senyum Panduan
    final mouthY = top + (h * 0.68);
    final mouthPath = Path()
      ..moveTo(cx - (w * 0.10), mouthY)
      ..quadraticBezierTo(cx, mouthY + 4, cx + (w * 0.10), mouthY);
    canvas.drawPath(mouthPath, paint);
  }

  @override
  bool shouldRepaint(covariant _FaceSilhouettePainter oldDelegate) =>
      oldDelegate.viewportRect != viewportRect ||
      oldDelegate.themeColor != themeColor ||
      oldDelegate.opacity != opacity;
}

// Painter for glowing corner brackets around face guide
class _CornerBracketsPainter extends CustomPainter {
  _CornerBracketsPainter({required this.themeColor});

  final Color themeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = themeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    const cornerLength = 26.0;

    // Top Left
    canvas.drawLine(const Offset(0, 0), const Offset(cornerLength, 0), paint);
    canvas.drawLine(const Offset(0, 0), const Offset(0, cornerLength), paint);

    // Top Right
    canvas.drawLine(Offset(size.width, 0), Offset(size.width - cornerLength, 0), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, cornerLength), paint);

    // Bottom Left
    canvas.drawLine(Offset(0, size.height), Offset(cornerLength, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(0, size.height - cornerLength), paint);

    // Bottom Right
    canvas.drawLine(Offset(size.width, size.height), Offset(size.width - cornerLength, size.height), paint);
    canvas.drawLine(Offset(size.width, size.height), Offset(size.width, size.height - cornerLength), paint);
  }

  @override
  bool shouldRepaint(covariant _CornerBracketsPainter oldDelegate) =>
      oldDelegate.themeColor != themeColor;
}
