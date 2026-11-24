import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/features/hub/screens/video_call_screen.dart';
import 'package:vivr/features/hub/state/chat_store.dart';
import 'package:vivr/features/hub/widgets/date_voucher_sheet.dart';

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
  bool _typing = false;
  int _replyIndex = 0;

  static const _replies = [
    'Haha, I like that.',
    'Tell me more, I am curious.',
    'We should do a video date this weekend.',
    'That sounds perfect.',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.store.markRead(widget.thread);
    });
  }

  @override
  void dispose() {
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
    setState(() => widget.store.send(widget.thread, text));
    _toBottom();
    setState(() => _typing = true);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        _typing = false;
        widget.store.send(
          widget.thread,
          _replies[_replyIndex++ % _replies.length],
          mine: false,
        );
      });
      _toBottom();
    });
  }

  void _sendCoffeeInvite() {
    HapticFeedback.mediumImpact();
    final invite = widget.store.sendCoffeeInvite(widget.thread);
    setState(() {});
    _toBottom();
    // Simulated: partner accepts from their side after a pause
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() => widget.store.acceptCoffeeInvite(widget.thread, invite));
      _toBottom();
    });
  }

  void _startVideo() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      VivrCurves.route(VideoCallScreen(profile: widget.thread.profile)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final p = widget.thread.profile;
        final msgs = widget.thread.messages;
        final invite = widget.store.coffeeInviteOf(widget.thread);
        final pending = invite != null && !invite.accepted;
        final done = invite != null && invite.accepted;

        return Scaffold(
          backgroundColor: AppColors.obsidian,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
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
                      child: Image.asset(p.photos.first, fit: BoxFit.cover),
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
                            'HD Video Date',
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
                ],
              ),
            ),

            // Messages
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                itemCount: msgs.length + (_typing ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == msgs.length) {
                    return const _Bubble(text: '•  •  •', mine: false);
                  }
                  if (msgs[i].invite != null) {
                    return _InviteBubble(
                      key: ValueKey('${widget.thread.profile.id}-$i'),
                      partnerName: p.name,
                      accepted: msgs[i].invite!.accepted,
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
                  return _Bubble(
                    key: ValueKey('${widget.thread.profile.id}-$i'),
                    text: msgs[i].text,
                    mine: msgs[i].mine,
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
    );
      },
    );
  }
}

class _InviteBubble extends StatelessWidget {
  final String partnerName;
  final bool accepted;
  final VoidCallback onViewVoucher;
  const _InviteBubble({
    super.key,
    required this.partnerName,
    required this.accepted,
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
        alignment: Alignment.centerRight,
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
                    ? '$partnerName accepted. Your complimentary coffee voucher is ready.'
                    : 'Waiting for $partnerName to accept…',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12.5),
              ),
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

class _Bubble extends StatelessWidget {
  final String text;
  final bool mine;
  const _Bubble({super.key, required this.text, required this.mine});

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
