import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:vivr/core/widgets/vivr_curved_header.dart';
import 'package:vivr/features/hub/screens/chat_thread_screen.dart';
import 'package:vivr/features/hub/screens/video_call_screen.dart';
import 'package:vivr/features/hub/state/chat_store.dart';
import 'package:vivr/features/hub/widgets/vivr_paywall_sheet.dart';

class ChatsTab extends StatelessWidget {
  final ChatStore store;
  const ChatsTab({super.key, required this.store});

  void _openThread(BuildContext context, ChatThread t) {
    Navigator.of(context).push(
      VivrCurves.route(ChatThreadScreen(store: store, thread: t)),
    );
  }

  void _openSpark(BuildContext context, VerifiedProfile p) {
    HapticFeedback.lightImpact();
    _sheet(
      context,
      _VibeCompatSheet(
        profile: p,
        onStart: (sheetCtx) async {
          final nav = Navigator.of(context);
          Navigator.of(sheetCtx).pop();
          final t = await store.startChat(p);
          if (t != null) {
            nav.push(VivrCurves.route(ChatThreadScreen(store: store, thread: t)));
          } else if (context.mounted) {
            if (store.maxSlots < 15) {
              VivrPaywallSheet.show(
                context,
                reason:
                    'You reached your ${store.maxSlots} active chats limit. Upgrade to Vivr Club (8 chats) or VIP (15 chats).',
              );
            } else {
              _showSlotsSheet(context, pending: p);
            }
          }
        },
      ),
    );
  }

