import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';

/// Weighted calm press wrapper (`scale(0.97)` + light haptic, no bounce).
class VelvetPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptic;

  const VelvetPress({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.enableHaptic = true,
  });

  @override
  State<VelvetPress> createState() => _VelvetPressState();
}

class _VelvetPressState extends State<VelvetPress>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: VivrCurves.microPress,
      reverseDuration: const Duration(milliseconds: 180),
    );
    _scale = Tween<double>(begin: 1.0, end: widget.pressedScale).animate(
      CurvedAnimation(parent: _ctrl, curve: VivrCurves.velvet),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleDown(_) {
    if (widget.onTap == null) return;
    _ctrl.forward();
    if (widget.enableHaptic) HapticFeedback.lightImpact();
  }

  void _handleUp(_) {
    _ctrl.reverse();
  }

  void _handleCancel() => _ctrl.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null ? _handleDown : null,
      onTapUp: widget.onTap != null ? _handleUp : null,
      onTapCancel: widget.onTap != null ? _handleCancel : null,
      onTap: widget.onTap != null
          ? () {
              _ctrl.reverse();
              widget.onTap!();
            }
          : null,
      child: ScaleTransition(
        scale: _scale,
        child: widget.child,
      ),
    );
  }
}

/// Primary Rose-to-Violet luxury CTA pill/button with disabled state & calm press.
class VelvetGradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final double height;
  final IconData? icon;

  const VelvetGradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.height = 56,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.38,
        duration: const Duration(milliseconds: 260),
        curve: VivrCurves.velvet,
        child: Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: enabled ? AppColors.primaryGradientHorizontal : null,
            color: enabled ? null : AppColors.obsidianCard,
            borderRadius: BorderRadius.circular(18),
            border: enabled
                ? null
                : Border.all(color: AppColors.glassBorder, width: 1),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppColors.electricViolet.withValues(alpha: 0.28),
                      blurRadius: 22,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: AppColors.obsidian, size: 18),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  color: enabled ? AppColors.obsidian : AppColors.textMuted,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle gradient hairline border container used for selected glass pills & spotlight cards.
class GradientBorderContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double strokeWidth;
  final Color fillColor;
  final Gradient gradient;
  final EdgeInsetsGeometry? padding;
  final List<BoxShadow>? boxShadow;

  const GradientBorderContainer({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.strokeWidth = 1.2,
    this.fillColor = AppColors.obsidianCard,
    this.gradient = AppColors.primaryGradientHorizontal,
    this.padding,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow,
      ),
      padding: EdgeInsets.all(strokeWidth),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(borderRadius - strokeWidth),
        ),
        child: child,
      ),
    );
  }
}
