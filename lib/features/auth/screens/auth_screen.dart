import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/constants/app_constants.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/features/auth/widgets/phone_auth_sheet.dart';
import 'package:vivr/features/auth/widgets/auth_button.dart';
import 'package:vivr/features/hub/screens/vivr_main_shell.dart';
import 'package:vivr/features/onboarding/screens/onboarding_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late Animation<double> _logoOpacity;
  late Animation<Offset> _logoSlide;
  late Animation<double> _headlineOpacity;
  late Animation<Offset> _headlineSlide;
  late Animation<double> _dockOpacity;
  late Animation<Offset> _dockSlide;

  bool _phoneExpanded = false;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
      ),
    );
    _logoSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _headlineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.2, 0.6, curve: Curves.easeOut),
      ),
    );
    _headlineSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.2, 0.65, curve: Curves.easeOut),
      ),
    );

    _dockOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );
    _dockSlide = Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
      ),
    );

    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _handlePhoneTap() {
    HapticFeedback.lightImpact();
    setState(() => _phoneExpanded = true);
  }

  Future<void> _completeOAuth(Map<String, dynamic> res) async {
    if (res['success'] == true) {
      await SessionService.setLoggedIn(true);
      if (!mounted) return;
      final user = res['user'] as Map<String, dynamic>?;
      final isNewUser = res['isNewUser'] == true ||
          user == null ||
          (user['name'] ?? '').toString() == 'New Member';
      Navigator.of(context).pushAndRemoveUntil(
        VivrCurves.route(
          isNewUser ? const OnboardingScreen() : const VivrMainShell(),
        ),
        (route) => false,
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text((res['message'] ?? 'Sign in failed').toString()),
          backgroundColor: AppColors.obsidianCard,
        ),
      );
    }
  }

  void _handleGoogleTap() async {
    HapticFeedback.lightImpact();
    try {
      final account =
          await GoogleSignIn(scopes: ['email', 'profile']).signIn();
      if (account == null) return; // User cancelled
      final res = await ApiService.oauthLogin(
        account.email,
        account.displayName,
        'google',
      );
      await _completeOAuth(res);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Google Sign-In failed: $e'),
          backgroundColor: AppColors.obsidianCard,
        ),
      );
    }
  }

  void _handleAppleTap() async {
    HapticFeedback.lightImpact();
    try {
      final cred = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final email = cred.email ??
          '${cred.userIdentifier ?? DateTime.now().millisecondsSinceEpoch}@privaterelay.appleid.com';
      final fullName = [cred.givenName, cred.familyName]
          .whereType<String>()
          .join(' ')
          .trim();
      final res = await ApiService.oauthLogin(
        email,
        fullName.isEmpty ? null : fullName,
        'apple',
      );
      await _completeOAuth(res);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Apple Sign-In failed: $e'),
          backgroundColor: AppColors.obsidianCard,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isKeyboardOpen = bottomInset > 0;

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _AmbientBackground(),
          SafeArea(
            child: _phoneExpanded
                ? Stack(
                    children: [
                      // Top section stays fixed; keyboard simply overlays it.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: MediaQuery.of(context).size.height * 0.28,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 220),
                          opacity: isKeyboardOpen ? 0.0 : 1.0,
                          child: _TopSection(
                            logoOpacity: _logoOpacity,
                            logoSlide: _logoSlide,
                            headlineOpacity: _headlineOpacity,
                            headlineSlide: _headlineSlide,
                          ),
                        ),
                      ),
                      // Sheet is pinned to the bottom, lifted exactly by keyboard.
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: bottomInset),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight:
                                  MediaQuery.of(context).size.height * 0.72,
                            ),
                            child: PhoneAuthSheet(
                              onBack: () =>
                                  setState(() => _phoneExpanded = false),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(
                        flex: 45,
                        child: _TopSection(
                          logoOpacity: _logoOpacity,
                          logoSlide: _logoSlide,
                          headlineOpacity: _headlineOpacity,
                          headlineSlide: _headlineSlide,
                        ),
                      ),
                      Expanded(
                        flex: 55,
                        child: SlideTransition(
                          position: _dockSlide,
                          child: FadeTransition(
                            opacity: _dockOpacity,
                            child: _AuthDock(
                              onPhoneTap: _handlePhoneTap,
                              onGoogleTap: _handleGoogleTap,
                              onAppleTap: _handleAppleTap,
                            ),
                          ),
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

class _AmbientBackground extends StatefulWidget {
  @override
  State<_AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<_AmbientBackground>
    with TickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return CustomPaint(
          painter: _AuthAuraPainter(t: _ctrl.value),
          size: Size.infinite,
        );
      },
    );
  }
}

class _AuthAuraPainter extends CustomPainter {
  final double t;
  _AuthAuraPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final scale = 0.9 + t * 0.1;

    _drawAura(canvas, Offset(w * 0.8, h * 0.15), 300 * scale, const Color(0x25FF968A));
    _drawAura(canvas, Offset(w * 0.1, h * 0.75), 350 * scale, const Color(0x20C679E3));
    _drawAura(canvas, Offset(w * 0.5, h * 0.45), 200 * (1 - t * 0.1), const Color(0x15E879A0));
  }

  void _drawAura(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(colors: [color, Colors.transparent])
          .createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_AuthAuraPainter old) => old.t != t;
}

