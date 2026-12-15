import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/zego_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:vivr/features/hub/screens/video_call_screen.dart';
import 'package:vivr/features/hub/widgets/vibe_share_card_sheet.dart';

/// Screen 7 Part A: Dedicated "2-Minute Blind Vibe Call" Room (Full-Screen Dark Lounge).
/// Video is locked until 2 minutes completes. Once revealed mutually, launches HD Video Call & allows adding to Chats.
class BlindVibeCallScreen extends StatefulWidget {
  final VibeRoomPreview? room;
  final ValueChanged<VerifiedProfile>? onMutualChatAdded;
  final VoidCallback? onOpenChats;

  const BlindVibeCallScreen({
    super.key,
    this.room,
    this.onMutualChatAdded,
    this.onOpenChats,
  });

  static Future<void> open(
    BuildContext context, {
    VibeRoomPreview? room,
    ValueChanged<VerifiedProfile>? onMutualChatAdded,
    VoidCallback? onOpenChats,
  }) {
    HapticFeedback.lightImpact();
    return Navigator.of(context).push(
      VivrCurves.route(BlindVibeCallScreen(
        room: room,
        onMutualChatAdded: onMutualChatAdded,
        onOpenChats: onOpenChats,
      )),
    );
  }

  @override
  State<BlindVibeCallScreen> createState() => _BlindVibeCallScreenState();
}

