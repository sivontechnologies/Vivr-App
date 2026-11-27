import 'package:flutter/material.dart';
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
                  widget.profile.photos.first,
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
          ..turnOnCameraWhenJoining = false)
        : (ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
          ..turnOnCameraWhenJoining = true
          ..turnOnMicrophoneWhenJoining = true);

    return ZegoUIKitPrebuiltCall(
      appID: cfg.appId,
      appSign: cfg.appSign,
      userID: cfg.userId,
      userName: cfg.userName,
      callID: callId,
      config: prebuiltConfig,
    );
  }
}
