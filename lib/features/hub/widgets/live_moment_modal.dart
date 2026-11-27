import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';

/// Screen 7 Part B: "Dual-Camera Real-Time Moment" Capture Modal (Unfiltered Check).
class LiveMomentModal extends StatefulWidget {
  const LiveMomentModal({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.lightImpact();
    return Navigator.of(context).push(
      VivrCurves.route(const LiveMomentModal()),
    );
  }

  @override
  State<LiveMomentModal> createState() => _LiveMomentModalState();
}

class _LiveMomentModalState extends State<LiveMomentModal>
    with SingleTickerProviderStateMixin {
  int _secondsLeft = 102; // 01:42
  bool _momentLocked = false;
  Timer? _timer;

  late AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  String get _clock {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s left';
  }

  void _captureMoment() {
    if (_momentLocked || _secondsLeft == 0) return;
    HapticFeedback.heavyImpact();
    setState(() => _momentLocked = true);
    final rearPhoto = VivrMockData.sampleGalleryPhotos[2];
    final frontPhoto = VivrMockData.sampleGalleryPhotos[0];
    ApiService.postLiveMoment(frontPhoto, rearPhoto);
  }

  @override
  Widget build(BuildContext context) {
    final rearPhoto = VivrMockData.sampleGalleryPhotos[2]; // rooftop / scene
    final frontPhoto = VivrMockData.sampleGalleryPhotos[0]; // selfie portrait
    final expired = _secondsLeft == 0;

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            children: [
              // ── Top Bar: Live Moment label + countdown + close (×) ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _momentLocked
                              ? AppColors.success
                              : AppColors.roseGold,
                          boxShadow: [
                            BoxShadow(
                              color: (_momentLocked
                                      ? AppColors.success
                                      : AppColors.roseGold)
                                  .withValues(alpha: 0.65),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Live Moment',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      GradientBorderContainer(
                        borderRadius: 18,
                        strokeWidth: 1,
                        fillColor: AppColors.obsidianCard,
                        gradient: LinearGradient(colors: [
                          AppColors.roseGold.withValues(alpha: 0.6),
                          AppColors.electricViolet.withValues(alpha: 0.6),
                        ]),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        child: Text(
                          _clock,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      VelvetPress(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.glassFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: const Icon(Icons.close_rounded,
                              color: AppColors.textPrimary, size: 19),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Split / PiP Dual-Camera Frame ──
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Main Frame: Mock rear / scene view
                      VivrPhoto(
                        rearPhoto,
                        fit: BoxFit.cover,
                      ),
                      // Soft dark scrim & editorial vignette
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.25),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.55),
                            ],
                            stops: const [0.0, 0.4, 1.0],
                          ),
                        ),
                      ),

                      // Tag on rear camera
                      Positioned(
                        left: 18,
                        top: 18,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0x99111117),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: const Text(
                            'REAR SCENE',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ),

                      // Corner Frame (108×144px, 16px radius, subtle glass border): Front camera selfie
                      Positioned(
                        right: 18,
                        top: 18,
                        child: Container(
                          width: 108,
                          height: 144,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                VivrPhoto(
                                  frontPhoto,
                                  fit: BoxFit.cover,
                                ),
                                Positioned(
                                  left: 6,
                                  bottom: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xAA111117),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'SELFIE',
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Unfiltered Real-Time Badge at bottom of preview
                      Positioned(
                        left: 18,
                        bottom: 18,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xAA111117),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.glassBorder),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.camera_rounded,
                                      color: AppColors.roseGold, size: 13),
                                  SizedBox(width: 6),
                                  Text(
                                    'Unfiltered Real-Time Check',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Locked overlay banner if captured
                      if (_momentLocked)
                        Container(
                          color: const Color(0xCC0B0B0F),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.success.withValues(alpha: 0.18),
                                  border: Border.all(
                                      color: AppColors.success, width: 1.5),
                                ),
                                child: const Icon(Icons.check_rounded,
                                    color: AppColors.success, size: 30),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Moment Locked',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Your real dual-camera energy is verified for 24h.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Bottom Action: Capture Button / Done ──
              if (!_momentLocked)
                VelvetGradientButton(
                  label: expired ? 'Window Closed' : 'Capture Moment',
                  icon: Icons.camera_alt_rounded,
                  enabled: !expired,
                  height: 56,
                  onTap: _captureMoment,
                )
              else
                VelvetPress(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    height: 56,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.obsidianCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.45),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline_rounded,
                            color: AppColors.success, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Return to Vibe Feed',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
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
}