class _BlindVibeCallScreenState extends State<BlindVibeCallScreen>
    with TickerProviderStateMixin {
  int _secondsLeft = 120; // 2 minutes countdown
  Timer? _timer;

  bool _micMuted = false;
  bool _myReveal = false;
  bool _remoteReveal = false;
  bool _bothRevealed = false;
  bool _addedToChat = false;
  int _partnerIndex = 0;
  List<VerifiedProfile> _partners = [];
  bool _zegoJoined = false;
  bool _partnerConnected = false;
  int _liveRoomCount = 1;
  List<String> _liveRoomNames = [];
  String? _myZegoUserId;
  String? _remoteZegoUserId;
  String? _remoteZegoUserName;
  VerifiedProfile? _remoteProfile;
  String? _fetchedRemoteId;
  StreamSubscription? _zegoUserSub;
  StreamSubscription? _zegoCmdSub;
  Timer? _roomSyncTimer;

  bool get _isVideoUnlocked => _secondsLeft <= 0 || _bothRevealed;

  late AnimationController _auraCtrl;
  late AnimationController _breathCtrl;

  static const List<String> _prompts = [
    'What’s a late-night thought that keeps you awake?',
    'If tonight was a soundtrack, which album plays?',
    'A candid story about you that no one guesses from photos.',
    'A midnight drive destination you never get tired of.',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.room != null) {
      ApiService.joinVibeRoom(widget.room!.id);
    }
    _initPartnersAndAudio();
    _auraCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);

    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  void _startCountdown() {
    if (_timer != null) return;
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

  Future<void> _initPartnersAndAudio() async {
    final live = await ApiService.getDiscoveryFeed();
    if (mounted && live != null && live.isNotEmpty) {
      setState(() => _partners = live);
    }
    await _connectBlindAudio();
  }

  Future<void> _connectBlindAudio() async {
    try {
      final micStatus = await Permission.microphone.request();
      if (!micStatus.isGranted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.obsidianCard,
            content: Text(
              'Microphone permission is needed to talk in Blind Room.',
              style: TextStyle(color: AppColors.textPrimary),
            ),
          ),
        );
      }

      final cfg = await ZegoService.loadConfig();
      _myZegoUserId = cfg.userId;

      await ZegoUIKit().init(appID: cfg.appId, appSign: cfg.appSign);
      ZegoUIKit().login(cfg.userId, cfg.userName);

      // Attach listeners BEFORE joining so initial peer list is never missed
      await _zegoUserSub?.cancel();
      _zegoUserSub = ZegoUIKit().getUserListStream().listen(_syncRoomUsers);

      await _zegoCmdSub?.cancel();
      _zegoCmdSub =
          ZegoUIKit().getInRoomCommandReceivedStream().listen(_onRoomCommand);

      final callId =
          ZegoService.blindRoomCallId(widget.room?.id ?? 'lounge');
      await ZegoUIKit().joinRoom(callId);
      ZegoUIKit().turnCameraOn(false);
      ZegoUIKit().turnMicrophoneOn(!_micMuted && micStatus.isGranted);
      ZegoUIKit().setAudioOutputToSpeaker(true);
      _zegoJoined = true;

      // Immediate sync + periodic fallback in case a stream event was missed
      _syncRoomUsers(ZegoUIKit().getAllUsers());
      _roomSyncTimer?.cancel();
      _roomSyncTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (mounted && _zegoJoined) {
          _syncRoomUsers(ZegoUIKit().getAllUsers());
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.obsidianCard,
            content: Text(
              'Audio room connection issue: $e',
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ),
        );
      }
    }
  }

  void _syncRoomUsers(List<ZegoUIKitUser> users) {
    if (!mounted) return;
    final myId = _myZegoUserId;
    final remoteUsers = users
        .where((u) => myId == null || u.id != myId)
        .toList();
    final hasRemote = remoteUsers.isNotEmpty;
    final names = users
        .map((u) => u.name.trim())
        .where((n) => n.isNotEmpty)
        .toList();

    final nextRemoteId = hasRemote ? remoteUsers.first.id : null;
    if (nextRemoteId != null && _fetchedRemoteId != nextRemoteId) {
      _fetchedRemoteId = nextRemoteId;
      _fetchRemoteProfile(nextRemoteId);
    }

    setState(() {
      _liveRoomCount = users.isNotEmpty ? users.length : 1;
      _liveRoomNames = names;
      _remoteZegoUserId = nextRemoteId;
      _remoteZegoUserName = hasRemote ? remoteUsers.first.name.trim() : null;
      if (hasRemote && !_partnerConnected) {
        _partnerConnected = true;
        HapticFeedback.mediumImpact();
        _startCountdown();
      } else if (!hasRemote && _partnerConnected) {
        _partnerConnected = false;
        _remoteReveal = false;
        _myReveal = false;
        _bothRevealed = false;
        _remoteProfile = null;
        _fetchedRemoteId = null;
        _timer?.cancel();
        _timer = null;
      }
    });
  }

  Future<void> _fetchRemoteProfile(String remoteId) async {
    final profile = await ApiService.getProfileById(remoteId);
    if (!mounted || profile == null) return;
    if (_remoteZegoUserId == remoteId) {
      setState(() => _remoteProfile = profile);
    }
  }

  void _onRoomCommand(ZegoInRoomCommandReceivedData event) {
    if (!mounted) return;
    try {
      final decoded = jsonDecode(event.command);
      if (decoded is Map<String, dynamic> &&
          decoded['type'] == 'reveal' &&
          decoded['from'] != _myZegoUserId) {
        setState(() => _remoteReveal = true);
        if (_myReveal && !_bothRevealed) {
          _completeMutualReveal();
        }
      }
    } catch (_) {}
  }

  Future<void> _leaveBlindAudio() async {
    _roomSyncTimer?.cancel();
    _roomSyncTimer = null;
    await _zegoUserSub?.cancel();
    _zegoUserSub = null;
    await _zegoCmdSub?.cancel();
    _zegoCmdSub = null;
    if (!_zegoJoined) return;
    _zegoJoined = false;
    try {
      await ZegoUIKit().leaveRoom();
    } catch (_) {}
  }

  @override
  void dispose() {
    _leaveBlindAudio();
    if (widget.room != null) {
      ApiService.leaveVibeRoom(widget.room!.id);
    }
    _timer?.cancel();
    _auraCtrl.dispose();
    _breathCtrl.dispose();
    super.dispose();
  }

  String get _clock {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  VerifiedProfile get _currentPartner {
    if (_remoteProfile != null) {
      return _remoteProfile!;
    }
    if (_remoteZegoUserId != null) {
      for (final p in _partners) {
        if (ZegoService.cleanId(p.id) == _remoteZegoUserId) {
          return p;
        }
      }
      return VerifiedProfile(
        id: _remoteZegoUserId!,
        name: (_remoteZegoUserName != null && _remoteZegoUserName!.isNotEmpty)
            ? _remoteZegoUserName!
            : 'Vivr Member',
        age: 24,
        city: 'Blind Vibe Room',
        vibePrompt: _currentPrompt,
        sharedVibe: 'Blind Vibe Room',
        photos: const [],
        voiceTag: '0:24',
      );
    }
    return VerifiedProfile(
      id: 'waiting',
      name: 'Partner',
      age: 24,
      city: 'Blind Vibe Room',
      vibePrompt: _currentPrompt,
      sharedVibe: 'Blind Vibe Room',
      photos: const [],
      voiceTag: '0:00',
    );
  }

  String get _currentPrompt {
    return _prompts[_partnerIndex % _prompts.length];
  }

  void _handleReveal() {
    if (!_isVideoUnlocked || _myReveal || _bothRevealed) return;
    if (!_partnerConnected || _remoteZegoUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.obsidianCard,
          content: Text(
            'Waiting for your partner to join the room first.',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _myReveal = true);

    ZegoUIKit().sendInRoomCommand(
      jsonEncode({'type': 'reveal', 'from': _myZegoUserId}),
      [],
    );

    if (_remoteReveal) {
      _completeMutualReveal();
    }
  }

  Future<void> _completeMutualReveal() async {
    if (!mounted || _bothRevealed) return;
    HapticFeedback.heavyImpact();
    setState(() => _bothRevealed = true);
    await _startVideoCall();
  }

  void _nextSpark() {
    HapticFeedback.lightImpact();
    _timer?.cancel();
    _timer = null;
    setState(() {
      _partnerIndex++;
      _secondsLeft = 120;
      _partnerConnected = false;
      _myReveal = false;
      _remoteReveal = false;
      _bothRevealed = false;
      _addedToChat = false;
      _remoteZegoUserId = null;
      _remoteZegoUserName = null;
    });
    _leaveBlindAudio().then((_) => _connectBlindAudio());
  }

  void _addAndGoToChat() {
    final partner = _currentPartner;
    widget.onMutualChatAdded?.call(partner);
    Navigator.of(context).pop();
    widget.onOpenChats?.call();
  }

  Future<void> _startVideoCall() async {
    final partner = _currentPartner;
    final sharedCallId = ZegoService.blindVideoCallId(
      widget.room?.id ?? 'lounge',
      _myZegoUserId ?? '',
      _remoteZegoUserId,
    );
    await _leaveBlindAudio();
    if (!mounted) return;
    await Navigator.of(context).push(
      VivrCurves.route(VideoCallScreen(
        profile: partner,
        customCallId: sharedCallId,
        onMutualChatAdded: widget.onMutualChatAdded,
        onOpenChats: widget.onOpenChats,
      )),
    );
    if (mounted) {
      _connectBlindAudio();
    }
  }

  @override
  Widget build(BuildContext context) {
    final partner = _currentPartner;
    final prompt = _currentPrompt;
    final roomTitle = widget.room?.title ?? 'Blind Vibe Room';

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Soft slow-breathing Rose-to-Violet ambient aura in the center ──
          AnimatedBuilder(
            animation: _auraCtrl,
            builder: (_, __) {
              final t = _auraCtrl.value;
              return CustomPaint(
                painter: _CenterAuraPainter(t: t),
                size: Size.infinite,
              );
            },
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                children: [
                  // ── Top Bar: Minimal Pill + Countdown + Audio/Blur indicator ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Exit / Back
                      VelvetPress(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.glassFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: AppColors.textPrimary, size: 16),
                        ),
                      ),

                      // Minimal central status pill (timer cannot be skipped)
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: GradientBorderContainer(
                            borderRadius: 22,
                            strokeWidth: 1,
                            fillColor: AppColors.obsidianCard,
                            gradient: LinearGradient(colors: [
                              AppColors.roseGold.withValues(alpha: 0.55),
                              AppColors.electricViolet.withValues(alpha: 0.55),
                            ]),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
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
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    '$roomTitle • $_clock',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Subtle Audio / Soft Blur indicator
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.glassFill,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _bothRevealed
                                  ? Icons.videocam_rounded
                                  : Icons.blur_on_rounded,
                              color: _bothRevealed
                                  ? AppColors.success
                                  : AppColors.electricViolet,
                              size: 15,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _bothRevealed ? 'Video' : 'Blind Audio',
                              style: TextStyle(
                                color: _bothRevealed
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),
                  // ── Live Inside-Room Participants Strip ──
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.glassFill,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _partnerConnected
                              ? AppColors.success.withValues(alpha: 0.45)
                              : AppColors.glassBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _partnerConnected
                                  ? AppColors.success
                                  : AppColors.electricViolet,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              _partnerConnected
                                  ? '$_liveRoomCount in room${_liveRoomNames.isNotEmpty ? ' • ${_liveRoomNames.join(', ')}' : ''}'
                                  : '$_liveRoomCount in room • Waiting for partner to join',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Centerpiece (No Clear Photo Yet vs Revealed Match Card) ──
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 460),
                          switchInCurve: VivrCurves.velvet,
                          switchOutCurve: Curves.easeOut,
                          child: _bothRevealed
                              ? _RevealedMatchCard(
                                  key: ValueKey('revealed-${partner.id}'),
                                  partner: partner,
                                  addedToChat: _addedToChat,
                                  onStartVideo: _startVideoCall,
                                  onAddChat: () {
                                    HapticFeedback.heavyImpact();
                                    setState(() => _addedToChat = true);
                                    widget.onMutualChatAdded?.call(partner);
                                  },
                                  onGoToChat: _addAndGoToChat,
                                )
                              : _AuraCoreView(
                                  key: ValueKey('blind-aura-${partner.id}'),
                                  breathAnimation: _breathCtrl,
                                  partnerPhoto: partner.photos.isNotEmpty
                                      ? partner.photos.first
                                      : null,
                                  micMuted: _micMuted,
                                  myReveal: _myReveal,
                                  isVideoUnlocked: _isVideoUnlocked,
                                  clock: _clock,
                                  prompt: prompt,
                                ),
                        ),
                      ),
                    ),
                  ),

                  // ── Bottom Controls (Clean & Intentional) ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Pass / Next (×): Subtle dark glass circle
                      _RoundGlassControl(
                        icon: Icons.close_rounded,
                        tooltip: 'Next Spark',
                        onTap: _nextSpark,
                      ),

                      const SizedBox(width: 20),

                      // Mutual Reveal / Video Call Action
                      Expanded(
                        child: _bothRevealed
                            ? VelvetGradientButton(
                                label: 'Start HD Video Call',
                                icon: Icons.videocam_rounded,
                                height: 56,
                                onTap: _startVideoCall,
                              )
                            : (_isVideoUnlocked
                                ? VelvetPress(
                                    onTap: _myReveal ? null : _handleReveal,
                                    child: Container(
                                      height: 56,
                                      decoration: BoxDecoration(
                                        gradient: _myReveal
                                            ? null
                                            : AppColors.primaryGradientHorizontal,
                                        color: _myReveal
                                            ? AppColors.obsidianCard
                                            : null,
                                        borderRadius: BorderRadius.circular(20),
                                        border: _myReveal
                                            ? Border.all(
                                                color: AppColors.glassBorder)
                                            : null,
                                        boxShadow: _myReveal
                                            ? null
                                            : [
                                                BoxShadow(
                                                  color: AppColors.electricViolet
                                                      .withValues(alpha: 0.35),
                                                  blurRadius: 20,
                                                  offset: const Offset(0, 6),
                                                ),
                                              ],
                                      ),
                                      alignment: Alignment.center,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            _myReveal
                                                ? Icons.hourglass_top_rounded
                                                : Icons.videocam_rounded,
                                            color: _myReveal
                                                ? AppColors.textMuted
                                                : AppColors.obsidian,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _myReveal
                                                ? 'Waiting for ${partner.name}...'
                                                : 'Mutual Video Reveal',
                                            style: TextStyle(
                                              color: _myReveal
                                                  ? AppColors.textSecondary
                                                  : AppColors.obsidian,
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : VelvetPress(
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: AppColors.obsidianCard,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            side: const BorderSide(
                                                color: AppColors.glassBorder),
                                          ),
                                          content: Text(
                                            'Blind audio spark active. Video unlocks after 2 minutes ($_clock remaining).',
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 13,
                                            ),
                                          ),
                                          duration:
                                              const Duration(milliseconds: 1800),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      height: 56,
                                      decoration: BoxDecoration(
                                        color: AppColors.obsidianCard,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: AppColors.glassBorder,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.lock_clock_outlined,
                                            color: AppColors.textMuted,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _partnerConnected
                                                ? 'Video in $_clock'
                                                : 'Waiting for partner…',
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
                                  )),
                      ),

                      const SizedBox(width: 20),

                      // Mute Mic: Clean dark glass circle toggle
                      _RoundGlassControl(
                        icon: _micMuted
                            ? Icons.mic_off_rounded
                            : Icons.mic_none_rounded,
                        active: !_micMuted,
                        tooltip: _micMuted ? 'Unmute' : 'Mute',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          final nextMuted = !_micMuted;
                          setState(() => _micMuted = nextMuted);
                          ZegoUIKit().turnMicrophoneOn(!nextMuted);
                        },
                      ),
                    ],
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

