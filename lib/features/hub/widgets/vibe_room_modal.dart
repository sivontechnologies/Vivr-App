import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:vivr/features/hub/widgets/vibe_share_card_sheet.dart';

class VibeRoomModal extends StatefulWidget {
  final VibeRoomPreview room;
  final ValueChanged<VerifiedProfile>? onMutualChatAdded;
  final VoidCallback? onOpenChats;

  const VibeRoomModal({
    super.key,
    required this.room,
    this.onMutualChatAdded,
    this.onOpenChats,
  });

  static Future<void> show(
    BuildContext context,
    VibeRoomPreview room, {
    ValueChanged<VerifiedProfile>? onMutualChatAdded,
    VoidCallback? onOpenChats,
  }) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VibeRoomModal(
        room: room,
        onMutualChatAdded: onMutualChatAdded,
        onOpenChats: onOpenChats,
      ),
    );
  }

  @override
  State<VibeRoomModal> createState() => _VibeRoomModalState();
}

class _VibeRoomModalState extends State<VibeRoomModal>
    with TickerProviderStateMixin {
  int _secondsLeft = 120; // 2 minutes countdown
  Timer? _timer;
  bool _micMuted = false;
  bool _softVideoOn = false; // Video is locked until 2 min completes
  bool _selfRevealRequested = false;
  bool _mutualRevealed = false;
  bool _chatRequestSent = false;
  bool _mutualChatMatched = false;
  int _partnerIndex = 0;

  bool get _isVideoUnlocked => _secondsLeft <= 0 || _mutualRevealed;

  late AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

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
    _waveCtrl.dispose();
    super.dispose();
  }

  String get _formattedTimer {
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  VerifiedProfile get _currentPartner {
    final list = VivrMockData.discoveryFeed;
    return list[_partnerIndex % list.length];
  }

  void _triggerMutualReveal() {
    if (_selfRevealRequested) return;
    HapticFeedback.mediumImpact();
    setState(() => _selfRevealRequested = true);

    // Simulated reciprocal reveal from the other user after a calm pause
    Future.delayed(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(() => _mutualRevealed = true);
    });
  }

  void _skipToNextSpark() {
    HapticFeedback.lightImpact();
    setState(() {
      _partnerIndex++;
      _secondsLeft = 120;
      _softVideoOn = false;
      _selfRevealRequested = false;
      _mutualRevealed = false;
      _chatRequestSent = false;
      _mutualChatMatched = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final partner = _currentPartner;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xF2101016),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(
              top: BorderSide(color: AppColors.glassBorder, width: 1),
              left: BorderSide(color: AppColors.glassBorder, width: 1),
              right: BorderSide(color: AppColors.glassBorder, width: 1),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.glassBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),

                // Header: Room name + 02:00 Timer pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.room.title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _mutualRevealed
                              ? 'Mutual Video Reveal Unlocked'
                              : (_isVideoUnlocked
                                  ? '2-Min Audio Complete • Video Unlocked'
                                  : 'Blind Audio Spark • Video in $_formattedTimer'),
                          style: TextStyle(
                            color: _mutualRevealed
                                ? AppColors.success
                                : (_isVideoUnlocked
                                    ? AppColors.roseGold
                                    : AppColors.textSecondary),
                            fontSize: 12.5,
                            fontWeight: _isVideoUnlocked
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                    VelvetPress(
                      onTap: () {
                        // Quick demo helper: tap timer to test 2-min video unlock
                        if (_secondsLeft > 0) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _secondsLeft = 0;
                            _softVideoOn = true;
                          });
                        }
                      },
                      child: GradientBorderContainer(
                        borderRadius: 20,
                        strokeWidth: 1,
                        fillColor: AppColors.obsidianCard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isVideoUnlocked
                                    ? AppColors.success
                                    : AppColors.roseGold,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              _formattedTimer,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 26),

                // Center Blurred / Revealed Avatar Aura + Waveform
                AnimatedBuilder(
                  animation: _waveCtrl,
                  builder: (_, __) {
                    return Column(
                      children: [
                        Container(
                          width: 156,
                          height: 156,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: _mutualRevealed
                                ? const LinearGradient(
                                    colors: [
                                      AppColors.success,
                                      AppColors.electricViolet,
                                    ],
                                  )
                                : AppColors.primaryGradient,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.electricViolet.withValues(
                                  alpha: 0.22 +
                                      math.sin(_waveCtrl.value * math.pi * 2) *
                                          0.08,
                                ),
                                blurRadius: 34,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                TweenAnimationBuilder<double>(
                                  tween: Tween(
                                    begin: 22.0,
                                    end: _mutualRevealed
                                        ? 0.0
                                        : (_softVideoOn ? 18.0 : 28.0),
                                  ),
                                  duration: const Duration(milliseconds: 550),
                                  curve: VivrCurves.velvet,
                                  builder: (_, blur, child) {
                                    return ImageFiltered(
                                      imageFilter: ImageFilter.blur(
                                        sigmaX: blur,
                                        sigmaY: blur,
                                      ),
                                      child: child,
                                    );
                                  },
                                  child: VivrPhoto(
                                    partner.photos.first,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (!_mutualRevealed)
                                  Container(
                                    color: Colors.black.withValues(alpha: 0.22),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 350),
                          child: Text(
                            _mutualRevealed
                                ? '${partner.name}, ${partner.age} • ${partner.city}'
                                : 'Matched on ${partner.sharedVibe}',
                            key: ValueKey('$_mutualRevealed-${partner.id}'),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '"${partner.vibePrompt}"',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Breathing ambient soundwave bars
                        AmbientWaveformBars(
                          progress: _waveCtrl.value,
                          muted: _micMuted,
                          barCount: 22,
                          height: 36,
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Audio / Video toggles
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _RoomMiniToggle(
                      icon: _micMuted
                          ? Icons.mic_off_rounded
                          : Icons.mic_none_rounded,
                      label: _micMuted ? 'Muted' : 'Mic On',
                      active: !_micMuted,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _micMuted = !_micMuted);
                      },
                    ),
                    const SizedBox(width: 12),
                    _RoomMiniToggle(
                      icon: !_isVideoUnlocked
                          ? Icons.lock_clock_outlined
                          : (_softVideoOn
                              ? Icons.videocam_rounded
                              : Icons.videocam_off_outlined),
                      label: !_isVideoUnlocked
                          ? 'Video locked ($_formattedTimer)'
                          : (_softVideoOn ? 'Video Active' : 'Video Off'),
                      active: _isVideoUnlocked && _softVideoOn,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        if (!_isVideoUnlocked) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppColors.obsidianCard,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(color: AppColors.glassBorder),
                              ),
                              content: Text(
                                'Audio spark active. Video reveals after 2 minutes ($_formattedTimer remaining).',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                              duration: const Duration(milliseconds: 1800),
                            ),
                          );
                        } else {
                          setState(() => _softVideoOn = !_softVideoOn);
                        }
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Controls: Skip & Mutual Reveal (Unlocks after 2 minutes)
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: VelvetPress(
                        onTap: _skipToNextSpark,
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.glassFill,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Skip',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 7,
                      child: _isVideoUnlocked
                          ? VelvetGradientButton(
                              height: 54,
                              icon: _mutualRevealed
                                  ? Icons.check_rounded
                                  : Icons.videocam_rounded,
                              label: _mutualRevealed
                                  ? 'Video Spark Unlocked'
                                  : (_selfRevealRequested
                                      ? 'Waiting for match...'
                                      : 'Mutual Video Reveal'),
                              onTap: _mutualRevealed
                                  ? () => Navigator.pop(context)
                                  : _triggerMutualReveal,
                            )
                          : VelvetPress(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppColors.obsidianCard,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: const BorderSide(color: AppColors.glassBorder),
                                    ),
                                    content: Text(
                                      'Video reveal unlocks after 2-min blind audio spark ($_formattedTimer remaining).',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13,
                                      ),
                                    ),
                                    duration: const Duration(milliseconds: 1800),
                                  ),
                                );
                              },
                              child: Container(
                                height: 54,
                                decoration: BoxDecoration(
                                  color: AppColors.obsidianCard,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppColors.glassBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.lock_clock_outlined,
                                      color: AppColors.textMuted,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Video in $_formattedTimer',
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // ── Mutual Chat Connect Card (Dono side se agree ho tbhi chat m add hoga) ──
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: _mutualChatMatched
                        ? const Color(0xFF13221D)
                        : AppColors.glassFill,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _mutualChatMatched
                          ? AppColors.success.withValues(alpha: 0.5)
                          : AppColors.glassBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _mutualChatMatched
                              ? AppColors.success.withValues(alpha: 0.2)
                              : (_chatRequestSent
                                  ? AppColors.roseGold.withValues(alpha: 0.15)
                                  : AppColors.obsidianCard),
                        ),
                        child: Icon(
                          _mutualChatMatched
                              ? Icons.favorite_rounded
                              : (_chatRequestSent
                                  ? Icons.hourglass_top_rounded
                                  : Icons.chat_bubble_outline_rounded),
                          color: _mutualChatMatched
                              ? AppColors.success
                              : (_chatRequestSent
                                  ? AppColors.roseGold
                                  : AppColors.textSecondary),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _mutualChatMatched
                                  ? 'Mutual Spark! Added to Chats'
                                  : (_chatRequestSent
                                      ? 'Spark Sent • Waiting for ${partner.name}'
                                      : 'Friendly vibe? Add to Chats'),
                              style: TextStyle(
                                color: _mutualChatMatched
                                    ? AppColors.success
                                    : AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _mutualChatMatched
                                  ? 'Both accepted. Tap to open chat.'
                                  : (_chatRequestSent
                                      ? 'Requires both sides to agree.'
                                      : (_isVideoUnlocked
                                          ? 'Requires mutual accept from both sides.'
                                          : 'Unlocks with video after 2 minutes.')),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!_mutualChatMatched && !_chatRequestSent && !_isVideoUnlocked)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.obsidianCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.lock_clock_outlined,
                                  color: AppColors.textMuted, size: 14),
                              const SizedBox(width: 5),
                              Text(
                                _formattedTimer,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (!_mutualChatMatched && !_chatRequestSent)
                        VelvetPress(
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            setState(() => _chatRequestSent = true);
                            // Simulated reciprocal accept from partner after a brief pause
                            Future.delayed(const Duration(milliseconds: 1400), () {
                              if (!mounted) return;
                              HapticFeedback.heavyImpact();
                              setState(() => _mutualChatMatched = true);
                              widget.onMutualChatAdded?.call(partner);
                              VibeUnlockedModal.show(
                                context,
                                partner: partner,
                                onSayHello: () {
                                  if (mounted) Navigator.pop(context);
                                  widget.onOpenChats?.call();
                                },
                              );
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradientHorizontal,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Text(
                              'Add',
                              style: TextStyle(
                                color: AppColors.obsidian,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                      else if (_mutualChatMatched)
                        VelvetPress(
                          onTap: () {
                            Navigator.pop(context);
                            widget.onOpenChats?.call();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.success.withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Text(
                              'Open Chat',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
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
      ),
    );
  }
}

class _RoomMiniToggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _RoomMiniToggle({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? AppColors.glassHover
                : AppColors.glassBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? AppColors.textPrimary : AppColors.textMuted,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: active ? AppColors.textPrimary : AppColors.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Calm, breathing gradient soundwave bars for Spotlight & Vibe Room modal.
class AmbientWaveformBars extends StatelessWidget {
  final double progress;
  final int barCount;
  final double height;
  final bool muted;

  const AmbientWaveformBars({
    super.key,
    required this.progress,
    this.barCount = 16,
    this.height = 24,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(barCount, (i) {
          final phase = (progress * math.pi * 2) + (i * 0.55);
          final factor = muted ? 0.16 : (0.28 + 0.72 * ((math.sin(phase) + 1) / 2));
          final barHeight = (height * factor).clamp(4.0, height);
          final t = i / (barCount - 1);
          final barColor = Color.lerp(
            AppColors.roseGold,
            AppColors.electricViolet,
            t,
          )!;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 3,
            height: barHeight,
            margin: const EdgeInsets.symmetric(horizontal: 2.2),
            decoration: BoxDecoration(
              color: barColor.withValues(alpha: muted ? 0.35 : 0.85),
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }),
      ),
    );
  }
}
