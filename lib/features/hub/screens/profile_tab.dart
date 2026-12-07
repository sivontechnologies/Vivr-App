import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/core/services/subscription_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_curved_header.dart';
import 'package:vivr/core/widgets/vivr_photo.dart';
import 'package:vivr/features/auth/screens/auth_screen.dart';
import 'package:vivr/features/hub/screens/edit_profile_page.dart';
import 'package:vivr/features/hub/widgets/safety_settings_sheet.dart';
import 'package:vivr/features/hub/widgets/vibe_share_card_sheet.dart';
import 'package:vivr/features/hub/widgets/vivr_paywall_sheet.dart';
import 'package:vivr/features/onboarding/screens/onboarding_screen.dart';

/// Screen 6: Profile & Identity (only the user's own identity).
class ProfileTab extends StatelessWidget {
  final OnboardingDraft draft;
  final List<String> inviteCodes;
  final VoidCallback? onProfileUpdated;

  const ProfileTab({
    super.key,
    required this.draft,
    this.inviteCodes = const ['VIVR-7X9', 'VIVR-4M2', 'VIVR-9K5'],
    this.onProfileUpdated,
  });

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.obsidianCard,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.glassBorder),
          ),
          content: Text(
            msg,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
          ),
          duration: const Duration(milliseconds: 1800),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        draft.firstName.trim().isNotEmpty ? draft.firstName.trim() : 'Aarav';
    final displayAge = draft.calculatedAge ?? 23;
    final displayCity =
        draft.city.trim().isNotEmpty ? draft.city.trim() : 'South Delhi';
    final displayPhoto = draft.photos.firstWhere(
      (p) => p != null && p.trim().isNotEmpty,
      orElse: () => null,
    );
    final displayPrompt = draft.vibePrompt.trim().isNotEmpty
        ? draft.vibePrompt.trim()
        : 'Late-night coffee & candid film photos';

    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    return VivrCurvedHeaderPage(
      subtitle: 'Vivr • Verified Identity',
      title: 'Presence',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF13221D),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.45),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_rounded,
                    color: AppColors.success, size: 13),
                SizedBox(width: 5),
                Text(
                  'Selfie Verified',
                  style: TextStyle(
                    color: AppColors.success,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          VelvetPress(
            onTap: () => SafetySettingsSheet.show(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                ),
              ),
              child: const Icon(Icons.settings_outlined,
                  color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, 22, 18, 140 + bottomInset),
        children: [
          // ── 2. User Identity Block ──
        Row(
          children: [
            Container(
              width: 76,
              height: 76,
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.obsidian,
                ),
                child: ClipOval(
                  child: displayPhoto != null
                      ? VivrPhoto(
                          displayPhoto,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                        )
                      : Container(
                          decoration: const BoxDecoration(
                            gradient: AppColors.primaryGradient,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            displayName[0].toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.obsidian,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '$displayName, $displayAge',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded,
                          color: AppColors.roseGold, size: 17),
                      ListenableBuilder(
                        listenable: SubscriptionService.instance,
                        builder: (context, _) {
                          final tier =
                              SubscriptionService.instance.entitlements.rawTier;
                          if (tier != 'vip' && tier != 'club') {
                            return const SizedBox.shrink();
                          }
                          final isVip = tier == 'vip';
                          return Container(
                            margin: const EdgeInsets.only(left: 7),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              gradient: isVip
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFF43F5E),
                                        Color(0xFFF59E0B),
                                      ],
                                    )
                                  : AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isVip ? 'VIP' : 'CLUB',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    displayCity,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.glassBorder),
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
                                color:
                                    AppColors.success.withValues(alpha: 0.6),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        const Text(
                          'Live in 24-Hr Active Pool',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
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
        const SizedBox(height: 26),

        // ── 3. Shareable Vibe Check Card ──
        const _SectionLabel('YOUR VIBE CHECK CARD'),
        const SizedBox(height: 12),
        _VibeCheckCard(
          photo: displayPhoto ?? '',
          name: displayName,
          age: displayAge,
          city: displayCity,
          prompt: displayPrompt,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: VelvetPress(
                onTap: () async {
                  final updated = await EditProfilePage.open(context, draft);
                  if (updated == true) onProfileUpdated?.call();
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.obsidianCard,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  alignment: Alignment.center,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.edit_outlined,
                          color: AppColors.roseGold, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Edit Profile',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: VelvetGradientButton(
                label: 'Share Card',
                icon: Icons.ios_share_rounded,
                height: 52,
                onTap: () {
                  final photos = draft.photos.whereType<String>().toList();
                  final myProfile = VerifiedProfile(
                    id: 'me',
                    name: draft.firstName.isNotEmpty ? draft.firstName : 'You',
                    age: draft.calculatedAge ?? 24,
                    city: draft.city.isNotEmpty ? draft.city : 'India',
                    vibePrompt: draft.vibePrompt.isNotEmpty
                        ? draft.vibePrompt
                        : 'Beyond the swipe • Verified on Vivr',
                    sharedVibe: '100% Selfie Verified',
                    photos: photos.isNotEmpty
                        ? photos
                        : [VivrMockData.sampleGalleryPhotos.first],
                    voiceTag: '0:24',
                  );
                  VibeShareCardSheet.show(
                    context,
                    partner: myProfile,
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // ── 3B. Membership & Plan Card ──
        ListenableBuilder(
          listenable: SubscriptionService.instance,
          builder: (context, _) {
            final ent = SubscriptionService.instance.entitlements;
            final isVip = ent.rawTier == 'vip';
            final isClub = ent.rawTier == 'club';
            final accent = isVip
                ? const Color(0xFFF43F5E)
                : isClub
                    ? AppColors.electricViolet
                    : AppColors.roseGold;
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.obsidianCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: accent.withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      isVip
                          ? Icons.workspace_premium_rounded
                          : Icons.verified_rounded,
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                ent.displayPlanName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (ent.badge != null) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  ent.badge!.toUpperCase(),
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${ent.maxChatSlots} Active Chats • ${ent.blindCallsPerDay < 0 ? 'Unlimited' : '${ent.blindCallsRemaining}/${ent.blindCallsPerDay}'} Blind Calls',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  VelvetPress(
                    onTap: () => VivrPaywallSheet.show(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        isVip ? 'Plans' : 'Upgrade',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 22),

        // ── 4. VIP Invite Codes ──
        const _SectionLabel('3 VIP INVITE CODES'),
        const SizedBox(height: 12),
        ...(inviteCodes.isNotEmpty
                ? inviteCodes
                : const ['VIVR-7X9', 'VIVR-4M2', 'VIVR-9K5'])
            .map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _InviteCodeRow(code: c),
            )),
      ],
    ),
    );
  }

  void _showSettings(BuildContext context) {
    HapticFeedback.lightImpact();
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
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottomNav > 0 ? 14 : 24),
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
                const Text(
                  'Settings',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 16),
                _SettingsRow(
                  icon: Icons.edit_outlined,
                  title: 'Edit Profile',
                  subtitle: 'Update your photos, name, city & vibe',
                  onTap: () async {
                    Navigator.pop(ctx);
                    final updated = await EditProfilePage.open(context, draft);
                    if (updated == true) onProfileUpdated?.call();
                  },
                ),
                const SizedBox(height: 10),
                _SettingsRow(
                  icon: Icons.shield_outlined,
                  title: 'Selfie Trust Signature',
                  subtitle: 'Active • Never shown publicly',
                  onTap: () => HapticFeedback.lightImpact(),
                ),
                const SizedBox(height: 10),
                _SettingsRow(
                  icon: Icons.logout_rounded,
                  title: 'Log Out',
                  subtitle: 'Stay logged in until you log out',
                  iconColor: AppColors.error,
                  titleColor: AppColors.error,
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmLogout(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmLogout(BuildContext context) {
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
            padding: EdgeInsets.fromLTRB(24, 20, 24, bottomNav > 0 ? 16 : 28),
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
                const SizedBox(height: 20),
                const Text(
                  'Log out of Vivr?',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You will need to sign in again with your phone number or Google/Apple account.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: VelvetPress(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: AppColors.glassFill,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          alignment: Alignment.center,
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
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: VelvetPress(
                        onTap: () async {
                          Navigator.pop(ctx);
                          await SessionService.logout();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            VivrCurves.route(const AuthScreen()),
                            (route) => false,
                          );
                        },
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.45),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Log Out',
                            style: TextStyle(
                              color: AppColors.error,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.5,
      ),
    );
  }
}

class _VibeCheckCard extends StatelessWidget {
  final String photo;
  final String name;
  final int age;
  final String city;
  final String prompt;

  const _VibeCheckCard({
    required this.photo,
    required this.name,
    required this.age,
    required this.city,
    required this.prompt,
  });

  @override
  Widget build(BuildContext context) {
    return GradientBorderContainer(
      borderRadius: 28,
      strokeWidth: 1,
      fillColor: AppColors.obsidian,
      gradient: LinearGradient(colors: [
        AppColors.roseGold.withValues(alpha: 0.5),
        AppColors.electricViolet.withValues(alpha: 0.5),
      ]),
      child: AspectRatio(
        aspectRatio: 4 / 5,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(
            fit: StackFit.expand,
            children: [
              VivrPhoto(photo, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x990B0B0F),
                      Color(0x000B0B0F),
                      Color(0x880B0B0F),
                      Color(0xF50B0B0F),
                    ],
                    stops: [0.0, 0.3, 0.66, 1.0],
                  ),
                ),
              ),
              // Top: verified + brand mark
              Positioned(
                left: 18,
                right: 18,
                top: 18,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0x99111117),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded,
                              color: AppColors.roseGold, size: 13),
                          SizedBox(width: 5),
                          Text(
                            'Verified',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'VIBE CHECK',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
              // Bottom: identity + vibe + brand
              Positioned(
                left: 20,
                right: 20,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$name, $age • $city',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '"$prompt"',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShaderMask(
                          shaderCallback: (r) => AppColors
                              .primaryGradientHorizontal
                              .createShader(r),
                          child: const Text(
                            'vivr.in',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const Text(
                          '100% real. Selfie verified.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InviteCodeRow extends StatefulWidget {
  final String code;
  const _InviteCodeRow({required this.code});

  @override
  State<_InviteCodeRow> createState() => _InviteCodeRowState();
}

class _InviteCodeRowState extends State<_InviteCodeRow> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: _copy,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.obsidianCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.confirmation_number_outlined,
                color: AppColors.roseGold, size: 19),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                widget.code,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.6,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Row(
                key: ValueKey(_copied),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 15,
                    color: _copied ? AppColors.success : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _copied ? 'Copied' : 'Copy',
                    style: TextStyle(
                      color:
                          _copied ? AppColors.success : AppColors.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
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

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? titleColor;

  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor ?? AppColors.roseGold, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor ?? AppColors.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