  void _showSlotsSheet(BuildContext context, {VerifiedProfile? pending}) {
    _sheet(
      context,
      _SlotsSheet(
        store: store,
        pending: pending,
        onOpen: (t) => _openThread(context, t),
        onFreed: (sheetCtx) async {
          final nav = Navigator.of(context);
          Navigator.of(sheetCtx).pop();
          if (pending != null) {
            final t = await store.startChat(pending);
            if (t != null) {
              nav.push(VivrCurves.route(ChatThreadScreen(store: store, thread: t)));
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final active = store.active;
        final bottomInset = MediaQuery.of(context).viewPadding.bottom;
        return VivrCurvedHeaderPage(
          subtitle: 'Vivr • Intentional Spaces',
          title: 'Conversations',
          trailing: _SlotsPill(used: active.length, maxSlots: store.maxSlots),
          body: Stack(
            children: [
              ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(18, 22, 18, 140 + bottomInset),
                children: [
            // 2. New sparks strip
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'NEW SPARKS',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  '${store.sparks.length} mutual',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 104,
              child: store.sparks.isEmpty
                  ? const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'No new sparks yet. Join a Vibe Room to meet someone.',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12.5),
                      ),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: store.sparks.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 16),
                      itemBuilder: (_, i) {
                        final p = store.sparks[i];
                        // Hook: 1st Secret Vibe is free & unblurred; remaining stay blurred on Free
                        final blurred = !store.unblurredSparks && i > 0;
                        return VelvetPress(
                          onTap: () {
                            if (blurred) {
                              VivrPaywallSheet.show(
                                context,
                                reason:
                                    'Upgrade to Vivr Club to see everyone who caught your vibe without blur.',
                              );
                            } else {
                              _openSpark(context, p);
                            }
                          },
                          child: SizedBox(
                            width: 72,
                            child: Column(
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(26),
                                    gradient: p.vipSpotlight
                                        ? const LinearGradient(
                                            colors: [
                                              Color(0xFFF43F5E),
                                              Color(0xFFF59E0B),
                                            ],
                                          )
                                        : AppColors.primaryGradient,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: AppColors.obsidian,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(22),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          ImageFiltered(
                                            imageFilter: ImageFilter.blur(
                                              sigmaX: blurred ? 11 : 0,
                                              sigmaY: blurred ? 11 : 0,
                                            ),
                                            child: VivrPhoto(
                                              p.primaryPhoto,
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              height: double.infinity,
                                            ),
                                          ),
                                          if (blurred)
                                            Container(
                                              color: Colors.black
                                                  .withValues(alpha: 0.25),
                                              alignment: Alignment.center,
                                              child: const Icon(
                                                Icons.lock_rounded,
                                                color: Colors.white,
                                                size: 18,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  blurred
                                      ? (p.vipSpotlight ? 'VIP Vibe ✨' : 'Secret Vibe')
                                      : (p.vipSpotlight ? '${p.name} · VIP' : p.name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.vipSpotlight
                                        ? const Color(0xFFFBBF24)
                                        : AppColors.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 22),

            // 3. Active chats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ACTIVE CHATS',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  '${active.length} / ${store.maxSlots} slots',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...active.map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ChatRow(
                    thread: t,
                    onTap: () => _openThread(context, t),
                    onLongPress: () {
                      HapticFeedback.mediumImpact();
                      _showSlotsSheet(context);
                    },
                    onVideo: () => Navigator.of(context).push(
                      VivrCurves.route(VideoCallScreen(profile: t.profile)),
                    ),
                  ),
                )),
            for (int i = active.length; i < store.maxSlots; i++)
              Container(
                height: 66,
                margin: const EdgeInsets.only(bottom: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.electricViolet.withValues(alpha: 0.28),
                  ),
                ),
                child: const Text(
                  'Open slot • pick a spark above',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                ),
              ),
            const SizedBox(height: 4),
            const Text(
              'Long-press a chat to manage or archive it.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
            ),
          ],
        ),
            // Small centered Archived pill, floating cleanly above the bottom tab bar
            if (store.archived.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 96 + bottomInset,
                child: Center(
                  child: VelvetPress(
                    onTap: () => _sheet(
                      context,
                      _ArchivedSheet(
                        store: store,
                        onRestored: (t) => _openThread(context, t),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.inventory_2_outlined,
                              color: AppColors.textMuted, size: 14),
                          const SizedBox(width: 7),
                          Text(
                            'Archived',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(width: 7),
                          ShaderMask(
                            shaderCallback: (r) => AppColors
                                .primaryGradientHorizontal
                                .createShader(r),
                            child: Text(
                              '${store.archived.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.keyboard_arrow_up_rounded,
                              color: AppColors.textMuted, size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        );
      },
    );
  }
}

Future<void> _sheet(BuildContext context, Widget child) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xF2101016),
            border: Border(top: BorderSide(color: AppColors.glassBorder)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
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
                  const SizedBox(height: 18),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SlotsPill extends StatelessWidget {
  final int used;
  final int maxSlots;
  const _SlotsPill({required this.used, required this.maxSlots});

  @override
  Widget build(BuildContext context) {
    return GradientBorderContainer(
      borderRadius: 20,
      strokeWidth: 1,
      fillColor: AppColors.obsidianCard,
      gradient: LinearGradient(colors: [
        AppColors.roseGold.withValues(alpha: 0.45),
        AppColors.electricViolet.withValues(alpha: 0.45),
      ]),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...List.generate(maxSlots > 5 ? 5 : maxSlots, (i) {
            final filled = i < used;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 360),
              curve: VivrCurves.velvet,
              margin: const EdgeInsets.only(right: 4),
              width: filled ? 14 : 8,
              height: 5,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                gradient: filled ? AppColors.primaryGradientHorizontal : null,
                color: filled ? null : AppColors.glassBorder,
                boxShadow: filled
                    ? [
                        BoxShadow(
                          color:
                              AppColors.electricViolet.withValues(alpha: 0.5),
                          blurRadius: 6,
                        ),
                      ]
                    : null,
              ),
            );
          }),
          const SizedBox(width: 6),
          Text(
            '$used / $maxSlots Active Chats',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatRow extends StatelessWidget {
  final ChatThread thread;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onVideo;
  const _ChatRow({
    required this.thread,
    required this.onTap,
    required this.onLongPress,
    required this.onVideo,
  });

  @override
  Widget build(BuildContext context) {
    final p = thread.profile;
    final fresh = thread.messages.isEmpty;
    final hasUnseen = thread.unread || thread.unreadCount > 0;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: hasUnseen
              ? AppColors.roseGold.withValues(alpha: 0.10)
              : AppColors.obsidianCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasUnseen
                ? AppColors.roseGold.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.08),
            width: hasUnseen ? 1.2 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                ClipOval(
                  child: VivrPhoto(p.primaryPhoto,
                      width: 50, height: 50, fit: BoxFit.cover),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: thread.online
                          ? AppColors.success
                          : AppColors.roseGold,
                      border: Border.all(
                          color: const Color(0xFF111117), width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(Icons.verified_rounded,
                          color: AppColors.roseGold, size: 13),
                    ],
                  ),
                  const SizedBox(height: 3),
                  fresh
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: AppColors.electricViolet
                                .withValues(alpha: 0.14),
                          ),
                          child: Text(
                            thread.tag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.electricViolet,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : Text(
                          thread.preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: thread.unread
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: thread.unread
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  thread.timeLabel,
                  style: TextStyle(
                    color: thread.unread
                        ? AppColors.roseGold
                        : AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                VelvetPress(
                  onTap: onVideo,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.glassFill,
                      border: Border.all(
                        color: AppColors.electricViolet.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Icon(Icons.videocam_outlined,
                        color: AppColors.textPrimary, size: 17),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VibeCompatSheet extends StatelessWidget {
  final VerifiedProfile profile;
  final void Function(BuildContext sheetCtx) onStart;
  const _VibeCompatSheet({required this.profile, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final sync = ChatStore.syncFor(profile);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: VivrPhoto(profile.primaryPhoto,
              width: 92, height: 92, fit: BoxFit.cover),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${profile.name}, ${profile.age}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.verified_rounded,
                color: AppColors.roseGold, size: 17),
          ],
        ),
        const SizedBox(height: 14),
        ShaderMask(
          shaderCallback: (r) =>
              AppColors.primaryGradientHorizontal.createShader(r),
          child: Text(
            '$sync% Vibe Sync',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
        ),
        const SizedBox(height: 14),
        _SharedPrompt(label: 'Shared vibe', text: profile.sharedVibe),
        const SizedBox(height: 8),
        _SharedPrompt(label: 'Her prompt', text: profile.vibePrompt),
        const SizedBox(height: 20),
        VelvetGradientButton(
          label: 'Start Chat',
          icon: Icons.chat_bubble_outline_rounded,
          onTap: () => onStart(context),
        ),
      ],
    );
  }
}

class _SharedPrompt extends StatelessWidget {
  final String label;
  final String text;
  const _SharedPrompt({required this.label, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: const TextStyle(
                color: AppColors.textPrimary, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

class _SlotsSheet extends StatefulWidget {
  final ChatStore store;
  final VerifiedProfile? pending;
  final void Function(ChatThread) onOpen;
  final void Function(BuildContext sheetCtx) onFreed;
  const _SlotsSheet({
    required this.store,
    required this.pending,
    required this.onOpen,
    required this.onFreed,
  });

  @override
  State<_SlotsSheet> createState() => _SlotsSheetState();
}

class _SlotsSheetState extends State<_SlotsSheet> {
  ChatThread? _confirming;

  ChatStore get store => widget.store;
  VerifiedProfile? get pending => widget.pending;
  void Function(ChatThread) get onOpen => widget.onOpen;
  void Function(BuildContext) get onFreed => widget.onFreed;

  Widget _confirmView(ChatThread t) {
    final newMatchName = pending?.name ?? 'a new spark';
    return Column(
      key: const ValueKey('confirm'),
      children: [
        ClipOval(
          child: VivrPhoto(t.profile.primaryPhoto,
              width: 64, height: 64, fit: BoxFit.cover),
        ),
        const SizedBox(height: 14),
        Text(
          'Pause / Close chat with ${t.profile.name}?',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          pending != null
              ? 'This frees an active slot so you can start chatting with $newMatchName. You can restore ${t.profile.name} anytime from Archived.'
              : 'This frees an active slot. You can restore ${t.profile.name} anytime from Archived.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 20),
        VelvetGradientButton(
          label: pending != null
              ? 'Confirm & Open $newMatchName'
              : 'Confirm & Free Slot',
          icon: Icons.pause_circle_outline_rounded,
          onTap: () {
            HapticFeedback.mediumImpact();
            store.archive(t);
            onFreed(context);
          },
        ),
        const SizedBox(height: 10),
        VelvetPress(
          onTap: () => setState(() => _confirming = null),
          child: Container(
            height: 50,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: const Text(
              'Keep Chatting',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: VivrCurves.velvet,
          child: _confirming != null
              ? _confirmView(_confirming!)
              : _listView(context),
        );
      },
    );
  }

  Widget _listView(BuildContext context) {
    return Column(
      key: const ValueKey('list'),
      children: [
        Text(
          pending != null
              ? 'Three active conversations at once.'
              : 'Manage Active Chats',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          pending != null
              ? 'Keep your energy intentional. Finish or close one thread to open a new space for ${pending!.name}.'
              : 'Keep your energy intentional. Finish or close one thread to open a new space.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 18),
        ...store.active.map((t) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Row(
                children: [
                  ClipOval(
                    child: VivrPhoto(t.profile.primaryPhoto,
                        width: 40, height: 40, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.profile.name,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          t.preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _MiniAction(
                    label: 'Pause / Close',
                    subtle: true,
                    onTap: () => setState(() => _confirming = t),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _MiniAction extends StatelessWidget {
  final String label;
  final bool subtle;
  final VoidCallback onTap;
  const _MiniAction({
    required this.label,
    required this.onTap,
    this.subtle = false,
  });

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: subtle ? null : AppColors.primaryGradientHorizontal,
          color: subtle ? AppColors.obsidianCard : null,
          borderRadius: BorderRadius.circular(14),
          border: subtle ? Border.all(color: AppColors.glassBorder) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: subtle ? AppColors.textSecondary : AppColors.obsidian,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Sheet listing all archived chats, with a confirm step before restoring.
class _ArchivedSheet extends StatefulWidget {
  final ChatStore store;
  final void Function(ChatThread) onRestored;
  const _ArchivedSheet({required this.store, required this.onRestored});

  @override
  State<_ArchivedSheet> createState() => _ArchivedSheetState();
}

class _ArchivedSheetState extends State<_ArchivedSheet> {
  ChatThread? _confirming;

  ChatStore get store => widget.store;

  Widget _avatar(ChatThread t, double size) => ClipOval(
        child: VivrPhoto(t.profile.primaryPhoto,
            width: size, height: size, fit: BoxFit.cover),
      );

  Widget _confirmView(ChatThread t) {
    final full = store.isFull;
    return Column(
      key: const ValueKey('restore-confirm'),
      children: [
        _avatar(t, 64),
        const SizedBox(height: 14),
        Text(
          'Restore chat with ${t.profile.name}?',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          full
              ? 'All ${store.maxSlots} slots are full. Upgrade or archive another chat first.'
              : 'This moves the chat back into an active slot (${store.active.length + 1} / ${store.maxSlots}).',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 20),
        VelvetGradientButton(
          label: 'Confirm Restore',
          icon: Icons.restore_rounded,
          enabled: !full,
          onTap: () {
            HapticFeedback.mediumImpact();
            final nav = Navigator.of(context);
            if (store.restore(t)) {
              nav.pop();
              widget.onRestored(t);
            }
          },
        ),
        const SizedBox(height: 10),
        VelvetPress(
          onTap: () => setState(() => _confirming = null),
          child: Container(
            height: 50,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _listView() {
    return Column(
      key: const ValueKey('archived-list'),
      children: [
        const Text(
          'Archived Chats',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Restore a chat to bring it back into an active slot.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 18),
        if (store.archived.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Nothing archived.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
        ...store.archived.map((t) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Row(
                children: [
                  _avatar(t, 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.profile.name,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          t.preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _MiniAction(
                    label: 'Restore',
                    onTap: () => setState(() => _confirming = t),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: VivrCurves.velvet,
        child: _confirming != null ? _confirmView(_confirming!) : _listView(),
      ),
    );
  }
}
