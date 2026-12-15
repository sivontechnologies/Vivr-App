import 'package:flutter/material.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/subscription_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_curved_header.dart';
import 'package:vivr/features/hub/screens/blind_vibe_call_screen.dart';
import 'package:vivr/features/hub/widgets/vibe_room_modal.dart';
import 'package:vivr/features/hub/widgets/vivr_paywall_sheet.dart';

/// Dedicated Vibe Rooms & Live Moments Tab (replaces redundant Sparks tab).
class VibeRoomsTab extends StatefulWidget {
  final ValueChanged<VerifiedProfile>? onMutualChatAdded;
  final VoidCallback? onOpenChats;

  const VibeRoomsTab({
    super.key,
    this.onMutualChatAdded,
    this.onOpenChats,
  });

  @override
  State<VibeRoomsTab> createState() => _VibeRoomsTabState();
}

class _VibeRoomsTabState extends State<VibeRoomsTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveCtrl;
  List<VibeRoomPreview> _rooms = [];
  bool _loadingRooms = true;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _loadLiveRooms();
  }

  Future<void> _loadLiveRooms() async {
    final live = await ApiService.getVibeRooms();
    if (mounted) {
      setState(() {
        _loadingRooms = false;
        _rooms = live ?? [];
      });
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return VivrCurvedHeaderPage(
      subtitle: 'Vivr • 9:00 PM – 12:30 AM',
      title: 'Vibe Rooms',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.success,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.success.withValues(alpha: 0.7),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              'Live Tonight',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, 20, 18, 140 + bottomInset),
        children: [
          // ── Live & Upcoming Lounges ──
          const Text(
            'LIVE & UPCOMING ROOMS',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          if (_loadingRooms)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.roseGold),
              ),
            )
          else
            ..._rooms.map((room) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: GradientBorderContainer(
                borderRadius: 22,
                strokeWidth: 1,
                fillColor: AppColors.obsidianCard,
                gradient: LinearGradient(
                  colors: [
                    AppColors.roseGold.withValues(alpha: 0.25),
                    AppColors.electricViolet.withValues(alpha: 0.25),
                  ],
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.glassFill,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.glassBorder),
                            ),
                            child: Text(
                              room.scheduleLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.roseGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${room.activeCount} inside',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                room.title,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                room.subtitle,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        AnimatedBuilder(
                          animation: _waveCtrl,
                          builder: (_, __) => AmbientWaveformBars(
                            progress: _waveCtrl.value,
                            barCount: 8,
                            height: 22,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    VelvetGradientButton(
                      height: 46,
                      label: 'Enter Room',
                      onTap: () async {
                        final gate = await ApiService.startBlindCall();
                        if (!context.mounted) return;
                        if (gate['code'] == 'UPGRADE_REQUIRED') {
                          await VivrPaywallSheet.show(
                            context,
                            reason: gate['message']?.toString(),
                          );
                          return;
                        }
                        if (gate['entitlements'] is Map<String, dynamic>) {
                          SubscriptionService.instance.updateFromJson(
                            gate['entitlements'] as Map<String, dynamic>,
                          );
                        }
                        await BlindVibeCallScreen.open(
                          context,
                          room: room,
                          onMutualChatAdded: widget.onMutualChatAdded,
                          onOpenChats: widget.onOpenChats,
                        );
                        _loadLiveRooms();
                      },
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