class _AuraCoreView extends StatelessWidget {
  final Animation<double> breathAnimation;
  final String? partnerPhoto;
  final bool micMuted;
  final bool myReveal;
  final bool isVideoUnlocked;
  final String clock;
  final String prompt;

  const _AuraCoreView({
    super.key,
    required this.breathAnimation,
    required this.partnerPhoto,
    required this.micMuted,
    required this.myReveal,
    required this.isVideoUnlocked,
    required this.clock,
    required this.prompt,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Sleek circular Aura Core with soft-blurred partner photo + soundwave bars
        AnimatedBuilder(
          animation: breathAnimation,
          builder: (_, __) {
            final breath = breathAnimation.value;
            final coreSize = 178.0 + (breath * 14.0);
            return Container(
              width: coreSize,
              height: coreSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.roseGold.withValues(alpha: 0.18 + breath * 0.10),
                    AppColors.electricViolet
                        .withValues(alpha: 0.14 + breath * 0.08),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.65, 1.0],
                ),
                border: Border.all(
                  color: AppColors.electricViolet
                      .withValues(alpha: 0.25 + breath * 0.15),
                  width: 1.2,
                ),
              ),
              alignment: Alignment.center,
              child: Container(
                width: 126,
                height: 126,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF121118),
                  border: Border.all(
                    color: AppColors.roseGold.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (partnerPhoto != null && partnerPhoto!.isNotEmpty)
                      ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: VivrPhoto(partnerPhoto, fit: BoxFit.cover),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              AppColors.roseGold.withValues(alpha: 0.28),
                              AppColors.electricViolet.withValues(alpha: 0.22),
                              const Color(0xFF121118),
                            ],
                          ),
                        ),
                      ),
                    Container(color: Colors.black.withValues(alpha: 0.32)),
                    Center(
                      child: _BreathingSoundwaveBars(
                        t: breath,
                        muted: micMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 32),

        // Shared Vibe Prompt card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Column(
            children: [
              const Text(
                'SHARED VIBE PROMPT',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '“$prompt”',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Dynamic status tag (locked vs 2-min complete vs reveal ready)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              myReveal
                  ? Icons.hourglass_empty_rounded
                  : (isVideoUnlocked
                      ? Icons.lock_open_rounded
                      : Icons.lock_clock_outlined),
              color: myReveal
                  ? AppColors.roseGold
                  : (isVideoUnlocked ? AppColors.success : AppColors.textMuted),
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              myReveal
                  ? 'Your reveal is ready • Waiting for mutual tap'
                  : (isVideoUnlocked
                      ? '2-Min Audio Complete • Video Unlocked'
                      : 'Blind audio spark • Video unlocks in $clock'),
              style: TextStyle(
                color: myReveal
                    ? AppColors.roseGold
                    : (isVideoUnlocked
                        ? AppColors.success
                        : AppColors.textMuted),
                fontSize: 12,
                fontWeight: isVideoUnlocked ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RevealedMatchCard extends StatelessWidget {
  final VerifiedProfile partner;
  final bool addedToChat;
  final VoidCallback onStartVideo;
  final VoidCallback onAddChat;
  final VoidCallback onGoToChat;

  const _RevealedMatchCard({
    super.key,
    required this.partner,
    required this.addedToChat,
    required this.onStartVideo,
    required this.onAddChat,
    required this.onGoToChat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 295,
      decoration: BoxDecoration(
        color: AppColors.obsidianCard,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.success.withValues(alpha: 0.15),
            blurRadius: 30,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1.05,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VivrPhoto(
                    partner.photos.isNotEmpty ? partner.photos.first : null,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0xDD0B0B0F),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xCC111117),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded,
                              color: AppColors.success, size: 13),
                          SizedBox(width: 5),
                          Text(
                            'Mutual Video Reveal!',
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 11,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                children: [
                  Text(
                    '${partner.name}, ${partner.age}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${partner.city} • ${partner.sharedVibe}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Option to Add to Chats / Open Chat
                  VelvetPress(
                    onTap: addedToChat ? onGoToChat : onAddChat,
                    child: Container(
                      height: 44,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: addedToChat
                            ? AppColors.success.withValues(alpha: 0.16)
                            : AppColors.glassFill,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: addedToChat
                              ? AppColors.success.withValues(alpha: 0.5)
                              : AppColors.roseGold.withValues(alpha: 0.4),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            addedToChat
                                ? Icons.chat_bubble_rounded
                                : Icons.favorite_rounded,
                            color: addedToChat
                                ? AppColors.success
                                : AppColors.roseGold,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            addedToChat
                                ? 'Added! Open Chat'
                                : 'Add ${partner.name} to Chats',
                            style: TextStyle(
                              color: addedToChat
                                  ? AppColors.success
                                  : AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Share Vibe Card (Rose-to-Violet gradient button)
                  VelvetPress(
                    onTap: () => VibeShareCardSheet.show(
                      context,
                      partner: partner,
                    ),
                    child: Container(
                      height: 44,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradientHorizontal,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.ios_share_rounded,
                            color: AppColors.obsidian,
                            size: 16,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Share Vibe Card',
                            style: TextStyle(
                              color: AppColors.obsidian,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _BreathingSoundwaveBars extends StatelessWidget {
  final double t;
  final bool muted;
  const _BreathingSoundwaveBars({required this.t, required this.muted});

  @override
  Widget build(BuildContext context) {
    const barCount = 11;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(barCount, (i) {
        final dist = (i - barCount / 2).abs();
        final base = (1.0 - (dist / (barCount / 2))).clamp(0.2, 1.0);
        final dynamicH = muted
            ? 4.0
            : (12.0 + (math.sin(t * math.pi + i * 0.5).abs() * 26.0 * base));

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: 3.5,
          height: dynamicH,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: muted
                ? null
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.roseGold, AppColors.electricViolet],
                  ),
            color: muted ? AppColors.textMuted.withValues(alpha: 0.4) : null,
          ),
        );
      }),
    );
  }
}

class _RoundGlassControl extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final String tooltip;

  const _RoundGlassControl({
    required this.icon,
    required this.onTap,
    this.active = true,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: onTap,
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.glassFill,
          border: Border.all(
            color: active
                ? AppColors.glassBorder
                : AppColors.error.withValues(alpha: 0.4),
          ),
        ),
        child: Icon(
          icon,
          color: active ? AppColors.textPrimary : AppColors.error,
          size: 22,
        ),
      ),
    );
  }
}

class _CenterAuraPainter extends CustomPainter {
  final double t;
  _CenterAuraPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.42);
    final radius = size.width * (0.42 + t * 0.08);

    final paintRose = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.roseGold.withValues(alpha: 0.16 + t * 0.06),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final paintViolet = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.electricViolet.withValues(alpha: 0.14 + (1 - t) * 0.06),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
          center: Offset(center.dx + 20 * (t - 0.5), center.dy + 15),
          radius: radius * 1.1));

    canvas.drawCircle(center, radius, paintRose);
    canvas.drawCircle(center, radius * 1.1, paintViolet);
  }

  @override
  bool shouldRepaint(covariant _CenterAuraPainter old) => old.t != t;
}
