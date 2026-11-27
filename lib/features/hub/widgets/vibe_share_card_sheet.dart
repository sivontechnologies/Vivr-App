import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vivr/core/constants/app_constants.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

int _vibeSyncScore(VerifiedProfile p) => 88 + (p.id.hashCode.abs() % 11);

/// Captures the [RepaintBoundary] associated with [cardKey] as a high-res PNG
/// and opens the platform's native Share Sheet (Instagram Stories, WhatsApp,
/// Facebook, Copy, More).
Future<void> _captureAndShareVibeCard({
  required BuildContext context,
  required GlobalKey cardKey,
  required VerifiedProfile partner,
}) async {
  try {
    final boundary =
        cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;

    final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
    final ByteData? byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return;

    final Uint8List pngBytes = byteData.buffer.asUint8List();
    final Directory tempDir = await getTemporaryDirectory();
    final safeName =
        partner.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final File file = File(
      '${tempDir.path}/vivr_vibe_card_${safeName}_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(pngBytes);

    final score = _vibeSyncScore(partner);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text:
            'Matched with ${partner.name} on Vivr — $score% Vibe Sync ✨ vivr.in',
        subject: 'Vivr Vibe Match • ${partner.name}',
      ),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Could not share Vibe Card: $e'),
        backgroundColor: AppColors.obsidianCard,
      ),
    );
  }
}

/// Helper that renders an asset, local file, or network photo cleanly.
Widget _buildVibePhoto(String? path, {required String fallbackAsset}) {
  final src = (path != null && path.trim().isNotEmpty) ? path.trim() : fallbackAsset;
  if (src.startsWith('http://') || src.startsWith('https://')) {
    return Image.network(
      src,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset(fallbackAsset, fit: BoxFit.cover),
    );
  }
  if (src.startsWith('assets/')) {
    return Image.asset(
      src,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset(fallbackAsset, fit: BoxFit.cover),
    );
  }
  final file = File(src);
  if (file.existsSync()) {
    return Image.file(
      file,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset(fallbackAsset, fit: BoxFit.cover),
    );
  }
  return Image.asset(fallbackAsset, fit: BoxFit.cover);
}

/// Editorial Shareable Vibe Card matching the obsidian + rose-to-violet Vivr look,
/// featuring the official Vivr logo at the top.
class VibeShareCardWidget extends StatelessWidget {
  final String myName;
  final String? myPhoto;
  final VerifiedProfile partner;

  const VibeShareCardWidget({
    super.key,
    required this.myName,
    required this.myPhoto,
    required this.partner,
  });