class _TopSection extends StatelessWidget {
  final Animation<double> logoOpacity;
  final Animation<Offset> logoSlide;
  final Animation<double> headlineOpacity;
  final Animation<Offset> headlineSlide;

  const _TopSection({
    required this.logoOpacity,
    required this.logoSlide,
    required this.headlineOpacity,
    required this.headlineSlide,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: MediaQuery.of(context).size.width - 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SlideTransition(
                position: logoSlide,
                child: FadeTransition(
                  opacity: logoOpacity,
                  child: Center(
                    child: Image.asset(
                      AppConstants.faviconPath,
                      width: 90,
                      height: 90,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 36),
              SlideTransition(
                position: headlineSlide,
                child: FadeTransition(
                  opacity: headlineOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) => AppColors.primaryGradient.createShader(bounds),
                        child: const Text(
                          'Beyond the swipe.',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.5,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Live the vibe. 100% selfie-verified\nconnections.',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                          height: 1.6,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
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

class _AuthDock extends StatelessWidget {
  final VoidCallback onPhoneTap;
  final VoidCallback onGoogleTap;
  final VoidCallback onAppleTap;

  const _AuthDock({
    required this.onPhoneTap,
    required this.onGoogleTap,
    required this.onAppleTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(32),
            topRight: Radius.circular(32),
          ),
          border: Border(
            top: BorderSide(color: AppColors.glassBorder, width: 1),
            left: BorderSide(color: AppColors.glassBorder, width: 1),
            right: BorderSide(color: AppColors.glassBorder, width: 1),
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(32),
            topRight: Radius.circular(32),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 28),
                    decoration: BoxDecoration(
                      color: AppColors.glassBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                AuthButton(
                  label: 'Continue with Phone Number',
                  iconWidget: AuthLogoBadge(
                    icon: Icons.phone_rounded,
                    background: Colors.white.withValues(alpha: 0.22),
                    iconColor: Colors.white,
                  ),
                  type: AuthButtonType.gradient,
                  onTap: onPhoneTap,
                ),
                const SizedBox(height: 14),
                AuthButton(
                  label: 'Continue with Apple',
                  iconWidget: AuthLogoBadge(
                    assetPath: 'assets/images/apple_logo.png',
                    padding: 8,
                    tint: Colors.white,
                    background: Colors.white.withValues(alpha: 0.10),
                  ),
                  type: AuthButtonType.dark,
                  onTap: onAppleTap,
                ),
                const SizedBox(height: 14),
                AuthButton(
                  label: 'Continue with Google',
                  iconWidget: const AuthLogoBadge(
                    assetPath: 'assets/images/google_logo.webp',
                    padding: 7,
                  ),
                  type: AuthButtonType.glass,
                  onTap: onGoogleTap,
                ),
                const Spacer(),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          height: 1.5,
                        ),
                        children: [
                          const TextSpan(text: 'By continuing, you agree to Vivr\'s '),
                          TextSpan(
                            text: 'Terms',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          const TextSpan(text: ' & '),
                          TextSpan(
                            text: 'Privacy Policy',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
