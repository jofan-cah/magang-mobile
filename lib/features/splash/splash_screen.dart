import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../core/api/magang_api.dart';
import '../../core/app_version.dart';
import '../auth/provider/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasNavigated = false;
  bool _showSkipButton = false;
  Timer? _skipTimer;
  Timer? _fallbackTimer;

  // Video asset paths to try (matching assets/videos and assets/vidio)
  static const _primaryVideoPath = 'assets/videos/splashscreen.mp4';
  static const _secondaryVideoPath = 'assets/vidio/splashscreen.mp4';

  @override
  void initState() {
    super.initState();
    // Set fullscreen immersive for cinematic splash video
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    _initVideo();

    // Show skip button after 1.5s
    _skipTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() => _showSkipButton = true);
      }
    });

    // Fallback safety: If video takes longer than 11s or fails silently, navigate automatically
    _fallbackTimer = Timer(const Duration(seconds: 11), () {
      _proceed();
    });
  }

  Future<void> _initVideo() async {
    try {
      var controller = VideoPlayerController.asset(_primaryVideoPath);
      try {
        await controller.initialize();
      } catch (_) {
        // Try fallback path if primary failed
        controller = VideoPlayerController.asset(_secondaryVideoPath);
        await controller.initialize();
      }

      if (!mounted) {
        controller.dispose();
        return;
      }

      _controller = controller;
      _controller!.setLooping(false);
      _controller!.addListener(_onVideoProgress);

      setState(() {
        _isInitialized = true;
      });

      await _controller!.play();
    } catch (e) {
      // If video playback is unavailable or fails, fallback to clean logo and proceed after delay
      if (mounted) {
        Timer(const Duration(milliseconds: 1500), _proceed);
      }
    }
  }

  void _onVideoProgress() {
    if (_controller == null || _hasNavigated) return;

    final val = _controller!.value;
    if (val.isInitialized && val.position >= val.duration && val.duration > Duration.zero) {
      _proceed();
    }
  }

  Future<void> _proceed() async {
    if (_hasNavigated) return;
    _hasNavigated = true;

    _skipTimer?.cancel();
    _fallbackTimer?.cancel();

    if (_controller != null) {
      _controller!.removeListener(_onVideoProgress);
      _controller!.pause();
    }

    if (!mounted) return;

    // Cek versi aplikasi & aturan paksa update sebelum masuk
    final blocked = await _checkAppVersion();
    if (blocked || !mounted) return;

    // Trigger auth verification which will route to /home or /login via GoRouter
    ref.read(authProvider.notifier).checkAuth();
  }

  Future<bool> _checkAppVersion() async {
    try {
      final resp = await ref.read(magangApiProvider).getAppVersion();
      final data = resp['data'] as Map<String, dynamic>?;
      if (data == null || !mounted) return false;

      final minVersion    = (data['mobile_min_version'] as String?)?.trim() ?? AppVersion.version;
      final minBuild      = int.tryParse('${data['mobile_min_build'] ?? AppVersion.buildNumber}') ?? AppVersion.buildNumber;
      final latestVersion = (data['mobile_latest_version'] as String?)?.trim() ?? minVersion;
      final forceUpdate   = data['mobile_force_update'] == true;
      final playStoreUrl  = (data['mobile_playstore_url'] as String?)?.trim() ?? '';
      final appStoreUrl   = (data['mobile_appstore_url'] as String?)?.trim() ?? '';
      final notes         = (data['mobile_update_notes'] as String?)?.trim() ?? '';

      if (!AppVersion.isOutdated(minVersion: minVersion, minBuild: minBuild)) {
        return false;
      }

      final storeUrl = Platform.isIOS
          ? (appStoreUrl.isNotEmpty ? appStoreUrl : playStoreUrl)
          : (playStoreUrl.isNotEmpty ? playStoreUrl : appStoreUrl);

      final storeLabel = Platform.isIOS ? 'App Store' : 'Play Store';

      await showDialog<void>(
        context: context,
        barrierDismissible: !forceUpdate,
        builder: (ctx) => PopScope(
          canPop: !forceUpdate,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.system_update_rounded, color: Color(0xFFDC2626), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    forceUpdate ? 'Pembaruan Wajib' : 'Pembaruan Tersedia',
                    style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  forceUpdate
                      ? 'Versi aplikasi kamu (${AppVersion.display}) sudah tidak didukung. Silakan perbarui ke versi $latestVersion (+$minBuild) di $storeLabel untuk melanjutkan.'
                      : 'Versi terbaru ($latestVersion+$minBuild) sudah tersedia di $storeLabel. Perbarui sekarang untuk fitur dan perbaikan terbaru.',
                  style: GoogleFonts.plusJakartaSans(fontSize: 13, height: 1.5, color: const Color(0xFF475569)),
                ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      notes,
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, height: 1.45, color: const Color(0xFF334155)),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              if (!forceUpdate)
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Nanti Saja',
                    style: GoogleFonts.plusJakartaSans(color: const Color(0xFF64748B), fontWeight: FontWeight.w600),
                  ),
                ),
              FilledButton.icon(
                onPressed: () async {
                  if (storeUrl.isNotEmpty) {
                    final uri = Uri.tryParse(storeUrl);
                    if (uri != null) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: Text('Update di $storeLabel'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );

      // Jika force update aktif, jangan lanjut ke halaman aplikasi
      return forceUpdate;
    } catch (_) {
      // Jika offline / gagal cek versi, tetap izinkan lanjut agar aplikasi tidak macet
      return false;
    }
  }

  @override
  void dispose() {
    _skipTimer?.cancel();
    _fallbackTimer?.cancel();
    _controller?.removeListener(_onVideoProgress);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Video Player Background
            if (_isInitialized && _controller != null)
              Center(
                child: SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _controller!.value.size.width,
                      height: _controller!.value.size.height,
                      child: VideoPlayer(_controller!),
                    ),
                  ),
                ),
              )
            else
              // Sleek Dark Loading Fallback while initializing
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.1),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stack) => const Icon(
                          Icons.school_rounded,
                          size: 38,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Magenta',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),

            // Tap anywhere to skip gesture
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (_showSkipButton) {
                    _proceed();
                  }
                },
              ),
            ),

            // Subtle Frosted Glass "Lewati" Button at Top Right
            if (_showSkipButton)
              Positioned(
                top: MediaQuery.of(context).padding.top + 12,
                right: 16,
                child: SafeArea(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _proceed,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Lewati',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.95),
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ],
                        ),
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
}
