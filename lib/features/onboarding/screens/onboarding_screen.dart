import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/features/hub/screens/vivr_main_shell.dart';
import 'package:vivr/features/onboarding/widgets/step_identity_card.dart';
import 'package:vivr/features/onboarding/widgets/step_photos_card.dart';
import 'package:vivr/features/onboarding/widgets/step_selfie_card.dart';
import 'package:vivr/features/onboarding/widgets/step_vibe_note_card.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  int _step = 0; // 0..3 -> 25%, 50%, 75%, 100%
  bool _goingForward = true;
  final OnboardingDraft _draft = OnboardingDraft();
  late AnimationController _auraCtrl;

  @override
  void initState() {
    super.initState();
    _auraCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _auraCtrl.dispose();
    super.dispose();
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();
    if (_step < 3) {
      HapticFeedback.lightImpact();
      setState(() {
        _goingForward = true;
        _step++;
      });
    }
  }

  void _prevStep() {
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    if (_step > 0) {
      setState(() {
        _goingForward = false;
        _step--;
      });
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _enterTabsHub() async {
    await SessionService.saveUserDraft(_draft);
    // Sync profile & upload photos sequentially to Supabase before entering Home
    try {
      await ApiService.updateMyProfile(_draft);
      await SessionService.saveUserDraft(_draft);
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      VivrCurves.route(
        VivrMainShell(userDraft: _draft),
        duration: const Duration(milliseconds: 560),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_step + 1) / 4.0; // 0.25, 0.50, 0.75, 1.00

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle ambient Rose-Violet background breathing aura
          AnimatedBuilder(
            animation: _auraCtrl,
            builder: (_, __) => CustomPaint(
              painter: _OnboardingAuraPainter(t: _auraCtrl.value),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // ── Top 2px Glowing Rose-to-Violet Progress Line ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: Container(
                      height: 2,
                      width: double.infinity,
                      color: AppColors.glassBorder,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: LayoutBuilder(
                          builder: (_, constraints) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 440),
                              curve: VivrCurves.velvet,
                              height: 2,
                              width: constraints.maxWidth * progress,
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradientHorizontal,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.roseGold.withValues(alpha: 0.45),
                                    blurRadius: 8,
                                  ),
                                  BoxShadow(
                                    color: AppColors.electricViolet.withValues(alpha: 0.45),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // ── Top Header: Subtle Back Chevron + Skip Demo Option ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      VelvetPress(
                        onTap: _prevStep,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.glassFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: const Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.textPrimary,
                            size: 22,
                          ),
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Full-Screen Glass Card Step Host ──
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.glassSpotlight,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: AppColors.glassBorder, width: 1),
                      ),
                      child: AnimatedSwitcher(
                        duration: VivrCurves.cardTransition,
                        switchInCurve: VivrCurves.velvet,
                        switchOutCurve: Curves.easeOut,
                        transitionBuilder: (child, animation) {
                          final beginX = _goingForward ? 0.08 : -0.08;
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: Offset(beginX, 0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: _buildStepCard(),
                        ),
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

  Widget _buildStepCard() {
    switch (_step) {
      case 0:
        return StepIdentityCard(
          draft: _draft,
          onChanged: () {},
          onContinue: _nextStep,
        );
      case 1:
        return StepPhotosCard(
          draft: _draft,
          onChanged: () {},
          onContinue: _nextStep,
        );
      case 2:
        return StepVibeNoteCard(
          draft: _draft,
          onChanged: () {},
          onContinue: _nextStep,
        );
      case 3:
      default:
        return StepSelfieCard(
          draft: _draft,
          onVerifiedComplete: _enterTabsHub,
        );
    }
  }
}

class _OnboardingAuraPainter extends CustomPainter {
  final double t;
  _OnboardingAuraPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final scale = 0.92 + t * 0.08;

    _drawGlow(
      canvas,
      Offset(w * 0.85, h * 0.14),
      260 * scale,
      const Color(0x1DFF968A),
    );
    _drawGlow(
      canvas,
      Offset(w * 0.12, h * 0.82),
      300 * scale,
      const Color(0x1AC679E3),
    );
  }

  void _drawGlow(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(colors: [color, Colors.transparent])
          .createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_OnboardingAuraPainter old) => old.t != t;
}
