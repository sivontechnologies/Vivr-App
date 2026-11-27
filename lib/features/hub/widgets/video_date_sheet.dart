import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';

class VideoDateSheet extends StatefulWidget {
  final VerifiedProfile profile;

  const VideoDateSheet({super.key, required this.profile});

  static Future<void> show(BuildContext context, VerifiedProfile profile) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => VideoDateSheet(profile: profile),
    );
  }

  @override
  State<VideoDateSheet> createState() => _VideoDateSheetState();
}

class _VideoDateSheetState extends State<VideoDateSheet> {
  int _selectedSlot = 0;
  bool _sent = false;

  static const _slots = [
    'Now • 5m Spark',
    'Tonight • 9:30 PM',
    'Tomorrow • 8:00 PM',
  ];

  void _sendInvite() {
    HapticFeedback.mediumImpact();
    setState(() => _sent = true);
    Future.delayed(const Duration(milliseconds: 1050), () {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xF2121219),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(
              top: BorderSide(color: AppColors.glassBorder),
              left: BorderSide(color: AppColors.glassBorder),
              right: BorderSide(color: AppColors.glassBorder),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.glassBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: VivrPhoto(
                        widget.profile.photos.first,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Invite HD Video Date',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Private 1-on-1 call with ${widget.profile.name}, ${widget.profile.age}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),
                const Text(
                  'Select window',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),

                Column(
                  children: List.generate(_slots.length, (i) {
                    final selected = _selectedSlot == i;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: VelvetPress(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedSlot = i);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          curve: VivrCurves.velvet,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFF1A1522)
                                : AppColors.glassFill,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? AppColors.electricViolet.withValues(alpha: 0.75)
                                  : AppColors.glassBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _slots[i],
                                style: TextStyle(
                                  color: selected
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontSize: 14,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                                size: 18,
                                color: selected
                                    ? AppColors.roseGold
                                    : AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 14),
                VelvetGradientButton(
                  icon: _sent ? Icons.check_rounded : Icons.videocam_outlined,
                  label: _sent
                      ? 'Video Date Invite Sent'
                      : 'Send Video Date Invite',
                  onTap: _sent ? null : _sendInvite,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
