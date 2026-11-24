import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';

enum AuthButtonType { gradient, dark, glass }

class AuthButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Widget? iconWidget;
  final AuthButtonType type;
  final VoidCallback onTap;

  const AuthButton({
    super.key,
    required this.label,
    required this.type,
    required this.onTap,
    this.icon,
    this.iconWidget,
  });

  @override
  State<AuthButton> createState() => _AuthButtonState();
}

class _AuthButtonState extends State<AuthButton>
    with TickerProviderStateMixin {
  late AnimationController _pressCtrl;
  late Animation<double> _scaleAnim;

  // Shimmer for gradient button (only created for gradient type)
  AnimationController? _shimmerCtrl;

  @override
  void initState() {
    super.initState();

    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _pressCtrl, curve: Curves.easeInOut),
    );

    // Shimmer loop for gradient button
    if (widget.type == AuthButtonType.gradient) {
      _shimmerCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 4000),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    _shimmerCtrl?.dispose();
    super.dispose();
  }

  void _onTapDown(_) {
    _pressCtrl.forward();
    HapticFeedback.lightImpact();
  }

  void _onTapUp(_) {
    _pressCtrl.reverse();
    widget.onTap();
  }

  void _onTapCancel() => _pressCtrl.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: _buildButton(),
      ),
    );
  }

  Widget _buildButton() {
    switch (widget.type) {
      case AuthButtonType.gradient:
        return _GradientButton(
          label: widget.label,
          icon: widget.icon,
          iconWidget: widget.iconWidget,
          shimmerCtrl: _shimmerCtrl!,
        );
      case AuthButtonType.dark:
        return _DarkButton(
          label: widget.label,
          icon: widget.icon,
          iconWidget: widget.iconWidget,
        );
      case AuthButtonType.glass:
        return _GlassButton(
          label: widget.label,
          icon: widget.icon,
          iconWidget: widget.iconWidget,
        );
    }
  }
}

// ── Gradient Button (Phone CTA) ──
class _GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? iconWidget;
  final AnimationController shimmerCtrl;

  const _GradientButton({
    required this.label,
    required this.shimmerCtrl,
    this.icon,
    this.iconWidget,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shimmerCtrl,
      builder: (_, child) {
        return Container(
          height: 58,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.roseGold, AppColors.accentMid, AppColors.electricViolet],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.electricViolet.withOpacity(0.35),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child!,
              // Shimmer sweep
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AnimatedBuilder(
                  animation: shimmerCtrl,
                  builder: (_, __) {
                    final x = (shimmerCtrl.value * 2 - 0.5);
                    return ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white.withOpacity(0.12),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.5, 1.0],
                        begin: Alignment(x - 1, 0),
                        end: Alignment(x + 1, 0),
                      ).createShader(bounds),
                      child: Container(
                        height: 58,
                        color: Colors.white,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
      child: _ButtonContent(
        label: label,
        icon: icon,
        iconWidget: iconWidget,
        textColor: Colors.white,
        iconColor: Colors.white,
      ),
    );
  }
}

// ── Dark Button (Apple) ──
class _DarkButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? iconWidget;

  const _DarkButton({required this.label, this.icon, this.iconWidget});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.obsidianCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder, width: 1),
      ),
      child: _ButtonContent(
        label: label,
        icon: icon,
        iconWidget: iconWidget,
        textColor: AppColors.textPrimary,
        iconColor: AppColors.textPrimary,
      ),
    );
  }
}

// ── Glass Button (Google) ──
class _GlassButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? iconWidget;

  const _GlassButton({required this.label, this.icon, this.iconWidget});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder, width: 1),
      ),
      child: _ButtonContent(
        label: label,
        icon: icon,
        iconWidget: iconWidget,
        textColor: AppColors.textPrimary,
        iconColor: AppColors.textSecondary,
      ),
    );
  }
}

// ── Shared Button Content ──
class _ButtonContent extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? iconWidget;
  final Color textColor;
  final Color iconColor;

  const _ButtonContent({
    required this.label,
    required this.textColor,
    required this.iconColor,
    this.icon,
    this.iconWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          if (iconWidget != null)
            iconWidget!
          else if (icon != null)
            Icon(icon, color: iconColor, size: 20),
          const Spacer(),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          const SizedBox(width: 34), // balance icon on left
        ],
      ),
    );
  }
}

// ── Circular brand logo badge (Google / Apple / Phone) ──
class AuthLogoBadge extends StatelessWidget {
  final String? assetPath;
  final IconData? icon;
  final Color background;
  final Color iconColor;
  final double padding;
  final Color? tint;

  const AuthLogoBadge({
    super.key,
    this.assetPath,
    this.icon,
    this.background = Colors.white,
    this.iconColor = Colors.black,
    this.padding = 7,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: assetPath != null
          ? Image.asset(assetPath!, fit: BoxFit.contain, filterQuality: FilterQuality.high, color: tint)
          : Icon(icon, color: iconColor, size: 18),
    );
  }
}
