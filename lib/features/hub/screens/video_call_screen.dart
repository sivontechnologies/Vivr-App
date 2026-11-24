import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

/// Simulated in-app HD video date (mock preview, no ZEGOCLOUD yet).
class VideoCallScreen extends StatefulWidget {
  final VerifiedProfile profile;
  final ValueChanged<VerifiedProfile>? onMutualChatAdded;
  final VoidCallback? onOpenChats;

  const VideoCallScreen({
    super.key,
    required this.profile,
    this.onMutualChatAdded,
    this.onOpenChats,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  int _seconds = 0;
  bool _connected = false;
  bool _micOn = true;
  bool _camOn = true;
  bool _frontCam = true;
  bool _addedToChat = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(() => _connected = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds++);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _clock {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _handleAddChat() {
    HapticFeedback.heavyImpact();
    setState(() => _addedToChat = true);
    widget.onMutualChatAdded?.call(widget.profile);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Mock dark camera preview of partner
          Image.asset(p.photos.first, fit: BoxFit.cover),
          Container(color: Colors.black.withValues(alpha: 0.38)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xAA0B0B0F), Color(0x000B0B0F), Color(0xE60B0B0F)],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          ),

          // Connecting overlay
          AnimatedOpacity(
            opacity: _connected ? 0 : 1,
            duration: const Duration(milliseconds: 420),
            curve: VivrCurves.velvet,
            child: Container(
              color: AppColors.obsidian.withValues(alpha: 0.82),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: Image.asset(p.photos.first,
                        width: 96, height: 96, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Connecting with ${p.name}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Securing HD Video Date • 100% Real',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: _GlassPill(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _connected
                                        ? AppColors.success
                                        : AppColors.roseGold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${p.name}  •  $_clock',
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                    const Text(
                                      'HD • Encrypted',
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Picture-in-picture self view
                      Container(
                        width: 110,
                        height: 150,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          color: const Color(0xFF14141A),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          child: _camOn
                              ? Container(
                                  key: ValueKey('cam-$_frontCam'),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: _frontCam
                                          ? [
                                              AppColors.roseGold
                                                  .withValues(alpha: 0.25),
                                              AppColors.electricViolet
                                                  .withValues(alpha: 0.25),
                                            ]
                                          : [
                                              AppColors.electricViolet
                                                  .withValues(alpha: 0.25),
                                              AppColors.roseGold
                                                  .withValues(alpha: 0.25),
                                            ],
                                    ),
                                  ),
                                  alignment: Alignment.bottomLeft,
                                  padding: const EdgeInsets.all(10),
                                  child: const Text(
                                    'You',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                              : const Center(
                                  key: ValueKey('cam-off'),
                                  child: Icon(Icons.videocam_off_outlined,
                                      color: AppColors.textMuted, size: 24),
                                ),
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Option to Add to Active Chats directly during video call
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: !_addedToChat
                          ? VelvetPress(
                              key: const ValueKey('add-chat-btn'),
                              onTap: _handleAddChat,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xCC111117),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: AppColors.roseGold
                                        .withValues(alpha: 0.5),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.roseGold
                                          .withValues(alpha: 0.18),
                                      blurRadius: 14,
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.favorite_rounded,
                                        color: AppColors.roseGold, size: 16),
                                    SizedBox(width: 8),
                                    Text(
                                      'Vibing? Add to Active Chats',
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Container(
                              key: const ValueKey('added-chat-badge'),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF13221D),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: AppColors.success.withValues(alpha: 0.6),
                                  width: 1,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle_rounded,
                                      color: AppColors.success, size: 16),
                                  SizedBox(width: 8),
                                  Text(
                                    'Mutual Spark! Added to Chats',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),

                  // Bottom control dock
                  ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        height: 84,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          color: AppColors.tabBarBg,
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _CallControl(
                              icon: _micOn
                                  ? Icons.mic_none_rounded
                                  : Icons.mic_off_rounded,
                              active: _micOn,
                              onTap: () => setState(() => _micOn = !_micOn),
                            ),
                            _CallControl(
                              icon: _camOn
                                  ? Icons.videocam_outlined
                                  : Icons.videocam_off_outlined,
                              active: _camOn,
                              onTap: () => setState(() => _camOn = !_camOn),
                            ),
                            _CallControl(
                              icon: Icons.flip_camera_android_outlined,
                              active: true,
                              onTap: () =>
                                  setState(() => _frontCam = !_frontCam),
                            ),
                            VelvetPress(
                              onTap: () {
                                HapticFeedback.mediumImpact();
                                Navigator.of(context).pop();
                                if (_addedToChat && widget.onOpenChats != null) {
                                  widget.onOpenChats?.call();
                                }
                              },
                              child: Container(
                                height: 52,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 22),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFB4233B),
                                  borderRadius: BorderRadius.circular(26),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.call_end_rounded,
                                        color: Colors.white, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'End',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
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
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  final Widget child;
  const _GlassPill({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0x99111117),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _CallControl extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _CallControl({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: VivrCurves.velvet,
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.92),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Icon(
          icon,
          size: 22,
          color: active ? AppColors.textPrimary : AppColors.obsidian,
        ),
      ),
    );
  }
}
