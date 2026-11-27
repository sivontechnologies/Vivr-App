import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

enum _SelfiePhase { initializing, ready, scanning, verified, error }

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
  _SelfiePhase _phase = _SelfiePhase.initializing;
  String _statusText = 'Starting front camera...';
  String? _cameraError;

  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  late final FaceDetector _faceDetector;
  bool _isDetecting = false;
  bool _eyesWereOpen = false;
  bool _blinkDetected = false;

  // 4-direction alignment flags (Top, Bottom, Left, Right)
  bool _topOk = false;
  bool _bottomOk = false;
  bool _leftOk = false;
  bool _rightOk = false;
  bool _sizeOk = false;

  bool get _allFourAligned =>
      _topOk && _bottomOk && _leftOk && _rightOk && _sizeOk;

  late AnimationController _ambientCtrl;
  late AnimationController _verifyCtrl;
  late Animation<double> _verifyFade;
  Timer? _completeTimer;

  @override
  void initState() {
    super.initState();
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        enableLandmarks: false,
        enableClassification: true,
      ),
    );

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _verifyCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _verifyFade = CurvedAnimation(parent: _verifyCtrl, curve: VivrCurves.velvet);

    _initFrontCamera();
  }

  Future<void> _initFrontCamera() async {
    setState(() {
      _phase = _SelfiePhase.initializing;
      _cameraError = null;
      _statusText = 'Starting front camera...';
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _phase = _SelfiePhase.error;
          _cameraError = 'No camera detected on this device.';
          _statusText = 'Camera unavailable';
        });
        return;
      }

      _frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final ctrl = CameraController(
        _frontCamera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      _cameraController = ctrl;
      await ctrl.initialize();
      if (!mounted) return;

      setState(() {
        _phase = _SelfiePhase.ready;
        _statusText = 'Center your face inside the frame';
      });

      await ctrl.startImageStream(_processCameraImage);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _SelfiePhase.error;
        _cameraError = 'Please allow camera access to verify your selfie.';
        _statusText = 'Camera permission needed';
      });
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    final cam = _frontCamera;
    if (cam == null) return null;

    final rotation = InputImageRotationValue.fromRawValue(cam.sensorOrientation) ??
        InputImageRotation.rotation270deg;
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isDetecting ||
        _phase == _SelfiePhase.verified ||
        _phase == _SelfiePhase.scanning) {
      return;
    }
    _isDetecting = true;

    try {
      final inputImage = _toInputImage(image);
      if (inputImage == null) {
        _isDetecting = false;
        return;
      }

      final faces = await _faceDetector.processImage(inputImage);
      if (!mounted || _phase == _SelfiePhase.verified) {
        _isDetecting = false;
        return;
      }

      if (faces.isEmpty) {
        _eyesWereOpen = false;
        _blinkDetected = false;
        setState(() {
          _topOk = false;
          _bottomOk = false;
          _leftOk = false;
          _rightOk = false;
          _sizeOk = false;
          _statusText = 'Position your face inside the circle';
        });
        _isDetecting = false;
        return;
      }

      final face = faces.first;
      final cam = _frontCamera!;
      final rotated =
          cam.sensorOrientation == 90 || cam.sensorOrientation == 270;
      final frameW = (rotated ? image.height : image.width).toDouble();
      final frameH = (rotated ? image.width : image.height).toDouble();

      final box = face.boundingBox;
      final left = box.left / frameW;
      final right = box.right / frameW;
      final top = box.top / frameH;
      final bottom = box.bottom / frameH;
      final cx = (left + right) / 2.0;
      final cy = (top + bottom) / 2.0;
      final wRatio = (right - left).abs();

      // 4-direction bounds + centered check + forward pose
      final topOk = top >= 0.05 && cy >= 0.28;
      final bottomOk = bottom <= 0.95 && cy <= 0.72;
      final leftOk = left >= 0.06 && cx >= 0.28;
      final rightOk = right <= 0.94 && cx <= 0.72;
      final sizeOk = wRatio >= 0.20 && wRatio <= 0.80;
      final yawOk = (face.headEulerAngleY ?? 0).abs() <= 22;

      final allOk =
          topOk && bottomOk && leftOk && rightOk && sizeOk && yawOk;

      // Eye blink liveness check once face is aligned
      if (allOk && !_blinkDetected) {
        final leftOpen = face.leftEyeOpenProbability;
        final rightOpen = face.rightEyeOpenProbability;
        if (leftOpen != null && rightOpen != null) {
          if (leftOpen > 0.60 && rightOpen > 0.60) {
            _eyesWereOpen = true;
          } else if (_eyesWereOpen && (leftOpen < 0.30 || rightOpen < 0.30)) {
            _blinkDetected = true;
          }
        }
      }

      String hint;
      if (!sizeOk) {
        hint = wRatio < 0.20 ? 'Move a little closer' : 'Move slightly back';
      } else if (!topOk) {
        hint = 'Move slightly down';
      } else if (!bottomOk) {
        hint = 'Move slightly up';
      } else if (!leftOk || !rightOk) {
        hint = 'Center your face horizontally';
      } else if (!yawOk) {
        hint = 'Look straight at the camera';
      } else if (!_blinkDetected) {
        hint = '4 sides green • Now blink your eyes once';
      } else {
        hint = 'Blink detected • Verifying...';
      }

      setState(() {
        _topOk = topOk;
        _bottomOk = bottomOk;
        _leftOk = leftOk;
        _rightOk = rightOk;
        _sizeOk = sizeOk;
        _statusText = hint;
      });

      if (allOk && _blinkDetected) {
        await _completeVerification();
      }
    } catch (_) {
      // Ignore single-frame detection errors
    } finally {
      _isDetecting = false;
    }
  }

  Future<void> _completeVerification() async {
    if (_phase == _SelfiePhase.verified || _phase == _SelfiePhase.scanning) {
      return;
    }
    setState(() {
      _phase = _SelfiePhase.scanning;
      _statusText = 'Verifying live presence...';
    });

    try {
      await _cameraController?.stopImageStream();
    } catch (_) {}

    if (!mounted) return;
    widget.draft.selfieVerified = true;
    setState(() {
      _phase = _SelfiePhase.verified;
      _statusText = 'Identity locked • Entering Vivr';
    });
    _verifyCtrl.forward();

    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 95), () {
      if (mounted) HapticFeedback.lightImpact();
    });

    _completeTimer = Timer(const Duration(milliseconds: 1050), () {
      if (mounted) widget.onVerifiedComplete();
    });
  }

  @override
  void dispose() {
    _completeTimer?.cancel();
    _cameraController?.dispose();
    _faceDetector.close();
    _ambientCtrl.dispose();
    _verifyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isVerified = _phase == _SelfiePhase.verified;
    final camCtrl = _cameraController;
    final camReady = camCtrl != null && camCtrl.value.isInitialized;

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
            'Center your face from all 4 sides until the ring turns green.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),

          const Spacer(),

          // ── Centerpiece: Live Front-Camera Oval with 4-Direction Green Guides ──
          Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_ambientCtrl, _verifyCtrl]),
              builder: (context, _) {
                final greenGlow = isVerified || _allFourAligned;
                return Container(
                  width: 248,
                  height: 304,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(124),
                    boxShadow: [
                      BoxShadow(
                        color: greenGlow
                            ? const Color(0xFF34D399).withValues(alpha: 0.34)
                            : AppColors.electricViolet.withValues(
                                alpha: 0.14 + _ambientCtrl.value * 0.10,
                              ),
                        blurRadius: greenGlow ? 36 : 28,
                        spreadRadius: greenGlow ? 3 : 1,
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: _FourDirectionRingPainter(
                      isVerified: isVerified,
                      topOk: _topOk,
                      bottomOk: _bottomOk,
                      leftOk: _leftOk,
                      rightOk: _rightOk,
                      pulse: _ambientCtrl.value,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(117),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (camReady)
                              FittedBox(
                                fit: BoxFit.cover,
                                child: SizedBox(
                                  width: camCtrl.value.previewSize?.height ?? 240,
                                  height: camCtrl.value.previewSize?.width ?? 300,
                                  child: CameraPreview(camCtrl),
                                ),
                              )
                            else
                              Container(
                                color: AppColors.obsidianCard,
                                alignment: Alignment.center,
                                child: _phase == _SelfiePhase.error
                                    ? Padding(
                                        padding: const EdgeInsets.all(20),
                                        child: Text(
                                          _cameraError ?? 'Camera unavailable',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      )
                                    : const CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.roseGold,
                                      ),
                              ),

                            // Precision Face Reticle
                            if (!isVerified && camReady)
                              CustomPaint(
                                painter: _PrecisionFaceReticlePainter(
                                  color: _allFourAligned
                                      ? const Color(0xFF4ADE80)
                                      : Colors.white,
                                  opacity: _allFourAligned ? 0.85 : 0.35,
                                ),
                              ),

                            // Verified state overlay
                            if (isVerified)
                              FadeTransition(
                                opacity: _verifyFade,
                                child: Container(
                                  color: const Color(0xCC0B0B0F),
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
                                                  .withValues(alpha: 0.85),
                                              width: 1.8,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFF34D399)
                                                    .withValues(alpha: 0.4),
                                                blurRadius: 20,
                                              ),
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            color: Color(0xFF4ADE80),
                                            size: 34,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        const Text(
                                          'Selfie Verified',
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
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

          const SizedBox(height: 18),

          // 4-Direction + Blink Status Chips
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                _DirChip(label: 'Top', ok: isVerified || _topOk),
                _DirChip(label: 'Bottom', ok: isVerified || _bottomOk),
                _DirChip(label: 'Left', ok: isVerified || _leftOk),
                _DirChip(label: 'Right', ok: isVerified || _rightOk),
                _DirChip(label: 'Blink', ok: isVerified || _blinkDetected),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Live instruction text
          Center(
            child: Text(
              _statusText,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isVerified || _allFourAligned
                    ? const Color(0xFF4ADE80)
                    : AppColors.textSecondary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const Spacer(),

          if (_phase == _SelfiePhase.error)
            Center(
              child: VelvetPress(
                onTap: _initFrontCamera,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradientHorizontal,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Text(
                    'Retry Camera',
                    style: TextStyle(
                      color: AppColors.obsidian,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            )
          else
            const SizedBox(height: 44),
        ],
      ),
    );
  }
}

class _DirChip extends StatelessWidget {
  final String label;
  final bool ok;
  const _DirChip({required this.label, required this.ok});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ok
            ? const Color(0xFF13221D)
            : AppColors.glassFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ok
              ? const Color(0xFF4ADE80)
              : AppColors.glassBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 12,
            color: ok ? const Color(0xFF4ADE80) : AppColors.textMuted,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: ok ? const Color(0xFF4ADE80) : AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints 4 directional segments (Top, Right, Bottom, Left) around the oval.
/// Each side turns green (#4ADE80) as soon as the face is aligned on that side.
class _FourDirectionRingPainter extends CustomPainter {
  final bool isVerified;
  final bool topOk;
  final bool bottomOk;
  final bool leftOk;
  final bool rightOk;
  final double pulse;

  _FourDirectionRingPainter({
    required this.isVerified,
    required this.topOk,
    required this.bottomOk,
    required this.leftOk,
    required this.rightOk,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(124));

    // Base subtle ring
    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = Colors.white.withValues(alpha: 0.14 + pulse * 0.08);
    canvas.drawRRect(rrect, basePaint);

    const green = Color(0xFF4ADE80);
    const pending = AppColors.roseGold;

    void drawSide(bool ok, double startAngle, double sweepAngle) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ok ? 4.5 : 3.0
        ..strokeCap = StrokeCap.round
        ..color = (isVerified || ok)
            ? green
            : pending.withValues(alpha: 0.35 + pulse * 0.15);
      canvas.drawArc(
        rect.deflate(2),
        startAngle,
        sweepAngle,
        false,
        p,
      );
    }

    // Top (-135° to -45°), Right (-45° to +45°), Bottom (45° to 135°), Left (135° to 225°)
    const deg = 3.14159265 / 180.0;
    drawSide(topOk, -130 * deg, 80 * deg);
    drawSide(rightOk, -40 * deg, 80 * deg);
    drawSide(bottomOk, 50 * deg, 80 * deg);
    drawSide(leftOk, 140 * deg, 80 * deg);
  }

  @override
  bool shouldRepaint(covariant _FourDirectionRingPainter old) =>
      old.isVerified != isVerified ||
      old.topOk != topOk ||
      old.bottomOk != bottomOk ||
      old.leftOk != leftOk ||
      old.rightOk != rightOk ||
      old.pulse != pulse;
}

class _PrecisionFaceReticlePainter extends CustomPainter {
  final Color color;
  final double opacity;
  _PrecisionFaceReticlePainter({required this.color, required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final oval = Rect.fromCenter(
      center: Offset(cx, cy - 6),
      width: size.width * 0.62,
      height: size.height * 0.56,
    );
    canvas.drawOval(oval, paint);
  }

  @override
  bool shouldRepaint(covariant _PrecisionFaceReticlePainter old) =>
      old.opacity != opacity || old.color != color;
}
