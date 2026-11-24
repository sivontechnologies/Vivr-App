import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

enum _SelfiePhase { ready, scanning, verified }

class StepSelfieCard extends StatefulWidget {
  final OnboardingDraft draft;
  final VoidCallback onVerifiedComplete;

  const StepSelfieCard({
    super.key,
    required this.draft,
    required this.onVerifiedComplete,
  });

  @override
  State<StepSelfieCard> createState() => _StepSelfieCardState();
}

class _StepSelfieCardState extends State<StepSelfieCard>
    with TickerProviderStateMixin {
  _SelfiePhase _phase = _SelfiePhase.ready;

  late AnimationController _scanCtrl;
  late Animation<double> _scanPos;

  late AnimationController _ambientCtrl;
  late AnimationController _verifyCtrl;
  late Animation<double> _verifyFade;

  Timer? _completeTimer;

  @override
  void initState() {
    super.initState();

    // 1.2s smooth laser-light shimmer sweep (Apple FaceID weighted feel)
    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scanPos = CurvedAnimation(parent: _scanCtrl, curve: VivrCurves.velvet);

    // Subtle idle ambient shimmer on ring
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _verifyCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _verifyFade = CurvedAnimation(parent: _verifyCtrl, curve: VivrCurves.velvet);
  }

  @override
  void dispose() {
    _completeTimer?.cancel();
    _scanCtrl.dispose();
    _ambientCtrl.dispose();
    _verifyCtrl.dispose();
    super.dispose();
  }

  Future<void> _startSelfieScan() async {
    if (_phase != _SelfiePhase.ready) return;

    HapticFeedback.lightImpact();
    setState(() => _phase = _SelfiePhase.scanning);
    await _scanCtrl.forward(from: 0.0);

    if (!mounted) return;

    // Ring locks into emerald-gold/violet glow & crisp minimal checkmark fades in
    widget.draft.selfieVerified = true;
    setState(() => _phase = _SelfiePhase.verified);
    _verifyCtrl.forward();

    // Soft double-tap haptic
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 95), () {
      if (mounted) HapticFeedback.lightImpact();
    });

    _completeTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) widget.onVerifiedComplete();
    });
  }

  @override
  Widget build(BuildContext context) {
    final previewPhoto = widget.draft.photos.firstWhere(
      (p) => p != null,
      orElse: () => VivrMockData.sampleGalleryPhotos.first,
    )!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'STEP 04 • TRUST SIGNATURE',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'One quick live\nselfie.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.3,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Keeps Vivr 100% real. Never posted on your profile.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.45,
            ),
          ),

          const Spacer(),

          // ── Centerpiece: Sleek Squircle/Oval Viewfinder with Gradient Ring ──
          Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_ambientCtrl, _scanCtrl, _verifyCtrl]),
              builder: (context, _) {
                final isVerified = _phase == _SelfiePhase.verified;
                final isScanning = _phase == _SelfiePhase.scanning;

                return Container(
                  width: 248,
                  height: 304,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(124),
                    boxShadow: [
                      BoxShadow(
                        color: isVerified
                            ? const Color(0xFF34D399).withValues(alpha: 0.28)
                            : AppColors.electricViolet.withValues(
                                alpha: 0.14 + _ambientCtrl.value * 0.10,
                              ),
                        blurRadius: isVerified ? 36 : 28,
                        spreadRadius: isVerified ? 3 : 1,
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: _ViewfinderRingPainter(
                      isVerified: isVerified,
                      pulse: _ambientCtrl.value,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(118),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Simulated live front-camera dark mirror portrait
                            ImageFiltered(
                              imageFilter: ImageFilter.blur(
                                sigmaX: _phase == _SelfiePhase.ready ? 6 : 2,
                                sigmaY: _phase == _SelfiePhase.ready ? 6 : 2,
                              ),
                              child: ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  Colors.black.withValues(
                                    alpha: _phase == _SelfiePhase.ready ? 0.55 : 0.32,
                                  ),
                                  BlendMode.darken,
                                ),
                                child: Image.asset(previewPhoto, fit: BoxFit.cover),
                              ),
                            ),

                            // Subtle FaceID-style precision framing guide
                            if (!isVerified)
                              CustomPaint(
                                painter: _PrecisionFaceReticlePainter(
                                  opacity: isScanning ? 0.55 : 0.28,
                                ),
                              ),

                            // 1.2s top-to-bottom subtle laser-light shimmer sweep
                            if (isScanning)
                              Positioned.fill(
                                child: _LaserSweepOverlay(progress: _scanPos.value),
                              ),

                            // Verified state overlay: crisp minimal checkmark + label
                            if (isVerified)
                              FadeTransition(
                                opacity: _verifyFade,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      colors: [
                                        const Color(0xFF0B0B0F).withValues(alpha: 0.55),
                                        const Color(0xFF0B0B0F).withValues(alpha: 0.80),
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 64,
                                          height: 64,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: const Color(0xFF13221D),
                                            border: Border.all(
                                              color: const Color(0xFF34D399)
                                                  .withValues(alpha: 0.75),
                                              width: 1.5,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFF34D399)
                                                    .withValues(alpha: 0.35),
                                                blurRadius: 20,
                                              ),
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            color: Color(0xFF4ADE80),
                                            size: 32,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        const Text(
                                          'Verified',
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.3,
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
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 22),

          // Status subtitle
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: Text(
                _phase == _SelfiePhase.ready
                    ? 'Center your face in soft light'
                    : _phase == _SelfiePhase.scanning
                        ? 'Verifying live presence...'
                        : 'Identity locked • Entering Vivr',
                key: ValueKey(_phase),
                style: TextStyle(
                  color: _phase == _SelfiePhase.verified
                      ? const Color(0xFF4ADE80)
                      : AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

          const Spacer(),

          // Capture CTA / Ring Button
          if (_phase == _SelfiePhase.ready)
            Center(
              child: VelvetPress(
                onTap: _startSelfieScan,
                child: Column(
                  children: [
                    Container(
                      width: 74,
                      height: 74,
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.primaryGradient,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.obsidian,
                          border: Border.all(
                            color: AppColors.obsidian,
                            width: 3,
                          ),
                        ),
                        padding: const EdgeInsets.all(5),
                        child: Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.primaryGradient,
                          ),
                          child: const Icon(
                            Icons.camera_alt_outlined,
                            color: AppColors.obsidian,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Verify Live Selfie',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _ViewfinderRingPainter extends CustomPainter {
  final bool isVerified;
  final double pulse;

  _ViewfinderRingPainter({required this.isVerified, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(1.5),
      const Radius.circular(122),
    );

    final gradient = isVerified
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF4ADE80),
              Color(0xFFEAB308), // subtle emerald-gold shimmer
              Color(0xFFC679E3),
            ],
          )
        : LinearGradient(
            begin: Alignment(-0.8 + pulse * 0.4, -1.0),
            end: Alignment(0.8 - pulse * 0.4, 1.0),
            colors: const [
              AppColors.roseGold,
              AppColors.accentMid,
              AppColors.electricViolet,
            ],
          );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..strokeWidth = isVerified ? 2.6 : 2.0
      ..style = PaintingStyle.stroke;

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_ViewfinderRingPainter old) =>
      old.isVerified != isVerified || old.pulse != pulse;
}

class _PrecisionFaceReticlePainter extends CustomPainter {
  final double opacity;
  _PrecisionFaceReticlePainter({required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    // Minimal corner brackets inside viewfinder (Apple FaceID inspired)
    final cx = size.width / 2;
    final cy = size.height / 2;
    const w = 128.0;
    const h = 166.0;
    const len = 18.0;

    final left = cx - w / 2;
    final right = cx + w / 2;
    final top = cy - h / 2;
    final bottom = cy + h / 2;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + len)
        ..lineTo(left, top)
        ..lineTo(left + len, top),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(right - len, top)
        ..lineTo(right, top)
        ..lineTo(right, top + len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - len)
        ..lineTo(left, bottom)
        ..lineTo(left + len, bottom),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(right - len, bottom)
        ..lineTo(right, bottom)
        ..lineTo(right, bottom - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(_PrecisionFaceReticlePainter old) => old.opacity != opacity;
}

class _LaserSweepOverlay extends StatelessWidget {
  final double progress;
  const _LaserSweepOverlay({required this.progress});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final y = constraints.maxHeight * progress;
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: (y - 36).clamp(0.0, constraints.maxHeight),
              height: 36,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.roseGold.withValues(alpha: 0.12),
                      AppColors.electricViolet.withValues(alpha: 0.28),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: y.clamp(0.0, constraints.maxHeight - 2),
              height: 2,
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradientHorizontal,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.roseGold.withValues(alpha: 0.7),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                    BoxShadow(
                      color: AppColors.electricViolet.withValues(alpha: 0.7),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
