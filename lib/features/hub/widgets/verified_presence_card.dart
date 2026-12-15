import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';

class VerifiedPresenceCard extends StatefulWidget {
  final VerifiedProfile profile;
  final VoidCallback onPass;
  final VoidCallback onVibe;
  final VoidCallback onVideoInvite;

  const VerifiedPresenceCard({
    super.key,
    required this.profile,
    required this.onPass,
    required this.onVibe,
    required this.onVideoInvite,
  });

  @override
  State<VerifiedPresenceCard> createState() => _VerifiedPresenceCardState();
}

class _VerifiedPresenceCardState extends State<VerifiedPresenceCard>
    with TickerProviderStateMixin {
  int _photoIndex = 0;
  bool _vibeSent = false;
  bool _isExiting = false;
  double _exitDir = -1.0; // -1 = Pass/Swap left, +1 = Vibe glide right

  double _dragX = 0.0;
  double _snapStart = 0.0;

  late AnimationController _exitCtrl;
  late Animation<double> _exitAnim;

  late AnimationController _snapCtrl;
  late Animation<double> _snapAnim;

  @override
  void initState() {
    super.initState();
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _exitAnim = CurvedAnimation(parent: _exitCtrl, curve: VivrCurves.velvet);

    _snapCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _snapAnim = CurvedAnimation(parent: _snapCtrl, curve: VivrCurves.velvet)
      ..addListener(() {
        setState(() {
          _dragX = _snapStart * (1.0 - _snapAnim.value);
        });
      });
  }

  @override
  void didUpdateWidget(covariant VerifiedPresenceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.id != widget.profile.id) {
      _photoIndex = 0;
      _vibeSent = false;
      _isExiting = false;
      _dragX = 0.0;
      _exitCtrl.reset();
      _snapCtrl.reset();
    }
  }

  @override
  void dispose() {
    _exitCtrl.dispose();
    _snapCtrl.dispose();
    super.dispose();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (_isExiting || _vibeSent) return;
    if (_snapCtrl.isAnimating) _snapCtrl.stop();
    setState(() {
      _dragX += details.delta.dx;
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_isExiting || _vibeSent) return;
    final velocity = details.primaryVelocity ?? 0.0;

    if (_dragX < -85 || velocity < -580) {
      // Swipe Left -> Swap / Next Profile
      _triggerPass();
    } else if (_dragX > 85 || velocity > 580) {
      // Swipe Right -> Send Vibe
      _triggerVibe();
    } else {
      // Smoothly glide back to center
      _snapStart = _dragX;
      _snapCtrl.forward(from: 0.0);
    }
  }

  void _onHorizontalDragCancel() {
    if (_isExiting || _vibeSent || _dragX == 0.0) return;
    _snapStart = _dragX;
    _snapCtrl.forward(from: 0.0);
  }

  Future<void> _triggerPass() async {
    if (_isExiting) return;
    HapticFeedback.lightImpact();
    setState(() {
      _isExiting = true;
      _exitDir = -1.0;
    });
    await _exitCtrl.forward();
    if (mounted) widget.onPass();
  }

  Future<void> _triggerVibe() async {
    if (_isExiting || _vibeSent) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _vibeSent = true;
    });

    await Future.delayed(const Duration(milliseconds: 580));
    if (!mounted) return;

    setState(() {
      _isExiting = true;
      _exitDir = 1.0;
    });
    await _exitCtrl.forward();
    if (mounted) widget.onVibe();
  }

  void _cyclePhoto(TapUpDetails details, double width) {
    if (widget.profile.photos.length <= 1) return;
    HapticFeedback.selectionClick();
    final isRight = details.localPosition.dx > width / 2;
    setState(() {
      if (isRight) {
        _photoIndex = (_photoIndex + 1) % widget.profile.photos.length;
      } else {
        _photoIndex = (_photoIndex - 1 + widget.profile.photos.length) %
            widget.profile.photos.length;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.profile.photos;

    return AnimatedBuilder(
      animation: _exitAnim,
      builder: (context, child) {
        final t = _exitAnim.value;
        final dx = _dragX + (_exitDir * t * 340);
        final angleDeg = ((_dragX / 300).clamp(-1.0, 1.0) * 7.5) + (_exitDir * t * 5.0);
        final dy = (_dragX.abs() * 0.04) + (t * 14);
        final opacity = (1.0 - t * 1.15).clamp(0.0, 1.0);

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.rotate(
              angle: angleDeg * math.pi / 180,
              child: child,
            ),
          ),
        );
      },
      child: Column(
        children: [
          // ── Editorial Portrait Card (compact 1:1 aspect ratio, borderRadius 28) ──
          AspectRatio(
            aspectRatio: 1.0,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final passStrength = (-_dragX / 110).clamp(0.0, 1.0);
                final vibeStrength = (_dragX / 110).clamp(0.0, 1.0);

                return GestureDetector(
                  onTapUp: (d) => _cyclePhoto(d, constraints.maxWidth),
                  onHorizontalDragUpdate: _onHorizontalDragUpdate,
                  onHorizontalDragEnd: _onHorizontalDragEnd,
                  onHorizontalDragCancel: _onHorizontalDragCancel,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: passStrength > 0.15
                            ? AppColors.roseGold.withValues(alpha: 0.45 * passStrength)
                            : vibeStrength > 0.15
                                ? AppColors.electricViolet.withValues(alpha: 0.6 * vibeStrength)
                                : AppColors.glassBorder,
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(27),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            switchInCurve: VivrCurves.velvet,
                            child: VivrPhoto(
                              photos[_photoIndex],
                              key: ValueKey('${widget.profile.id}-$_photoIndex'),
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                            ),
                          ),

                          // Subtle top photo index dashes
                          if (photos.length > 1)
                            Positioned(
                              top: 14,
                              left: 18,
                              right: 18,
                              child: Row(
                                children: List.generate(photos.length, (i) {
                                  final active = i == _photoIndex;
                                  return Expanded(
                                    child: Container(
                                      height: 2,
                                      margin: EdgeInsets.only(
                                        right: i == photos.length - 1 ? 0 : 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? Colors.white.withValues(alpha: 0.85)
                                            : Colors.white.withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),

                          // Top-left VIP Spotlight badge
                          if (widget.profile.vipSpotlight)
                            Positioned(
                              top: photos.length > 1 ? 26 : 16,
                              left: 16,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFF43F5E),
                                      Color(0xFFF59E0B),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFF43F5E)
                                          .withValues(alpha: 0.45),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.workspace_premium_rounded,
                                      color: Colors.white,
                                      size: 13,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'VIP SPOTLIGHT',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Bottom Gradient Scrim (#0B0B0F transparent -> solid)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 175,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x000B0B0F),
                                    Color(0x990B0B0F),
                                    Color(0xF50B0B0F),
                                  ],
                                  stops: [0.0, 0.45, 1.0],
                                ),
                              ),
                            ),
                          ),

                          // Essential Editorial Details over scrim
                          Positioned(
                            left: 20,
                            right: 20,
                            bottom: 20,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${widget.profile.name}, ${widget.profile.age} • ${widget.profile.city}',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.7,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.07),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.10),
                                    ),
                                  ),
                                  child: Text(
                                    '"${widget.profile.vibePrompt}"',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Interactive Swipe Feedback Badges (Left = Swap/Next, Right = Send Vibe)
                          if (passStrength > 0.05)
                            Positioned(
                              top: 32,
                              right: 20,
                              child: Opacity(
                                opacity: passStrength,
                                child: Transform.rotate(
                                  angle: 0.14,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xCC121219),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.roseGold.withValues(alpha: 0.7),
                                        width: 1.4,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.swap_horiz_rounded,
                                          color: AppColors.roseGold,
                                          size: 16,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'NEXT',
                                          style: TextStyle(
                                            color: AppColors.roseGold,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          if (vibeStrength > 0.05)
                            Positioned(
                              top: 32,
                              left: 20,
                              child: Opacity(
                                opacity: vibeStrength,
                                child: Transform.rotate(
                                  angle: -0.14,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xCC161224),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.electricViolet.withValues(alpha: 0.8),
                                        width: 1.4,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.auto_awesome_rounded,
                                          color: AppColors.electricViolet,
                                          size: 15,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'VIBE',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          // Subtle "Vibe Sent" Confirmation Overlay
                          AnimatedOpacity(
                            opacity: _vibeSent ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 240),
                            curve: VivrCurves.velvet,
                            child: IgnorePointer(
                              ignoring: !_vibeSent,
                              child: Container(
                                color: const Color(0x880B0B0F),
                                child: Center(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 14,
                                        sigmaY: 14,
                                      ),
                                      child: GradientBorderContainer(
                                        borderRadius: 24,
                                        strokeWidth: 1.2,
                                        fillColor: const Color(0xCC14141A),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.auto_awesome_rounded,
                                              color: AppColors.roseGold,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Sent a vibe to ${widget.profile.name}',
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: -0.2,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          // ── Clear Directional Swipe Hint Pill ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textMuted,
                  size: 13,
                ),
                SizedBox(width: 5),
                Text(
                  'Swipe Left for Next',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '•',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                  ),
                ),
                Text(
                  'Right to Vibe',
                  style: TextStyle(
                    color: AppColors.roseGold,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 5),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.roseGold,
                  size: 13,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Action Dock (Clean, Labeled — 3 Controls) ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Swap / Next — dark glass circle + label
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VelvetPress(
                    onTap: _triggerPass,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.obsidianCard,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.glassBorder, width: 1),
                      ),
                      child: const Icon(
                        Icons.swap_horiz_rounded,
                        color: AppColors.textSecondary,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Next',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 24),

              // Vibe / Connect (Spark) — 58px Rose-to-Violet gradient circle + label
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VelvetPress(
                    onTap: _triggerVibe,
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.primaryGradient,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.roseGold.withValues(alpha: 0.28),
                            blurRadius: 18,
                            offset: const Offset(-2, 4),
                          ),
                          BoxShadow(
                            color:
                                AppColors.electricViolet.withValues(alpha: 0.34),
                            blurRadius: 22,
                            offset: const Offset(2, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.obsidian,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Send Vibe',
                    style: TextStyle(
                      color: AppColors.roseGold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 24),

              // Video Date Invite (Camera) — 50px sleek glass circle + label
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VelvetPress(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onVideoInvite();
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.obsidianCard,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.glassBorder, width: 1),
                      ),
                      child: const Icon(
                        Icons.videocam_outlined,
                        color: AppColors.textPrimary,
                        size: 21,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Video',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
