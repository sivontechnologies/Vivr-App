import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/subscription_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:vivr/core/widgets/vivr_curved_header.dart';
import 'package:vivr/features/hub/screens/blind_vibe_call_screen.dart';
import 'package:vivr/features/hub/widgets/verified_presence_card.dart';
import 'package:vivr/features/hub/widgets/vibe_room_modal.dart';
import 'package:vivr/features/hub/widgets/vibe_share_card_sheet.dart';
import 'package:vivr/features/hub/widgets/video_date_sheet.dart';
import 'package:vivr/features/hub/widgets/vivr_paywall_sheet.dart';

class ExploreTab extends StatefulWidget {
  final ValueChanged<VerifiedProfile>? onVibeSent;
  final ValueChanged<VerifiedProfile>? onMutualChatAdded;
  final VoidCallback? onOpenChats;

  const ExploreTab({
    super.key,
    this.onVibeSent,
    this.onMutualChatAdded,
    this.onOpenChats,
  });

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab>
    with SingleTickerProviderStateMixin {
  int _feedIndex = 0;
  List<VerifiedProfile> _feed = [];
  int _liveBlindCount = 0;
  VibeRoomPreview? _firstRoom;
  bool _loadingFeed = true;
  String? _feedbackText;
  bool _feedbackIsVibe = false;
  late AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
    _loadLiveFeed();
  }

  Future<void> _loadLiveFeed() async {
    setState(() => _loadingFeed = true);
    final results = await Future.wait([
      ApiService.getDiscoveryFeed(),
      ApiService.getVibeRooms(),
    ]);
    if (!mounted) return;
    final live = results[0] as List<VerifiedProfile>?;
    final rooms = results[1] as List<VibeRoomPreview>?;
    final count = (rooms ?? []).fold<int>(0, (sum, r) => sum + r.activeCount);
    setState(() {
      _loadingFeed = false;
      _feed = live ?? [];
      _feedIndex = 0;
      _liveBlindCount = count;
      if (rooms != null && rooms.isNotEmpty) _firstRoom = rooms.first;
    });
    _precacheUpcomingPhotos();
  }

