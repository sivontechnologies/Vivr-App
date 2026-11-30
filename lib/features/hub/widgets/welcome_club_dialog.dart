import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

class WelcomeClubCelebrationDialog extends StatefulWidget {
  final String tier; // 'club' | 'vip'
  final String planName;

  const WelcomeClubCelebrationDialog({
    super.key,
    required this.tier,
    required this.planName,
  });

  static Future<void> show(
    BuildContext context, {
    required String tier,
    required String planName,
  }) {
    HapticFeedback.heavyImpact();
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Welcome to Vivr',
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, __, ___) => WelcomeClubCelebrationDialog(
        tier: tier,
        planName: planName,
      ),
      transitionBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: curved, child: child),
        );
      },
    );
  }

  @override
  State<WelcomeClubCelebrationDialog> createState() =>
      _WelcomeClubCelebrationDialogState();
}

class _WelcomeClubCelebrationDialogState
    extends State<WelcomeClubCelebrationDialog>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _confettiCtrl;

  bool get _isVip => widget.tier == 'vip';

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _confettiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent =
        _isVip ? const Color(0xFFF43F5E) : AppColors.electricViolet;
    final secondary =
        _isVip ? const Color(0xFFF59E0B) : AppColors.roseGold;

    final perks = _isVip
        ? const [
            'Top-of-Queue VIP Spotlight unlocked',
            'Up to 15 Active Chats & Strict Interest Filter',
            'Direct HD Video Dates & Priority Vibe Alerts',
          ]
        : const [
            'Up to 8 Active Chats unlocked',
            'Unlimited 3-Min Blind Voice Calls & Rewinds',
            'Unblurred Sparks & Club Badge active',
          ];

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Animated floating sparkles behind the card
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confettiCtrl,
                  builder: (_, __) => CustomPaint(
                    painter: _SparkleConfettiPainter(
                      progress: _confettiCtrl.value,
                      primary: accent,
                      secondary: secondary,
                    ),
                  ),
                ),
              ),
            ),

            Container(
              width: MediaQuery.of(context).size.width * 0.88,
              constraints: const BoxConstraints(maxWidth: 380),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              decoration: BoxDecoration(
                color: AppColors.obsidianCard,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: accent.withValues(alpha: 0.6),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 36,
                    spreadRadius: 2,
                  ),
                ],
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    accent.withValues(alpha: 0.22),
                    AppColors.obsidianCard,
                    AppColors.obsidian,
                  ],
                  stops: const [0.0, 0.38, 1.0],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _pulseCtrl,
                    builder: (_, child) {
                      final scale = 1.0 + (_pulseCtrl.value * 0.08);
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [accent, secondary]),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.55),
                            blurRadius: 26,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isVip
                            ? Icons.workspace_premium_rounded
                            : Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _isVip ? 'VIP MEMBERSHIP ACTIVE' : 'CLUB MEMBERSHIP ACTIVE',
                      style: TextStyle(
                        color: secondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isVip
                        ? 'Welcome to Vivr VIP Club!'
                        : 'Welcome to Vivr Club!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your ${widget.planName} is now live. Every perk has been activated on your profile.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: Column(
                      children: perks
                          .map(
                            (p) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF22C55E),
                                    size: 17,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      p,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  VelvetGradientButton(
                    label: _isVip ? 'Enter VIP Spotlight' : 'Start Exploring',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SparkleConfettiPainter extends CustomPainter {
  final double progress;
  final Color primary;
  final Color secondary;

  const _SparkleConfettiPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 24; i++) {
      final seed = i * 1.37;
      final xFrac = ((math.sin(seed * 3.1) + 1) / 2);
      final yBase = ((i / 24.0) + progress) % 1.0;
      final x = size.width * xFrac + math.sin(progress * math.pi * 2 + seed) * 14;
      final y = size.height * yBase;
      final r = 2.2 + (i % 3) * 1.1;
      paint.color = (i.isEven ? primary : secondary)
          .withValues(alpha: 0.55 + 0.3 * math.sin(progress * math.pi * 2 + i));
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
