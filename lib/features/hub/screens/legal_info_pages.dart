import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/constants/app_constants.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/core/widgets/vivr_curved_header.dart';

Widget _backButton(BuildContext context) {
  return VelvetPress(
    onTap: () {
      HapticFeedback.lightImpact();
      Navigator.of(context).maybePop();
    },
    child: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
        ),
      ),
      child: const Icon(
        Icons.arrow_back_ios_new_rounded,
        color: Colors.white,
        size: 16,
      ),
    ),
  );
}

void _copyEmail(BuildContext context) {
  HapticFeedback.lightImpact();
  Clipboard.setData(const ClipboardData(text: 'support@vivr.in'));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: AppColors.obsidianCard,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        content: const Text(
          'Copied support@vivr.in',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
        ),
        duration: const Duration(milliseconds: 1800),
      ),
    );
}

/// 1. About Us — Vivr & Sivon Technologies
class AboutVivrPage extends StatelessWidget {
  const AboutVivrPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: VivrCurvedHeaderPage(
        subtitle: 'Sivon Technologies',
        title: 'About Vivr',
        leading: _backButton(context),
        body: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18, 22, 18, 36 + bottomInset),
          children: [
            // ── Hero Brand Card ──
            GradientBorderContainer(
              borderRadius: 24,
              strokeWidth: 1.1,
              fillColor: const Color(0xFF12111A),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.roseGold.withValues(alpha: 0.48),
                  AppColors.glassBorder,
                  AppColors.electricViolet.withValues(alpha: 0.48),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: Colors.white.withValues(alpha: 0.06),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            AppConstants.faviconPath,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Vivr (vivr.in)',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            ShaderMask(
                              shaderCallback: (r) => AppColors
                                  .primaryGradientHorizontal
                                  .createShader(r),
                              child: const Text(
                                'Beyond the Swipe',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Vivr (vivr.in) is a modern, intention-first dating and social connection platform built for people tired of endless swiping, fake profiles, and surface-level small talk.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Designed around real chemistry rather than algorithms built on fatigue, Vivr brings authenticity back to modern dating.',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Text(
                'WHAT MAKES VIVR DIFFERENT',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 12),

            const _FeatureHighlightCard(
              icon: Icons.verified_user_outlined,
              accent: AppColors.success,
              title: 'Selfie-Verified Profiles',
              description:
                  'Every member verifies their identity so you connect with real people—never bots or catfish accounts.',
            ),
            const SizedBox(height: 10),
            const _FeatureHighlightCard(
              icon: Icons.graphic_eq_rounded,
              accent: AppColors.roseGold,
              title: 'Blind Vibe Rooms',
              description:
                  'Connect through voice and conversation first before revealing photos, letting genuine energy lead the way.',
            ),
            const SizedBox(height: 10),
            const _FeatureHighlightCard(
              icon: Icons.chat_bubble_outline_rounded,
              accent: AppColors.electricViolet,
              title: 'Intentional Conversations (3-Chat Cap)',
              description:
                  'Instead of dozens of dead threads, members focus on up to three active conversations at a time.',
            ),
            const SizedBox(height: 10),
            const _FeatureHighlightCard(
              icon: Icons.videocam_outlined,
              accent: AppColors.roseGold,
              title: 'Real-Time Moments & HD Video Dates',
              description:
                  'Share unfiltered live moments and move smoothly from chat to in-app HD video dates or curated partner cafe experiences.',
            ),

            const SizedBox(height: 24),

            // ── Sivon Technologies Company Card ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.obsidianCard,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.electricViolet.withValues(alpha: 0.16),
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: AppColors.electricViolet,
                          size: 17,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'A Product of Sivon Technologies',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Vivr is conceptualized, designed, and engineered by Sivon Technologies—a technology company focused on building thoughtful, high-trust digital products and consumer experiences.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  VelvetPress(
                    onTap: () => _copyEmail(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.roseGold.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.mail_outline_rounded,
                            color: AppColors.roseGold,
                            size: 17,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Partnerships, press & support: support@vivr.in',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.copy_rounded,
                            color: AppColors.textMuted,
                            size: 15,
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

/// 2. Terms and Conditions — Vivr
class TermsConditionsPage extends StatelessWidget {
  const TermsConditionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: VivrCurvedHeaderPage(
        subtitle: 'Last Updated: November 2026',
        title: 'Terms & Conditions',
        leading: _backButton(context),
        body: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18, 22, 18, 36 + bottomInset),
          children: [
            const _IntroBanner(
              text:
                  'Welcome to Vivr (vivr.in), a mobile application and digital platform operated by Sivon Technologies ("Company," "we," "our," or "us"). By accessing or using Vivr, you agree to be bound by these Terms and Conditions ("Terms").',
            ),
            const SizedBox(height: 16),
            const _LegalSectionCard(
              number: '01',
              title: 'Eligibility',
              bullets: [
                'You must be at least 18 years of age to create an account or use Vivr.',
                'By registering, you represent and warrant that you are legally permitted to use the platform under the laws of India and your jurisdiction, and that you have not been previously banned from Vivr.',
              ],
            ),
            const _LegalSectionCard(
              number: '02',
              title: 'Account Registration & Selfie Verification',
              bullets: [
                'You agree to provide accurate, current, and truthful information during onboarding.',
                'Vivr requires selfie verification to maintain a trusted community. Impersonating another person, uploading misleading photos, or creating multiple accounts is strictly prohibited and may result in permanent suspension.',
                'You are responsible for maintaining the confidentiality of your login credentials and all activity under your account.',
              ],
            ),
            const _LegalSectionCard(
              number: '03',
              title: 'Community Conduct & Acceptable Use',
              bullets: [
                'Do not harass, threaten, abuse, defame, or discriminate against any user.',
                'Do not share sexually explicit, non-consensual, violent, illegal, or hateful content across profiles, chats, Live Moments, Blind Vibe Rooms, or HD Video Dates.',
                'Do not record, screenshot, or distribute private audio/video calls or other users\' private media without their explicit consent.',
                'Do not solicit money, promote spam, or use the platform for commercial scams or unauthorized advertising.',
              ],
            ),
            const _LegalSectionCard(
              number: '04',
              title: 'Platform Features & Limits',
              bullets: [
                'Features such as the 3-Chat Cap, 24-Hour Active Pool, Blind Vibe Rooms, and Partner Cafe Perks are designed to encourage meaningful interactions and may be updated or modified at our discretion.',
                'Partner cafe offers or vouchers are subject to availability and the respective partner venue\'s terms.',
              ],
            ),
            const _LegalSectionCard(
              number: '05',
              title: 'Safety & Offline Meetings',
              bullets: [
                'While Vivr verifies profile selfies, Sivon Technologies does not conduct criminal background checks on users. You are solely responsible for your interactions with other members, both online and offline.',
                'Always exercise caution, meet in public places, and inform a trusted friend or family member when meeting someone in person.',
              ],
            ),
            const _LegalSectionCard(
              number: '06',
              title: 'Content Ownership & License',
              bullets: [
                'You retain ownership of the photos, prompts, and content you upload to Vivr.',
                'By posting content on Vivr, you grant Sivon Technologies a non-exclusive, worldwide, royalty-free license to host, display, and process your content solely for operating, improving, and promoting the platform (including generating shareable Vibe Compatibility Cards initiated by you).',
              ],
            ),
            const _LegalSectionCard(
              number: '07',
              title: 'Termination & Suspension',
              bullets: [
                'You may delete your account at any time from the app settings.',
                'Sivon Technologies reserves the right to suspend or permanently terminate any account that violates these Terms or compromises community safety, without prior notice.',
              ],
            ),
            const _LegalSectionCard(
              number: '08',
              title: 'Limitation of Liability & Governing Law',
              bullets: [
                'Vivr is provided on an "as-is" and "as-available" basis without warranties of any kind. To the maximum extent permitted by law, Sivon Technologies shall not be liable for indirect, incidental, or consequential damages arising from your use of the app.',
                'These Terms shall be governed by and construed in accordance with the laws of India, with exclusive jurisdiction vested in the competent courts of Uttar Pradesh, India.',
              ],
            ),
            _LegalContactFooter(
              title: '09 • Contact Us',
              body:
                  'For questions regarding these Terms, contact Sivon Technologies at support@vivr.in.',
              onTapEmail: () => _copyEmail(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3. Privacy Policy — Vivr (DPDP Act 2023 Compliant)
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: VivrCurvedHeaderPage(
        subtitle: 'DPDP Act 2023 Compliant • Nov 2026',
        title: 'Privacy Policy',
        leading: _backButton(context),
        body: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18, 22, 18, 36 + bottomInset),
          children: [
            const _IntroBanner(
              text:
                  'Sivon Technologies ("we," "our," or "us") respects your privacy and is committed to protecting your personal data in compliance with applicable Indian data protection laws, including the Digital Personal Data Protection Act, 2023 (DPDP Act). This Privacy Policy explains how Vivr (vivr.in) collects, uses, stores, and protects your information.',
            ),
            const SizedBox(height: 16),
            const _LegalSectionCard(
              number: '01',
              title: 'Information We Collect',
              bullets: [
                'Account & Profile Information: Name, date of birth, gender, dating preferences, bio prompts, profile photographs, and city/approximate location.',
                'Verification Data: Live selfie capture used solely to confirm profile authenticity and prevent fake accounts.',
                'Activity & Interaction Data: Matches, Vibe Sync preferences, messages, Dual-Camera Live Moments, and session metadata (such as Blind Vibe Room or HD Video Date timestamps).',
                'Technical & Device Data: Device model, operating system, app version, IP address, and crash/diagnostic logs to keep the app secure and fast.',
              ],
            ),
            const _LegalSectionCard(
              number: '02',
              title: 'How We Use Your Information',
              bullets: [
                'Create, verify, and maintain your Vivr account.',
                'Surface relevant, verified profiles and power features like Blind Vibe Rooms, Vibe Compatibility Cards, and chat limits.',
                'Detect and prevent fraud, spam, harassment, and policy violations.',
                'Send essential account alerts, OTPs, and match or message notifications.',
                'Improve app performance, reliability, and user experience.',
              ],
            ),
            const _LegalSectionCard(
              number: '03',
              title: 'Audio, Video & Live Moments',
              bullets: [
                'Blind Vibe Rooms and In-App HD Video Dates are facilitated in real time and are not recorded or stored by Sivon Technologies on our servers after the session ends.',
                'Selfie verification images are stored securely in restricted buckets and are never displayed publicly on your profile unless you choose them as profile photos.',
              ],
            ),
            const _LegalSectionCard(
              number: '04',
              title: 'Data Sharing & Third-Party Services',
              bullets: [
                'We never sell your personal data to advertisers or data brokers.',
                'We share data only with trusted infrastructure providers necessary to run Vivr (such as cloud hosting, authentication, database storage, and real-time audio/video communication providers), bound by strict confidentiality and security obligations.',
                'We may disclose information if required by applicable law, court order, or government authority in India.',
              ],
            ),
            const _LegalSectionCard(
              number: '05',
              title: 'Your Rights & Choices',
              bullets: [
                'Access & Update: View or edit your profile information at any time within the app.',
                'Visibility Controls: Pause your visibility in the 24-Hour Active Pool or manage location/notification preferences in Settings.',
                'Account & Data Deletion: Permanently delete your account from the app or by emailing support@vivr.in. Upon deletion, your profile and personal data are removed from active systems within a reasonable retention window unless required by law.',
              ],
            ),
            const _LegalSectionCard(
              number: '06',
              title: 'Data Security',
              bullets: [
                'We implement industry-standard encryption, access controls, and secure cloud infrastructure to protect your personal information against unauthorized access, alteration, or loss.',
              ],
            ),
            const _LegalSectionCard(
              number: '07',
              title: 'Children\'s Privacy',
              bullets: [
                'Vivr is strictly for adults aged 18 and above. We do not knowingly collect data from anyone under 18. If we learn that a minor has created an account, we will immediately delete the account and associated data.',
              ],
            ),
            _LegalContactFooter(
              number: '08',
              title: 'Updates & Grievance Contact',
              body:
                  'We may update this Privacy Policy periodically. Continued use of Vivr after updates constitutes acceptance of the revised policy.\n\nGrievance Officer — Sivon Technologies\nEmail: support@vivr.in  •  Website: www.vivr.in',
              onTapEmail: () => _copyEmail(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureHighlightCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String description;

  const _FeatureHighlightCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.obsidianCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.14),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, color: accent, size: 19),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IntroBanner extends StatelessWidget {
  final String text;
  const _IntroBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.roseGold.withValues(alpha: 0.08),
            AppColors.electricViolet.withValues(alpha: 0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.electricViolet.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
          height: 1.55,
        ),
      ),
    );
  }
}

class _LegalSectionCard extends StatelessWidget {
  final String number;
  final String title;
  final List<String> bullets;

  const _LegalSectionCard({
    required this.number,
    required this.title,
    required this.bullets,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.obsidianCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.roseGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  number,
                  style: const TextStyle(
                    color: AppColors.roseGold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...bullets.map(
            (b) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.circle,
                      color: AppColors.electricViolet,
                      size: 5,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      b,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.48,
                      ),
                    ),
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

class _LegalContactFooter extends StatelessWidget {
  final String? number;
  final String title;
  final String body;
  final VoidCallback onTapEmail;

  const _LegalContactFooter({
    this.number,
    required this.title,
    required this.body,
    required this.onTapEmail,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF12111A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.roseGold.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            number != null ? '$number • $title' : title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          VelvetPress(
            onTap: onTapEmail,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.mail_outline_rounded,
                      color: AppColors.roseGold, size: 15),
                  SizedBox(width: 7),
                  Text(
                    'Copy support@vivr.in',
                    style: TextStyle(
                      color: AppColors.roseGold,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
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

/// Mandatory 18+ Terms & Conditions + Privacy Policy acceptance modal shown
/// once when a user enters the Home tab after login/onboarding.
class TermsAcceptanceDialog extends StatefulWidget {
  const TermsAcceptanceDialog({super.key});

  static Future<void> showIfNeeded(BuildContext context) async {
    final accepted = await SessionService.hasAcceptedTerms();
    if (accepted || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (_) => const TermsAcceptanceDialog(),
    );
  }

  @override
  State<TermsAcceptanceDialog> createState() => _TermsAcceptanceDialogState();
}

class _TermsAcceptanceDialogState extends State<TermsAcceptanceDialog> {
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.obsidianCard,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.roseGold.withValues(alpha: 0.18),
                blurRadius: 30,
                spreadRadius: -6,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(AppConstants.logoPath, height: 32, fit: BoxFit.contain),
              const SizedBox(height: 14),
              const Text(
                'Before You Step In',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Vivr is an 18+ verified community by Sivon Technologies. Please review and accept our Terms & Privacy Policy to continue.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const TermsConditionsPage()),
                    ),
                    child: const Text(
                      'Terms & Conditions',
                      style: TextStyle(
                        color: AppColors.roseGold,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const Text('•', style: TextStyle(color: AppColors.textMuted)),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const PrivacyPolicyPage()),
                    ),
                    child: const Text(
                      'Privacy Policy',
                      style: TextStyle(
                        color: AppColors.roseGold,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _checked = !_checked);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _checked
                          ? AppColors.roseGold.withValues(alpha: 0.6)
                          : AppColors.glassBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _checked,
                        activeColor: AppColors.roseGold,
                        checkColor: AppColors.obsidian,
                        side: const BorderSide(color: AppColors.textSecondary),
                        onChanged: (v) {
                          HapticFeedback.selectionClick();
                          setState(() => _checked = v ?? false);
                        },
                      ),
                      const Expanded(
                        child: Text(
                          'I confirm I am 18+ and agree to Vivr’s Terms & Conditions and Privacy Policy.',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              VelvetPress(
                onTap: _checked
                    ? () async {
                        HapticFeedback.mediumImpact();
                        await SessionService.setTermsAccepted(true);
                        if (context.mounted) Navigator.of(context).pop();
                      }
                    : null,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _checked ? 1.0 : 0.42,
                  child: Container(
                    height: 48,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradientHorizontal,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'Agree & Continue',
                      style: TextStyle(
                        color: AppColors.obsidian,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
