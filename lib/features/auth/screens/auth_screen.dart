import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../widgets/phone_auth_sheet.dart';
import '../widgets/auth_button.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  // Entrance animations
  late AnimationController _entranceController;
  late Animation<double> _logoOpacity;
  late Animation<Offset> _logoSlide;
  late Animation<double> _headlineOpacity;
  late Animation<Offset> _headlineSlide;
  late Animation<double> _dockOpacity;
  late Animation<Offset> _dockSlide;

  // Phone sheet expansion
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

  void _handleGoogleTap() {
    HapticFeedback.lightImpact();
    // TODO: Google Sign In
  }

  void _handleAppleTap() {
    HapticFeedback.lightImpact();
    // TODO: Apple Sign In
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Ambient Aura Background ──
          _AmbientBackground(),

          // ── Main Layout ──
          SafeArea(
            child: Column(
              children: [
                // Top 45% — Logo + Headlines
                Expanded(
                  flex: 45,
                  child: _TopSection(
                    logoOpacity: _logoOpacity,
                    logoSlide: _logoSlide,
                    headlineOpacity: _headlineOpacity,
                    headlineSlide: _headlineSlide,
                  ),
                ),

                // Bottom 55% — Glass Auth Dock
                Expanded(
                  flex: 55,
                  child: SlideTransition(
                    position: _dockSlide,
                    child: FadeTransition(
                      opacity: _dockOpacity,
                      child: _phoneExpanded
                          ? PhoneAuthSheet(
                              onBack: () => setState(() => _phoneExpanded = false),
                            )
                          : _AuthDock(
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

// ── Ambient Background ──
class _AmbientBackground extends StatefulWidget {
  @override
  State<_AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<_AmbientBackground>
    with SingleTickerProviderStateMixin {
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
        final t = _ctrl.value;
        return CustomPaint(
          painter: _AuthAuraPainter(t: t),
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

    // Rose — top right
    _drawAura(canvas, Offset(w * 0.8, h * 0.15), 300 * scale, const Color(0x25FF968A));
    // Violet — bottom left
    _drawAura(canvas, Offset(w * 0.1, h * 0.75), 350 * scale, const Color(0x20C679E3));
    // Pink — center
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

// ── Top Section ──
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo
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

          // Headline
          SlideTransition(
            position: headlineSlide,
            child: FadeTransition(
              opacity: headlineOpacity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // "Beyond the swipe." with gradient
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

                  // Sub-headline
                  const Text(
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
    );
  }
}

// ── Auth Dock ──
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
          border: const Border(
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle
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

                // Phone CTA — primary gradient
                AuthButton(
                  label: 'Continue with Phone Number',
                  icon: Icons.phone_outlined,
                  type: AuthButtonType.gradient,
                  onTap: onPhoneTap,
                ),

                const SizedBox(height: 14),

                // Apple — dark matte
                AuthButton(
                  label: 'Continue with Apple',
                  iconWidget: const _AppleIcon(),
                  type: AuthButtonType.dark,
                  onTap: onAppleTap,
                ),

                const SizedBox(height: 14),

                // Google — dark glass
                AuthButton(
                  label: 'Continue with Google',
                  iconWidget: const _GoogleIcon(),
                  type: AuthButtonType.glass,
                  onTap: onGoogleTap,
                ),

                const Spacer(),

                // Legal footer
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(text: 'By continuing, you agree to Vivr\'s '),
                          TextSpan(
                            text: 'Terms',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          TextSpan(text: ' & '),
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
    );
  }
}

// ── Apple Icon ──
class _AppleIcon extends StatelessWidget {
  const _AppleIcon();
  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.apple, color: Colors.white, size: 22);
  }
}

// ── Google Icon ──
class _GoogleIcon extends StatelessWidget {
  const _GoogleIcon();
  @override
  Widget build(BuildContext context) {
    return const Text(
      'G',
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        letterSpacing: -0.5,
      ),
    );
  }
}
