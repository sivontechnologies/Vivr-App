import 'package:flutter/material.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/constants/app_constants.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/features/auth/screens/auth_screen.dart';
import 'package:vivr/features/hub/screens/vivr_main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late Animation<double> _logoOpacity;
  late Animation<double> _logoScale;

  late AnimationController _sivonController;
  late Animation<double> _sivonOpacity;

  late AnimationController _auraController;

  late AnimationController _glideController;
  late Animation<double> _glideOffset;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOut),
    );

    _sivonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _sivonOpacity = Tween<double>(begin: 0.0, end: 0.4).animate(
      CurvedAnimation(parent: _sivonController, curve: Curves.easeOut),
    );

    _auraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _glideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _glideOffset = Tween<double>(begin: 0.0, end: -80.0).animate(
      CurvedAnimation(parent: _glideController, curve: Curves.easeInOut),
    );

    _startSequence();
  }

  void _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _logoController.forward();

    await Future.delayed(const Duration(milliseconds: 500));
    _sivonController.forward();

    await Future.delayed(Duration(
      milliseconds: AppConstants.splashDuration - 700,
    ));

    _navigateBasedOnSession();
  }

  void _navigateBasedOnSession() async {
    final isLoggedIn = await SessionService.isLoggedIn();

    if (!mounted) return;

    if (isLoggedIn) {
      final draft = await SessionService.getUserDraft();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        VivrCurves.route(VivrMainShell(userDraft: draft)),
      );
    } else {
      await _glideController.forward();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const AuthScreen(),
          transitionDuration: const Duration(milliseconds: 500),
          transitionsBuilder: (_, anim, __, child) {
            return FadeTransition(opacity: anim, child: child);
          },
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _sivonController.dispose();
    _auraController.dispose();
    _glideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Breathing Aura
          AnimatedBuilder(
            animation: _auraController,
            builder: (_, __) {
              return CustomPaint(
                painter: _AuraPainter(animValue: _auraController.value),
              );
            },
          ),

          // Center Content
          AnimatedBuilder(
            animation: _glideController,
            builder: (_, child) {
              return Transform.translate(
                offset: Offset(0, _glideOffset.value),
                child: child,
              );
            },
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo
                  AnimatedBuilder(
                    animation: _logoController,
                    builder: (_, child) {
                      return Opacity(
                        opacity: _logoOpacity.value,
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: child,
                        ),
                      );
                    },
                    child: Image.asset(
                      AppConstants.faviconPath,
                      width: 120,
                      height: 120,
                      fit: BoxFit.contain,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Sivon Credit
                  AnimatedBuilder(
                    animation: _sivonController,
                    builder: (_, __) {
                      return Opacity(
                        opacity: _sivonOpacity.value,
                        child: Text(
                          AppConstants.sivonCredit,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5,
                          ),
                        ),
                      );
                    },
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

class _AuraPainter extends CustomPainter {
  final double animValue;
  _AuraPainter({required this.animValue});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final scale = 0.85 + (animValue * 0.15);

    final rosePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0x30FF968A),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(cx - 80, cy - 100),
        radius: 320 * scale,
      ));
    canvas.drawCircle(Offset(cx - 80, cy - 100), 320 * scale, rosePaint);

    final violetPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0x28C679E3),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(cx + 100, cy + 120),
        radius: 280 * scale,
      ));
    canvas.drawCircle(Offset(cx + 100, cy + 120), 280 * scale, violetPaint);
  }

  @override
  bool shouldRepaint(_AuraPainter old) => old.animValue != animValue;
}