  @override
  Widget build(BuildContext context) {
    final myFirst = myName.trim().isEmpty ? 'You' : myName.trim().split(' ').first;
    final partnerFirst =
        partner.name.trim().isEmpty ? 'Match' : partner.name.trim().split(' ').first;
    final partnerPhoto = partner.photos.isNotEmpty
        ? partner.photos.first
        : VivrMockData.sampleGalleryPhotos.first;

    final highlight1 = partner.sharedVibe.trim().isNotEmpty
        ? partner.sharedVibe.trim()
        : 'Late-night drives & unfiltered talks';
    final highlight2 = partner.vibePrompt.trim().isNotEmpty &&
            partner.vibePrompt.trim().toLowerCase() != highlight1.toLowerCase()
        ? '${partner.vibePrompt.trim()}  •  Deep-talk sync'
        : 'Same music frequency  •  Deep-talk sync';
    final score = _vibeSyncScore(partner);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFF5C93),
            Color(0xFF9E4BFF),
            Color(0xFFFF4D8D),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.roseGold.withValues(alpha: 0.25),
            blurRadius: 34,
            spreadRadius: -6,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: AppColors.electricViolet.withValues(alpha: 0.22),
            blurRadius: 38,
            spreadRadius: -8,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      padding: const EdgeInsets.all(1.6),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A0E),
          borderRadius: BorderRadius.circular(26.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Soft ambient Rose & Violet aura behind portraits
            Positioned(
              top: 56,
              left: -30,
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.roseGold.withValues(alpha: 0.26),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 90,
              right: -30,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.electricViolet.withValues(alpha: 0.28),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top Official Vivr Logo (not the mockup's placeholder V)
                  Image.asset(
                    AppConstants.logoPath,
                    height: 36,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'BEYOND THE SWIPE',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.85),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.2,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Verified Vibe Match pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_rounded,
                            color: AppColors.roseGold, size: 13),
                        SizedBox(width: 6),
                        Text(
                          'Verified Vibe Match',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Tilted Dual Portrait Frames
                  SizedBox(
                    height: 148,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.translate(
                          offset: const Offset(-54, 0),
                          child: Transform.rotate(
                            angle: -5.5 * math.pi / 180,
                            child: _PortraitTile(
                              name: myFirst,
                              photoPath: myPhoto,
                              fallbackAsset:
                                  VivrMockData.sampleGalleryPhotos.first,
                              borderColors: const [
                                Color(0xFFFF6B9E),
                                Color(0xFF9E4BFF),
                              ],
                              badgeOnRight: false,
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(54, 2),
                          child: Transform.rotate(
                            angle: 5.5 * math.pi / 180,
                            child: _PortraitTile(
                              name: partnerFirst,
                              photoPath: partnerPhoto,
                              fallbackAsset:
                                  VivrMockData.sampleGalleryPhotos[1],
                              borderColors: const [
                                Color(0xFF9E4BFF),
                                Color(0xFFFF6B9E),
                              ],
                              badgeOnRight: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Editorial Match Title: Aarav × Aanya
                  Text(
                    '$myFirst × $partnerFirst',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.playfairDisplay(
                      color: AppColors.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Gradient Vibe Sync Score
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        Color(0xFFFF82AB),
                        Color(0xFFD57BFF),
                        Color(0xFF9C6BFF),
                      ],
                    ).createShader(bounds),
                    child: Text(
                      '$score% Vibe Sync',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.playfairDisplay(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3 Chemistry Lines
                  Text(
                    highlight1,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 5),
                    child: _RoseDot(),
                  ),
                  Text(
                    highlight2,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFE0DDE6),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 5),
                    child: _RoseDot(),
                  ),
                  const Text(
                    'Zero small-talk energy',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFD5D2DC),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Bottom Glass Footer (vivr.in)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'vivr.in',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Explore Your Chemistry',
                          style: TextStyle(
                            color: AppColors.textSecondary.withValues(alpha: 0.85),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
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
      ),
    );
  }
}

class _RoseDot extends StatelessWidget {
  const _RoseDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: 4,
      decoration: const BoxDecoration(
        color: AppColors.roseGold,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _PortraitTile extends StatelessWidget {
  final String name;
  final String? photoPath;
  final String fallbackAsset;
  final List<Color> borderColors;
  final bool badgeOnRight;

  const _PortraitTile({
    required this.name,
    required this.photoPath,
    required this.fallbackAsset,
    required this.borderColors,
    required this.badgeOnRight,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      height: 128,
      padding: const EdgeInsets.all(2.2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: borderColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildVibePhoto(photoPath, fallbackAsset: fallbackAsset),
            // Bottom gradient scrim for readable name
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
            ),
            // Verified Blue Check Badge
            Positioned(
              top: 7,
              left: badgeOnRight ? null : 7,
              right: badgeOnRight ? 7 : null,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Color(0xFF2E8BFF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
            // First Name
            Positioned(
              left: 10,
              bottom: 8,
              right: 10,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  shadows: [
                    Shadow(color: Colors.black54, blurRadius: 6),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prominent Rose-to-Violet Share Vibe Card button with loading capture state.
class ShareVibeCardButton extends StatefulWidget {
  final GlobalKey cardKey;
  final VerifiedProfile partner;
  final String label;

  const ShareVibeCardButton({
    super.key,
    required this.cardKey,
    required this.partner,
    this.label = 'Share Vibe Card',
  });

  @override
  State<ShareVibeCardButton> createState() => _ShareVibeCardButtonState();
}

class _ShareVibeCardButtonState extends State<ShareVibeCardButton> {
  bool _sharing = false;

  Future<void> _onTap() async {
    if (_sharing) return;
    HapticFeedback.mediumImpact();
    setState(() => _sharing = true);
    await _captureAndShareVibeCard(
      context: context,
      cardKey: widget.cardKey,
      partner: widget.partner,
    );
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: _onTap,
      child: Container(
        height: 52,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradientHorizontal,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppColors.roseGold.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: _sharing
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.obsidian,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Preparing Vibe Card...',
                    style: TextStyle(
                      color: AppColors.obsidian,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.ios_share_rounded,
                    color: AppColors.obsidian,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      color: AppColors.obsidian,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Screen 5 Entry Point: Opens from Chat Thread's 3-dot menu ("View & Share Vibe Card")
/// or from Blind Vibe Call Reveal.
class VibeShareCardSheet extends StatefulWidget {
  final VerifiedProfile partner;

  const VibeShareCardSheet({super.key, required this.partner});

  static Future<void> show(
    BuildContext context, {
    required VerifiedProfile partner,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VibeShareCardSheet(partner: partner),
    );
  }

  @override
  State<VibeShareCardSheet> createState() => _VibeShareCardSheetState();
}

class _VibeShareCardSheetState extends State<VibeShareCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  String _myName = 'You';
  String? _myPhoto;

  @override
  void initState() {
    super.initState();
    _loadMe();
  }

  Future<void> _loadMe() async {
    final draft = await SessionService.getUserDraft();
    if (!mounted) return;
    setState(() {
      _myName = draft.firstName;
      _myPhoto = draft.photos.firstWhere((p) => p != null, orElse: () => null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.obsidianCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(top: BorderSide(color: AppColors.glassBorder)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Your Vibe Match Card',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                VelvetPress(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            RepaintBoundary(
              key: _cardKey,
              child: VibeShareCardWidget(
                myName: _myName,
                myPhoto: _myPhoto,
                partner: widget.partner,
              ),
            ),
            const SizedBox(height: 18),
            ShareVibeCardButton(
              cardKey: _cardKey,
              partner: widget.partner,
            ),
          ],
        ),
      ),
    );
  }
}

/// Screen 10: Vibe Unlocked Modal (Final Match Screen) shown immediately
/// on a mutual Like/Vibe or mutual reveal.
class VibeUnlockedModal extends StatefulWidget {
  final VerifiedProfile partner;
  final VoidCallback? onSayHello;

  const VibeUnlockedModal({
    super.key,
    required this.partner,
    this.onSayHello,
  });

  static Future<void> show(
    BuildContext context, {
    required VerifiedProfile partner,
    VoidCallback? onSayHello,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Vibe Unlocked',
      barrierColor: Colors.black.withValues(alpha: 0.82),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (ctx, anim, _) => VibeUnlockedModal(
        partner: partner,
        onSayHello: onSayHello,
      ),
      transitionBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<VibeUnlockedModal> createState() => _VibeUnlockedModalState();
}

class _VibeUnlockedModalState extends State<VibeUnlockedModal> {
  final GlobalKey _cardKey = GlobalKey();
  String _myName = 'You';
  String? _myPhoto;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _loadMe();
  }

  Future<void> _loadMe() async {
    final draft = await SessionService.getUserDraft();
    if (!mounted) return;
    setState(() {
      _myName = draft.firstName;
      _myPhoto = draft.photos.firstWhere((p) => p != null, orElse: () => null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Celebration header
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.roseGold.withValues(alpha: 0.22),
                        AppColors.electricViolet.withValues(alpha: 0.22),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.roseGold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          color: AppColors.roseGold, size: 15),
                      SizedBox(width: 6),
                      Text(
                        'VIBE UNLOCKED',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Capturable Shareable Vibe Card
                RepaintBoundary(
                  key: _cardKey,
                  child: VibeShareCardWidget(
                    myName: _myName,
                    myPhoto: _myPhoto,
                    partner: widget.partner,
                  ),
                ),
                const SizedBox(height: 18),

                // Primary Rose-to-Violet Share Vibe Card button
                ShareVibeCardButton(
                  cardKey: _cardKey,
                  partner: widget.partner,
                ),
                const SizedBox(height: 10),

                // Secondary Actions: Say Hello / Keep Exploring
                Row(
                  children: [
                    Expanded(
                      child: VelvetPress(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.glassFill,
                            borderRadius: BorderRadius.circular(23),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Keep Exploring',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (widget.onSayHello != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: VelvetPress(
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.onSayHello?.call();
                          },
                          child: Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.obsidianCard,
                              borderRadius: BorderRadius.circular(23),
                              border: Border.all(
                                color: AppColors.roseGold.withValues(alpha: 0.5),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'View in Sparks',
                              style: TextStyle(
                                color: AppColors.roseGold,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
