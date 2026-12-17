import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/notification_service.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/core/services/subscription_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/features/hub/screens/chats_tab.dart';
import 'package:vivr/features/hub/screens/edit_profile_page.dart';
import 'package:vivr/features/hub/screens/explore_tab.dart';
import 'package:vivr/features/hub/screens/legal_info_pages.dart';
import 'package:vivr/features/hub/screens/profile_tab.dart';
import 'package:vivr/features/hub/screens/vibe_rooms_tab.dart';
import 'package:vivr/features/hub/state/chat_store.dart';

/// /(tabs) Main Shell: Discovery & Live Vibe Hub with Floating Frosted Glass Tab Bar.
class VivrMainShell extends StatefulWidget {
  final OnboardingDraft? userDraft;

  const VivrMainShell({super.key, this.userDraft});

  @override
  State<VivrMainShell> createState() => _VivrMainShellState();
}

class _VivrMainShellState extends State<VivrMainShell> {
  int _tabIndex = 0;
  DateTime? _lastBackPressAt;
  late OnboardingDraft _draft;
  List<String> _inviteCodes = const [];
  final List<VerifiedProfile> _likedProfiles = [];
  final ChatStore _chatStore = ChatStore();

  @override
  void initState() {
    super.initState();
    _draft = widget.userDraft ?? OnboardingDraft();
    _loadMyProfile();
    NotificationService.syncToken();
    NotificationService.setOnRoute(_handleNotificationRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await TermsAcceptanceDialog.showIfNeeded(context);
      if (!mounted) return;
      if (await SessionService.needsWeeklySelfieReverify() && mounted) {
        await LiveSelfieReverifyPage.show(
          context,
          draft: _draft,
          compulsoryWeekly: true,
        );
      }
    });
  }

  void _handleNotificationRoute(String screen, Map<String, dynamic> data) {
    if (!mounted) return;
    int? targetTab;
    switch (screen) {
      case 'explore':
        targetTab = 0;
        break;
      case 'vibe_rooms':
        targetTab = 1;
        break;
      case 'sparks':
        targetTab = 2;
        _chatStore.syncFromBackend(silent: true);
        break;
      case 'chat':
        targetTab = 3;
        _chatStore.syncFromBackend(silent: true);
        break;
    }
    if (targetTab != null) {
      setState(() => _tabIndex = targetTab!);
    }
  }

  Future<void> _loadMyProfile() async {
    SubscriptionService.instance.refresh();
    if (widget.userDraft == null) {
      final cached = await SessionService.getUserDraft();
      if (mounted) {
        setState(() => _draft = cached);
      }
    }
    final user = await ApiService.getMyProfile();
    if (!mounted || user == null) return;
    final rawCodes = (user['invite_codes'] as List?)?.cast<String>() ?? [];
    final rawPhotos = (user['photos'] as List?)?.cast<String>() ?? [];
    final age = (user['age'] as num?)?.toInt();

    setState(() {
      if ((user['name'] ?? '').toString().isNotEmpty &&
          user['name'] != 'New Member') {
        _draft.firstName = user['name'].toString();
      }
      if ((user['city'] ?? '').toString().isNotEmpty) {
        _draft.city = user['city'].toString();
      }
      if ((user['vibe_prompt'] ?? user['bio'] ?? '').toString().isNotEmpty) {
        _draft.vibePrompt = (user['vibe_prompt'] ?? user['bio']).toString();
      }
      _draft.selfieVerified = user['selfie_verified'] == true;
      if (age != null) {
        _draft.serverAge = age;
      }
      if (rawPhotos.isNotEmpty) {
        for (var i = 0; i < 3; i++) {
          _draft.photos[i] = i < rawPhotos.length ? rawPhotos[i] : null;
        }
      }
      if (rawCodes.isNotEmpty) {
        _inviteCodes = rawCodes;
      }
    });
    SessionService.saveUserDraft(_draft);
  }

  @override
  void dispose() {
    _chatStore.dispose();
    super.dispose();
  }

  void _onVibeSent(VerifiedProfile profile) {
    if (!_likedProfiles.any((p) => p.id == profile.id)) {
      setState(() => _likedProfiles.add(profile));
    }
  }

  void _onMutualChatAdded(VerifiedProfile profile) {
    _chatStore.addMutual(profile);
    if (!_likedProfiles.any((p) => p.id == profile.id)) {
      setState(() => _likedProfiles.add(profile));
    }
  }

  void _onOpenChats() {
    setState(() => _tabIndex = 2);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      ExploreTab(
        onVibeSent: _onVibeSent,
        onMutualChatAdded: _onMutualChatAdded,
        onOpenChats: _onOpenChats,
      ),
      VibeRoomsTab(
        onMutualChatAdded: _onMutualChatAdded,
        onOpenChats: _onOpenChats,
      ),
      ChatsTab(store: _chatStore),
      ProfileTab(
        draft: _draft,
        inviteCodes: _inviteCodes,
        onProfileUpdated: () => setState(() {}),
      ),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_tabIndex != 0) {
          HapticFeedback.selectionClick();
          setState(() => _tabIndex = 0);
          return;
        }
        final now = DateTime.now();
        if (_lastBackPressAt != null &&
            now.difference(_lastBackPressAt!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPressAt = now;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.obsidianCard,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(24, 0, 24, 100),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.glassBorder),
              ),
              content: const Text(
                'Press back again to exit Vivr',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
              ),
              duration: const Duration(milliseconds: 1800),
            ),
          );
      },
      child: Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Calm ambient Rose-Violet backdrop
          const _HubAmbientBackdrop(),

          // Tab Content (full-bleed so curved headers extend behind status bar)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: VivrCurves.velvet,
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: pages[_tabIndex],
            ),
          ),

          // ── 4. Bottom Floating Frosted Glass Tab Bar ──
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.tabBarBg, // #111117 @ 85% opacity
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppColors.glassBorder, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.55),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _TabNavItem(
                          icon: Icons.explore_outlined,
                          activeIcon: Icons.explore_rounded,
                          label: 'Explore',
                          active: _tabIndex == 0,
                          onTap: () => _selectTab(0),
                        ),
                        _TabNavItem(
                          icon: Icons.graphic_eq_rounded,
                          activeIcon: Icons.graphic_eq_rounded,
                          label: 'Vibe Rooms',
                          badgeText: 'Live',
                          active: _tabIndex == 1,
                          onTap: () => _selectTab(1),
                        ),
                        _TabNavItem(
                          icon: Icons.chat_bubble_outline_rounded,
                          activeIcon: Icons.chat_bubble_rounded,
                          label: 'Chats',
                          badgeText: _chatStore.totalUnreadCount > 0
                              ? (_chatStore.totalUnreadCount > 9
                                  ? '9+'
                                  : '${_chatStore.totalUnreadCount}')
                              : null,
                          badgeColor: const Color(0xFF22C55E),
                          active: _tabIndex == 2,
                          onTap: () => _selectTab(2),
                        ),
                        _TabNavItem(
                          icon: Icons.person_outline_rounded,
                          activeIcon: Icons.person_rounded,
                          label: 'Profile',
                          active: _tabIndex == 3,
                          onTap: () => _selectTab(3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  void _selectTab(int idx) {
    if (_tabIndex == idx) return;
    HapticFeedback.selectionClick();
    setState(() => _tabIndex = idx);
  }
}

class _TabNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String? badgeText;
  final Color? badgeColor;
  final bool active;
  final VoidCallback onTap;

  const _TabNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badgeText,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: VelvetPress(
        onTap: onTap,
        pressedScale: 0.96,
        enableHaptic: false,
        child: SizedBox(
          height: 68,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  active
                      ? ShaderMask(
                          shaderCallback: (bounds) =>
                              AppColors.primaryGradient.createShader(bounds),
                          child: Icon(
                            activeIcon,
                            color: Colors.white,
                            size: 23,
                          ),
                        )
                      : Icon(
                          icon,
                          color: AppColors.textMuted,
                          size: 22,
                        ),
                  if (badgeText != null)
                    Positioned(
                      right: badgeColor != null ? -10 : -18,
                      top: -5,
                      child: Container(
                        constraints: badgeColor != null
                            ? const BoxConstraints(minWidth: 17, minHeight: 17)
                            : null,
                        padding: EdgeInsets.symmetric(
                          horizontal: badgeColor != null ? 5 : 5,
                          vertical: badgeColor != null ? 1.5 : 1.5,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: badgeColor ?? AppColors.obsidianCard,
                          borderRadius: BorderRadius.circular(10),
                          border: badgeColor != null
                              ? Border.all(
                                  color: AppColors.obsidian,
                                  width: 1.5,
                                )
                              : Border.all(
                                  color: AppColors.electricViolet.withValues(alpha: 0.55),
                                ),
                        ),
                        child: Text(
                          badgeText!,
                          style: TextStyle(
                            color: badgeColor != null
                                ? Colors.black
                                : AppColors.textPrimary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: VivrCurves.velvet,
                width: active ? 4.5 : 0,
                height: active ? 4.5 : 0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: active ? AppColors.primaryGradient : null,
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: AppColors.roseGold.withValues(alpha: 0.65),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HubAmbientBackdrop extends StatelessWidget {
  const _HubAmbientBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BackdropGlowPainter(),
      size: Size.infinite,
    );
  }
}

class _BackdropGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final topRight = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x18FF968A), Colors.transparent],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.88, size.height * 0.12),
          radius: 260,
        ),
      );
    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.12),
      260,
      topRight,
    );

    final bottomLeft = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x18C679E3), Colors.transparent],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.12, size.height * 0.68),
          radius: 300,
        ),
      );
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.68),
      300,
      bottomLeft,
    );
  }

  @override
  bool shouldRepaint(_BackdropGlowPainter old) => false;
}
