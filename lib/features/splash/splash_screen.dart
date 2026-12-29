import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import '../../core/app_update_guard.dart';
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
    final blocked = await AppUpdateGuard.checkAndShow(context, ref);
    if (blocked || !mounted) return;

    // Trigger auth verification which will route to /home or /login via GoRouter
    ref.read(authProvider.notifier).checkAuth();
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
