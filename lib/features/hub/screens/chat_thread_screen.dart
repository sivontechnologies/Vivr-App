import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/subscription_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:vivr/features/hub/screens/video_call_screen.dart';
import 'package:vivr/features/hub/state/chat_store.dart';
import 'package:vivr/features/hub/widgets/date_voucher_sheet.dart';
import 'package:vivr/features/hub/widgets/vibe_share_card_sheet.dart';
import 'package:vivr/features/hub/widgets/vivr_paywall_sheet.dart';

class ChatThreadScreen extends StatefulWidget {
  final ChatStore store;
  final ChatThread thread;
  const ChatThreadScreen({super.key, required this.store, required this.thread});

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final bool _typing = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.store.setOpenThread(widget.thread);
      widget.store.loadMessages(widget.thread);
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) widget.store.loadMessages(widget.thread);
    });
  }

  @override
  void dispose() {
    widget.store.setOpenThread(null);
    _pollTimer?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: VivrCurves.velvet,
        );
      }
    });
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    _ctrl.clear();
    widget.store.send(widget.thread, text);
    _toBottom();
  }

  void _sendCoffeeInvite() {
    HapticFeedback.mediumImpact();
    widget.store.sendCoffeeInvite(widget.thread);
    setState(() {});
    _toBottom();
  }

  void _startVideo() {
    HapticFeedback.mediumImpact();
    final ent = SubscriptionService.instance.entitlements;
    if (ent.effectiveTier == 'free' && widget.thread.messages.length < 2) {
      VivrPaywallSheet.show(
        context,
        initialPlanId: 'vip_monthly',
        reason:
            'Free plan unlocks HD Video Dates after mutual conversation. Upgrade to Vivr Club or VIP Club for direct HD Video Dates.',
      );
      return;
    }
    Navigator.of(context).push(
      VivrCurves.route(VideoCallScreen(profile: widget.thread.profile)),
    );
  }

  void _pickAndSendPhoto() {
    HapticFeedback.lightImpact();
    final picker = ImagePicker();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.obsidianCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: AppColors.roseGold),
                title: const Text('Send from Gallery',
                    style: TextStyle(color: AppColors.textPrimary)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picked = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 85,
                    maxWidth: 1600,
                  );
                  if (picked != null && mounted) {
                    await widget.store.sendPhoto(widget.thread, picked.path);
                    _toBottom();
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: AppColors.textPrimary),
                title: const Text('Take a Photo',
                    style: TextStyle(color: AppColors.textPrimary)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picked = await picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 85,
                    maxWidth: 1600,
                  );
                  if (picked != null && mounted) {
                    await widget.store.sendPhoto(widget.thread, picked.path);
                    _toBottom();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmSafetyAction({
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.obsidianCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              confirmLabel,
              style: TextStyle(
                color: destructive ? AppColors.error : AppColors.roseGold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    return result == true;
  }

  void _showSafetyOptions() {
    HapticFeedback.lightImpact();
    final p = widget.thread.profile;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.obsidianCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottomNav = MediaQuery.of(ctx).viewPadding.bottom;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, bottomNav > 0 ? 14 : 24),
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
                const SizedBox(height: 16),
                Text(
                  'Safety & Match • ${p.name}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                _SafetyOptionRow(
                  icon: Icons.auto_awesome_rounded,
                  title: 'View & Share Vibe Card',
                  subtitle: 'Generate your verified Vibe Sync story card',
                  color: AppColors.roseGold,
                  onTap: () {
                    Navigator.pop(ctx);
                    VibeShareCardSheet.show(context, partner: p);
                  },
                ),
                const SizedBox(height: 8),
                _SafetyOptionRow(
                  icon: Icons.link_off_rounded,
                  title: 'Unmatch & Remove ${p.name}',
                  subtitle: 'Closes chat & removes from Sparks',
                  color: AppColors.textPrimary,
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirmed = await _confirmSafetyAction(
                      title: 'Remove ${p.name}?',
                      message:
                          '${p.name} will be removed from your active chats and Sparks.',
                      confirmLabel: 'Remove',
                    );
                    if (!confirmed) return;
                    if (widget.thread.id != null) {
                      await ApiService.unmatchThread(widget.thread.id!);
                    }
                    await ApiService.removeUser(p.id);
                    widget.store.removeThread(widget.thread);
                    if (mounted) Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: 8),
                _SafetyOptionRow(
                  icon: Icons.flag_outlined,
                  title: 'Report & Block ${p.name}',
                  subtitle: 'Report inappropriate conduct & block immediately',
                  color: AppColors.roseGold,
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirmed = await _confirmSafetyAction(
                      title: 'Report & Block ${p.name}?',
                      message:
                          '${p.name} will be reported and moved to Blocked Users in Settings.',
                      confirmLabel: 'Report & Block',
                      destructive: true,
                    );
                    if (!confirmed) return;
                    await ApiService.reportUser(
                      p.id,
                      'Inappropriate behavior',
                      alsoBlock: true,
                    );
                    widget.store.removeThread(widget.thread);
                    if (mounted) Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: 8),
                _SafetyOptionRow(
                  icon: Icons.block_rounded,
                  title: 'Block ${p.name}',
                  subtitle: 'Move to Blocked Users in Settings',
                  color: AppColors.error,
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirmed = await _confirmSafetyAction(
                      title: 'Block ${p.name}?',
                      message:
                          'They cannot message or see you. You can unblock or remove them later in Settings -> Blocked Users.',
                      confirmLabel: 'Block',
                      destructive: true,
                    );
                    if (!confirmed) return;
                    await ApiService.blockUser(p.id);
                    widget.store.removeThread(widget.thread);
                    if (mounted) Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final p = widget.thread.profile;
        final msgs = widget.thread.messages;

        return Scaffold(
          backgroundColor: AppColors.obsidian,
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: [
              // Subtle ambient velvet glow behind the chat canvas
              Positioned(
                top: 90,
                right: -60,
                child: IgnorePointer(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.roseGold.withValues(alpha: 0.09),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 120,
                left: -70,
                child: IgnorePointer(
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.electricViolet.withValues(alpha: 0.10),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
              children: [
            // Luxury Editorial Top Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: BoxDecoration(
                color: const Color(0xFF101016),
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.glassBorder.withValues(alpha: 0.75),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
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
                      child: const Icon(Icons.chevron_left_rounded,
                          color: AppColors.textPrimary, size: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 42,
                    height: 42,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.roseGold.withValues(alpha: 0.6),
                          AppColors.electricViolet.withValues(alpha: 0.6),
                        ],
                      ),
                    ),
                    child: ClipOval(
                      child: VivrPhoto(p.primaryPhoto, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                p.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(Icons.verified_rounded,
                                color: AppColors.roseGold, size: 15),
                          ],
                        ),
                        Text(
                          _typing ? 'typing…' : '${p.city} • Verified',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  VelvetPress(
                    onTap: _startVideo,
                    child: GradientBorderContainer(
                      borderRadius: 20,
                      strokeWidth: 1,
                      fillColor: AppColors.obsidianCard,
                      gradient: LinearGradient(colors: [
                        AppColors.roseGold.withValues(alpha: 0.7),
                        AppColors.electricViolet.withValues(alpha: 0.7),
                      ]),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.videocam_outlined,
                              color: AppColors.textPrimary, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Video',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  VelvetPress(
                    onTap: _showSafetyOptions,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.glassFill,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: const Icon(
                        Icons.more_vert_rounded,
                        color: AppColors.textSecondary,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Ephemeral Privacy Pill (6-hour seen auto-delete)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      color: AppColors.textMuted,
                      size: 13,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Seen messages auto-delete after 6h',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Messages
            Expanded(
              child: msgs.isEmpty && !_typing
                  ? _EmptyVibeSparkView(
                      partnerName: p.name,
                      sharedVibe: p.sharedVibe,
                      onSelectOpener: (text) {
                        HapticFeedback.lightImpact();
                        widget.store.send(widget.thread, text, mine: true);
                        _toBottom();
                      },
                    )
                  : ListView.builder(
                controller: _scroll,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                itemCount: msgs.length + (_typing ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == msgs.length) {
                    return const _Bubble(text: '•  •  •', mine: false);
                  }
                  if (msgs[i].invite != null) {
                    final inv = msgs[i].invite!;
                    return _InviteBubble(
                      key: ValueKey('${widget.thread.profile.id}-$i'),
                      partnerName: p.name,
                      mine: msgs[i].mine,
                      accepted: inv.accepted,
                      onAccept: () {
                        HapticFeedback.heavyImpact();
                        widget.store.acceptCoffeeInvite(widget.thread, inv);
                      },
                      onViewVoucher: () => DateVoucherSheet.show(
                        context,
                        p,
                        onTimeSuggested: (time) {
                          widget.store.send(
                            widget.thread,
                            "Let's meet at Noir Roastery ($time)!",
                            mine: true,
                          );
                          _toBottom();
                        },
                      ),
                    );
                  }
                  if (msgs[i].isImage) {
                    return _PhotoBubble(
                      key: ValueKey('${widget.thread.profile.id}-img-$i'),
                      imageSource: msgs[i].imageSource,
                      mine: msgs[i].mine,
                    );
                  }
                  final msg = msgs[i];
                  return GestureDetector(
                    onLongPress: (msg.mine && !msg.isDeleted)
                        ? () async {
                            HapticFeedback.mediumImpact();
                            final confirmed = await _confirmSafetyAction(
                              title: 'Delete message?',
                              message:
                                  'This message will be deleted for both of you.',
                              confirmLabel: 'Delete',
                              destructive: true,
                            );
                            if (confirmed) {
                              await widget.store.deleteMessage(
                                widget.thread,
                                msg,
                              );
                            }
                          }
                        : null,
                    child: _Bubble(
                      key: ValueKey(
                          '${widget.thread.profile.id}-$i-${msg.isDeleted}'),
                      text: msg.text,
                      mine: msg.mine,
                    ),
                  );
                },
              ),
            ),

            // Coffee Date invite button (sends an invite message to partner)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Builder(builder: (context) {
                final invite = widget.store.coffeeInviteOf(widget.thread);
                final pending = invite != null && !invite.accepted;
                final done = invite != null && invite.accepted;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: pending
                      ? null
                      : (done
                          ? () => DateVoucherSheet.show(
                              context,
                              p,
                              onTimeSuggested: (time) {
                                widget.store.send(
                                  widget.thread,
                                  "Let's meet at Noir Roastery ($time)!",
                                  mine: true,
                                );
                                _toBottom();
                              },
                            )
                          : _sendCoffeeInvite),
                  child: GradientBorderContainer(
                    borderRadius: 18,
                    strokeWidth: 1,
                    fillColor: AppColors.obsidianCard,
                    gradient: LinearGradient(colors: [
                      AppColors.roseGold.withValues(alpha: done ? 0.9 : 0.55),
                      AppColors.electricViolet
                          .withValues(alpha: done ? 0.9 : 0.55),
                    ]),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          done
                              ? Icons.check_circle_outline_rounded
                              : Icons.local_cafe_outlined,
                          color: done
                              ? AppColors.success
                              : AppColors.roseGold,
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          done
                              ? 'Coffee Date confirmed • View Voucher'
                              : (pending
                                  ? 'Invite sent • Waiting for ${p.name}'
                                  : 'Invite for Coffee Date'),
                          style: TextStyle(
                            color: pending
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),

            // Composer
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  VelvetPress(
                    onTap: _pickAndSendPhoto,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.obsidianCard,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: const Icon(
                        Icons.photo_outlined,
                        color: AppColors.roseGold,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.obsidianCard,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        onSubmitted: (_) => _send(),
                        style: const TextStyle(
                            color: AppColors.textPrimary, fontSize: 14.5),
                        cursorColor: AppColors.roseGold,
                        decoration: const InputDecoration(
                          hintText: 'Say something real…',
                          hintStyle: TextStyle(color: AppColors.textMuted),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  VelvetPress(
                    onTap: _send,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.primaryGradient,
                      ),
                      child: const Icon(Icons.arrow_upward_rounded,
                          color: AppColors.obsidian, size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
            ],
          ),
        );
      },
    );
  }
}

class _InviteBubble extends StatelessWidget {
  final String partnerName;
  final bool mine;
  final bool accepted;
  final VoidCallback onAccept;
  final VoidCallback onViewVoucher;
  const _InviteBubble({
    super.key,
    required this.partnerName,
    required this.mine,
    required this.accepted,
    required this.onAccept,
    required this.onViewVoucher,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: VivrCurves.velvet,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          width: MediaQuery.of(context).size.width * 0.74,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              const Color(0xFF2A1728),
              AppColors.electricViolet.withValues(alpha: 0.28),
            ]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: (accepted ? AppColors.success : AppColors.roseGold)
                  .withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    accepted
                        ? Icons.check_circle_outline_rounded
                        : Icons.local_cafe_outlined,
                    color: accepted ? AppColors.success : AppColors.roseGold,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    accepted ? 'Coffee Date confirmed' : 'Coffee Date invite',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                accepted
                    ? 'Confirmed! Your complimentary coffee voucher is ready.'
                    : (mine
                        ? 'Waiting for $partnerName to accept…'
                        : '$partnerName invited you for a coffee date.'),
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12.5),
              ),
              if (!accepted && !mine) ...[
                const SizedBox(height: 10),
                VelvetPress(
                  onTap: onAccept,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradientHorizontal,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Accept Coffee Date',
                      style: TextStyle(
                        color: AppColors.obsidian,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
              if (accepted) ...[
                const SizedBox(height: 10),
                VelvetPress(
                  onTap: onViewVoucher,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradientHorizontal,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'View Voucher',
                      style: TextStyle(
                        color: AppColors.obsidian,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SafetyOptionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _SafetyOptionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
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

class _Bubble extends StatelessWidget {
  final String text;
  final bool mine;
  const _Bubble({super.key, required this.text, required this.mine});

  @override
  Widget build(BuildContext context) {
    final isDeleted = text == ChatStore.deletedMarker;
    if (isDeleted) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.09),
                width: 0.7,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.block_rounded,
                  size: 12,
                  color: AppColors.textMuted.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 5),
                Text(
                  mine ? 'You deleted this message' : 'This message was deleted',
                  style: TextStyle(
                    color: AppColors.textMuted.withValues(alpha: 0.9),
                    fontSize: 11.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: VivrCurves.velvet,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.74,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: mine ? null : const Color(0xFF17171F),
            gradient: mine
                ? LinearGradient(colors: [
                    const Color(0xFF2A1728),
                    AppColors.electricViolet.withValues(alpha: 0.28),
                  ])
                : null,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 5),
              bottomRight: Radius.circular(mine ? 5 : 18),
            ),
            border: Border.all(
              color: mine
                  ? AppColors.roseGold.withValues(alpha: 0.22)
                  : AppColors.glassBorder,
            ),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14.5,
              height: 1.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact 156x156 rounded photo thumbnail in chat; tapping opens full-screen viewer.
class _PhotoBubble extends StatelessWidget {
  final String imageSource;
  final bool mine;

  const _PhotoBubble({
    super.key,
    required this.imageSource,
    required this.mine,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => _FullScreenPhotoViewer(imageSource: imageSource),
            ),
          );
        },
        child: Container(
          width: 156,
          height: 156,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: mine
                  ? AppColors.roseGold.withValues(alpha: 0.4)
                  : AppColors.glassBorder,
            ),
            color: AppColors.obsidianCard,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                VivrPhoto(imageSource, fit: BoxFit.cover),
                Positioned(
                  right: 7,
                  bottom: 7,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.fullscreen_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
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

class _EmptyVibeSparkView extends StatelessWidget {
  final String partnerName;
  final String sharedVibe;
  final ValueChanged<String> onSelectOpener;

  const _EmptyVibeSparkView({
    required this.partnerName,
    required this.sharedVibe,
    required this.onSelectOpener,
  });

  @override
  Widget build(BuildContext context) {
    final first = partnerName.split(' ').first;
    final openers = [
      'Your energy caught me first ✨',
      'What’s a late-night song you never skip?',
      'Coffee this week or a spontaneous drive? ☕',
    ];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.roseGold.withValues(alpha: 0.18),
                    AppColors.electricViolet.withValues(alpha: 0.18),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.roseGold.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                'Matched on $sharedVibe',
                style: const TextStyle(
                  color: AppColors.roseGold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Break the silence with $first',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'No small talk — tap a vibe opener or write your own.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 16),
            ...openers.map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: VelvetPress(
                  onTap: () => onSelectOpener(line),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: AppColors.obsidianCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            line,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.roseGold,
                          size: 16,
                        ),
                      ],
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
}

class _FullScreenPhotoViewer extends StatelessWidget {
  final String imageSource;
  const _FullScreenPhotoViewer({required this.imageSource});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: VivrPhoto(imageSource, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 14,
              right: 16,
              child: VelvetPress(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
