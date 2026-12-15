import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/services/zego_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

/// Real-time 1-on-1 HD Video Date (or Blind Audio Call when [audioOnly] is true)
/// powered by ZEGOCLOUD UIKit Prebuilt Call.
class VideoCallScreen extends StatefulWidget {
  final VerifiedProfile profile;
  final ValueChanged<VerifiedProfile>? onMutualChatAdded;
  final VoidCallback? onOpenChats;
  final bool audioOnly;
  final String? customCallId;

  const VideoCallScreen({
    super.key,
    required this.profile,
    this.onMutualChatAdded,
    this.onOpenChats,
    this.audioOnly = false,
    this.customCallId,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  ZegoConfigData? _config;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initZego();
  }

  Future<void> _initZego() async {
    try {
      final permissions = widget.audioOnly
          ? [Permission.microphone]
          : [Permission.camera, Permission.microphone];
      await permissions.request();
      final cfg = await ZegoService.loadConfig();
      if (!mounted) return;
      setState(() => _config = cfg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not connect call: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _config;
    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.obsidian,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.videocam_off_rounded,
                    color: AppColors.roseGold, size: 42),
                const SizedBox(height: 14),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (cfg == null) {
      return Scaffold(
        backgroundColor: AppColors.obsidian,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: VivrPhoto(
                  widget.profile.photos.isNotEmpty
                      ? widget.profile.photos.first
                      : null,
                  width: 96,
                  height: 96,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                widget.audioOnly
                    ? 'Connecting Blind Vibe with ${widget.profile.name}...'
                    : 'Starting HD Video Date with ${widget.profile.name}...',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              const CircularProgressIndicator(color: AppColors.roseGold),
            ],
          ),
        ),
      );
    }

    final callId = widget.customCallId ??
        ZegoService.deterministicDateCallId(cfg.userId, widget.profile.id);

    final prebuiltConfig = widget.audioOnly
        ? (ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall()
          ..turnOnCameraWhenJoining = false
          ..turnOnMicrophoneWhenJoining = true
          ..duration.isVisible = true
          ..bottomMenuBar.backgroundColor = const Color(0xE612101A)
          ..bottomMenuBar.hideAutomatically = false
          ..bottomMenuBar.buttons = [
            ZegoCallMenuBarButtonName.toggleMicrophoneButton,
            ZegoCallMenuBarButtonName.hangUpButton,
            ZegoCallMenuBarButtonName.switchAudioOutputButton,
          ])
        : (ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
          ..turnOnCameraWhenJoining = true
          ..turnOnMicrophoneWhenJoining = true
          ..useSpeakerWhenJoining = true
          ..duration.isVisible = true
          ..audioVideoView.useVideoViewAspectFill = true
          ..topMenuBar.isVisible = true
          ..topMenuBar.backgroundColor = const Color(0x9912101A)
          ..topMenuBar.hideAutomatically = false
          ..topMenuBar.buttons = [
            ZegoCallMenuBarButtonName.switchCameraButton,
            ZegoCallMenuBarButtonName.switchAudioOutputButton,
          ]
          ..bottomMenuBar.isVisible = true
          ..bottomMenuBar.backgroundColor = const Color(0xE612101A)
          ..bottomMenuBar.hideAutomatically = false
          ..bottomMenuBar.hideByClick = false
          ..bottomMenuBar.buttons = [
            ZegoCallMenuBarButtonName.toggleMicrophoneButton,
            ZegoCallMenuBarButtonName.toggleCameraButton,
            ZegoCallMenuBarButtonName.hangUpButton,
            ZegoCallMenuBarButtonName.switchCameraButton,
            ZegoCallMenuBarButtonName.switchAudioOutputButton,
          ]);

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ZegoUIKitPrebuiltCall(
            appID: cfg.appId,
            appSign: cfg.appSign,
            userID: cfg.userId,
            userName: cfg.userName,
            callID: callId,
            config: prebuiltConfig,
          ),
          // Vivr Premium Top Partner Pill
          Positioned(
            top: 0,
            left: 16,
            child: SafeArea(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xCC12101A),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppColors.roseGold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipOval(
                        child: VivrPhoto(
                          widget.profile.photos.isNotEmpty
                              ? widget.profile.photos.first
                              : null,
                          width: 24,
                          height: 24,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.profile.name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradientHorizontal,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.audioOnly ? 'BLIND' : 'HD',
                          style: const TextStyle(
                            color: AppColors.obsidian,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