  void _precacheUpcomingPhotos() {
    if (!mounted) return;
    final end = (_feedIndex + 3).clamp(0, _feed.length);
    for (int i = _feedIndex; i < end; i++) {
      for (final url in _feed[i].photos) {
        if (url.startsWith('http://') || url.startsWith('https://')) {
          precacheImage(
            CachedNetworkImageProvider(url, maxWidth: 1080),
            context,
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  void _showFeedback(String text, {required bool isVibe}) {
    setState(() {
      _feedbackText = text;
      _feedbackIsVibe = isVibe;
    });
    Future.delayed(Duration(milliseconds: isVibe ? 2200 : 1400), () {
      if (mounted && _feedbackText == text) {
        setState(() => _feedbackText = null);
      }
    });
  }

  Future<void> _advanceFeed({bool sentVibe = false}) async {
    if (_feedIndex < _feed.length) {
      final target = _feed[_feedIndex];
      setState(() {
        _feedIndex++;
      });
      _precacheUpcomingPhotos();
      final mutual = await ApiService.sendVibe(
        target.id,
        sentVibe ? 'vibe' : 'skip',
      );
      if (sentVibe) {
        widget.onVibeSent?.call(target);
        if (mutual) {
          widget.onMutualChatAdded?.call(target);
          _showFeedback(
            'Mutual Vibe with ${target.name}! Added to Sparks',
            isVibe: true,
          );
          if (mounted) {
            VibeUnlockedModal.show(
              context,
              partner: target,
              onSayHello: widget.onOpenChats,
            );
          }
        } else {
          _showFeedback('Vibe sent to ${target.name}', isVibe: true);
        }
      } else {
        _showFeedback('Skipped • Next profile', isVibe: false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final feed = _feed;
    final currentProfile =
        _feedIndex < feed.length ? feed[_feedIndex] : null;
    final nextProfile =
        _feedIndex + 1 < feed.length ? feed[_feedIndex + 1] : null;

    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    return VivrCurvedHeaderPage(
      subtitle: 'Beyond the Swipe • Live Pool',
      title: 'Vivr',
      trailing: ListenableBuilder(
        listenable: SubscriptionService.instance,
        builder: (context, _) {
          final ent = SubscriptionService.instance.entitlements;
          final isVip = ent.rawTier == 'vip';
          final isClub = ent.rawTier == 'club';
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isVip || isClub) ...[
                GestureDetector(
                  onTap: () => VivrPaywallSheet.show(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: isVip
                          ? const LinearGradient(
                              colors: [Color(0xFFF43F5E), Color(0xFFF59E0B)],
                            )
                          : AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: (isVip
                                  ? const Color(0xFFF43F5E)
                                  : AppColors.electricViolet)
                              .withValues(alpha: 0.45),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isVip
                              ? Icons.workspace_premium_rounded
                              : Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isVip ? 'VIP' : 'CLUB',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1,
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
                      '24-Hr Pool',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, 18, 18, 140 + bottomInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 0. Live Evening Pulse Bar ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.045),
                    AppColors.electricViolet.withValues(alpha: 0.07),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.success,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.success.withValues(alpha: 0.65),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      '${_feed.length} verified in your pool tonight',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.verified_rounded,
                    color: AppColors.roseGold,
                    size: 14,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── 0B. Active Club / VIP Status Strip ──
            ListenableBuilder(
              listenable: SubscriptionService.instance,
              builder: (context, _) {
                final ent = SubscriptionService.instance.entitlements;
                if (ent.rawTier != 'club' && ent.rawTier != 'vip') {
                  return const SizedBox.shrink();
                }
                final isVip = ent.rawTier == 'vip';
                final daysLeft = ent.subscriptionExpiresAt != null
                    ? ent.subscriptionExpiresAt!
                        .difference(DateTime.now())
                        .inDays
                        .clamp(0, 365)
                    : 30;
                final accent = isVip
                    ? const Color(0xFFF43F5E)
                    : AppColors.electricViolet;
                return GestureDetector(
                  onTap: () => VivrPaywallSheet.show(context),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          accent.withValues(alpha: 0.2),
                          (isVip ? const Color(0xFFF59E0B) : AppColors.roseGold)
                              .withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isVip
                              ? Icons.workspace_premium_rounded
                              : Icons.auto_awesome_rounded,
                          color: accent,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isVip
                                ? 'Vivr VIP Spotlight Active • $daysLeft days left'
                                : 'Vivr Club Active • $daysLeft days left',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // ── 1. Luminous Spotlight: "2-Minute Blind Vibe Room" ──
            _BlindVibeSpotlightCard(
              waveAnimation: _waveCtrl,
              liveCount: _liveBlindCount,
              onEnterRoom: () async {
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
                  room: _firstRoom ?? VivrMockData.vibeRooms.first,
                  onMutualChatAdded: widget.onMutualChatAdded,
                  onOpenChats: widget.onOpenChats,
                );
                _loadLiveFeed();
              },
            ),

            const SizedBox(height: 26),

            // ── 2. Editorial Section Header for Verified Presence ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 3,
                        height: 15,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'VERIFIED PRESENCE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                      if (currentProfile != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${_feedIndex + 1}/${feed.length}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.roseGold.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.roseGold.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Text(
                    'Swipe ↔ Next',
                    style: TextStyle(
                      color: AppColors.roseGold,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ── Swipe Feedback Banner (Always Visible Above Card) ──
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: VivrCurves.velvet,
              child: _feedbackText != null
                  ? Padding(
                      key: ValueKey(_feedbackText),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: _feedbackIsVibe
                              ? const Color(0xFF1D1529)
                              : AppColors.obsidianCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _feedbackIsVibe
                                ? AppColors.roseGold.withValues(alpha: 0.5)
                                : AppColors.glassBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _feedbackIsVibe
                                  ? Icons.auto_awesome_rounded
                                  : Icons.swap_horiz_rounded,
                              color: _feedbackIsVibe
                                  ? AppColors.roseGold
                                  : AppColors.textSecondary,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _feedbackText!,
                              style: TextStyle(
                                color: _feedbackIsVibe
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            // ── 3. Curated "Verified Presence" Card Stack with Ambient Halo ──
            if (_loadingFeed)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.roseGold),
                ),
              )
            else if (currentProfile != null)
              Stack(
                alignment: Alignment.topCenter,
                clipBehavior: Clip.none,
                children: [
                  // Soft Rose-to-Violet Ambient Halo behind the Card Deck
                  Positioned(
                    top: 30,
                    left: 24,
                    right: 24,
                    height: 260,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(40),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.roseGold.withValues(alpha: 0.12),
                              blurRadius: 60,
                              spreadRadius: 4,
                              offset: const Offset(-20, 0),
                            ),
                            BoxShadow(
                              color: AppColors.electricViolet
                                  .withValues(alpha: 0.14),
                              blurRadius: 70,
                              spreadRadius: 6,
                              offset: const Offset(20, 20),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Peeking Next Profile Card behind the active card
                  if (nextProfile != null)
                    Positioned(
                      top: 14,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: Transform.scale(
                          scale: 0.94,
                          child: Opacity(
                            opacity: 0.45,
                            child: AspectRatio(
                              aspectRatio: 1.0,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: AppColors.glassBorder,
                                    width: 1,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(27),
                                  child: VivrPhoto(
                                    nextProfile.photos.isNotEmpty
                                        ? nextProfile.photos.first
                                        : null,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Active Interactive Swipeable Profile Card
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 340),
                    switchInCurve: VivrCurves.velvet,
                    transitionBuilder: (child, anim) {
                      return FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(
                            begin: 0.94,
                            end: 1.0,
                          ).animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: VerifiedPresenceCard(
                      key: ValueKey(currentProfile.id),
                      profile: currentProfile,
                      onPass: () => _advanceFeed(sentVibe: false),
                      onVibe: () => _advanceFeed(sentVibe: true),
                      onVideoInvite: () =>
                          VideoDateSheet.show(context, currentProfile),
                    ),
                  ),
                ],
              )
            else
              _EmptyFeedCard(
                onReset: () {
                  HapticFeedback.lightImpact();
                  _loadLiveFeed();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _BlindVibeSpotlightCard extends StatelessWidget {
  final Animation<double> waveAnimation;
  final int liveCount;
  final VoidCallback onEnterRoom;

  const _BlindVibeSpotlightCard({
    required this.waveAnimation,
    required this.liveCount,
    required this.onEnterRoom,
  });

  @override
  Widget build(BuildContext context) {
    final previewPhotos = VivrMockData.discoveryFeed.take(3).toList();

    return GradientBorderContainer(
      borderRadius: 26,
      strokeWidth: 1.15,
      fillColor: const Color(0xFF12111A),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.roseGold.withValues(alpha: 0.55),
          AppColors.glassBorder,
          AppColors.electricViolet.withValues(alpha: 0.55),
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.roseGold.withValues(alpha: 0.08),
          blurRadius: 28,
          offset: const Offset(-6, 8),
        ),
        BoxShadow(
          color: AppColors.electricViolet.withValues(alpha: 0.14),
          blurRadius: 32,
          offset: const Offset(6, 12),
        ),
      ],
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          children: [
            // Soft internal ambient corner glow
            Positioned(
              top: -40,
              right: -30,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.electricViolet.withValues(alpha: 0.24),
                      AppColors.roseGold.withValues(alpha: 0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.roseGold.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.roseGold.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.spatial_audio_off_rounded,
                                color: AppColors.roseGold, size: 12),
                            SizedBox(width: 5),
                            Text(
                              '2-MIN BLIND VIBE ROOM',
                              style: TextStyle(
                                color: AppColors.roseGold,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedBuilder(
                        animation: waveAnimation,
                        builder: (_, __) => AmbientWaveformBars(
                          progress: waveAnimation.value,
                          barCount: 12,
                          height: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Editorial split-color headline
                  const Text(
                    'No photos first.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      height: 1.15,
                    ),
                  ),
                  ShaderMask(
                    shaderCallback: (bounds) =>
                        AppColors.primaryGradientHorizontal.createShader(bounds),
                    child: const Text(
                      'Just real energy.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        height: 1.15,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),
                  const Text(
                    '2-minute blind audio & soft-blur video sparks. Mutual reveal unlocks video.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Overlapping soft-blur avatars + live lounge count
                  Row(
                    children: [
                      SizedBox(
                        width: 56,
                        height: 24,
                        child: Stack(
                          children: List.generate(previewPhotos.length, (i) {
                            return Positioned(
                              left: i * 15.0,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF12111A),
                                    width: 1.5,
                                  ),
                                ),
                                child: ClipOval(
                                  child: ImageFiltered(
                                    imageFilter: ImageFilter.blur(
                                        sigmaX: 3, sigmaY: 3),
                                    child: VivrPhoto(
                                      previewPhotos[i].primaryPhoto,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$liveCount inside right now',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  VelvetGradientButton(
                    height: 48,
                    icon: Icons.graphic_eq_rounded,
                    label: 'Enter Blind Room',
                    onTap: onEnterRoom,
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

class _EmptyFeedCard extends StatelessWidget {
  final VoidCallback onReset;
  const _EmptyFeedCard({required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      decoration: BoxDecoration(
        color: AppColors.obsidianCard,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.glassFill,
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: const Icon(
              Icons.auto_awesome_outlined,
              color: AppColors.roseGold,
              size: 24,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'You’re caught up for now.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'New selfie-verified profiles join every evening.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 210,
            child: VelvetGradientButton(
              height: 46,
              label: 'Refresh Verified Pool',
              onTap: onReset,
            ),
          ),
        ],
      ),
    );
  }
}
