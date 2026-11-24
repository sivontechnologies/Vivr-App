import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/constants/app_constants.dart';
import 'package:vivr/core/theme/app_colors.dart';

/// Full-bleed luxury curved header shell with scroll-linked parallax,
/// Rose-to-Violet rim glow, silky top edge fade scrim, and rubber-band overscroll.
class VivrCurvedHeaderPage extends StatefulWidget {
  final String subtitle;
  final String title;
  final Widget? trailing;
  final Widget body;
  final Widget? leading;

  const VivrCurvedHeaderPage({
    super.key,
    required this.subtitle,
    required this.title,
    required this.body,
    this.trailing,
    this.leading,
  });

  @override
  State<VivrCurvedHeaderPage> createState() => _VivrCurvedHeaderPageState();
}

class _VivrCurvedHeaderPageState extends State<VivrCurvedHeaderPage> {
  double _scrollOffset = 0.0;
  double _scrollProgress = 0.0;
  bool _overscrollHapticFired = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;

    final metrics = notification.metrics;
    final pixels = metrics.pixels;

    // Subtle tactile haptic tick on top rubber-band pull
    if (pixels < -38 && !_overscrollHapticFired) {
      _overscrollHapticFired = true;
      HapticFeedback.selectionClick();
    } else if (pixels >= -10 && _overscrollHapticFired) {
      _overscrollHapticFired = false;
    }

    final clampedOffset = pixels.clamp(0.0, 120.0);
    final maxExtent = metrics.maxScrollExtent;
    final progress = maxExtent > 0 ? (pixels / maxExtent).clamp(0.0, 1.0) : 0.0;

    if ((clampedOffset - _scrollOffset).abs() > 0.5 ||
        (progress - _scrollProgress).abs() > 0.005) {
      setState(() {
        _scrollOffset = clampedOffset;
        _scrollProgress = progress;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    // Normalized scroll factor (0.0 at rest -> 1.0 after 64px scroll)
    final t = (_scrollOffset / 64.0).clamp(0.0, 1.0);
    // Subtle pull-down stretch when overscrolling at top
    final pullStretch = _scrollOffset < 0 ? (-_scrollOffset * 0.15).clamp(0.0, 12.0) : 0.0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1.0 + (t * 0.45), -1.0),
          end: Alignment(1.0 - (t * 0.25), 1.0),
          colors: [
            Color.lerp(const Color(0xFF461D42), const Color(0xFF56214E), t)!,
            Color.lerp(const Color(0xFF2B153D), const Color(0xFF33184A), t)!,
            const Color(0xFF181128),
          ],
        ),
      ),
      child: Column(
        children: [
          // ── Top Header Area (scroll-linked parallax & subtle scale) ──
          Transform.translate(
            offset: Offset(0, (-t * 5.0) + pullStretch * 0.35),
            child: Transform.scale(
              scale: 1.0 - (t * 0.025),
              alignment: Alignment.bottomCenter,
              child: Opacity(
                opacity: 1.0 - (t * 0.12),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    topPadding + 14,
                    20,
                    22 - (t * 4.0),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            widget.leading ??
                                Container(
                                  width: 38,
                                  height: 38,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.16),
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(9),
                                    child: Image.asset(
                                      AppConstants.faviconPath,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.78),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.1,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    widget.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.7,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.trailing != null) ...[
                        const SizedBox(width: 10),
                        widget.trailing!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Curved Obsidian Body Sheet with Rim Glow & Edge Fade ──
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.obsidian,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
                border: Border(
                  top: BorderSide(
                    color: Color.lerp(
                      Colors.white.withValues(alpha: 0.08),
                      AppColors.roseGold.withValues(alpha: 0.42),
                      t,
                    )!,
                    width: 1 + (t * 0.4),
                  ),
                ),
                boxShadow: [
                  if (t > 0.02)
                    BoxShadow(
                      color: AppColors.electricViolet.withValues(alpha: 0.16 * t),
                      blurRadius: 18 * t,
                      offset: const Offset(0, -4),
                    ),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
                child: Stack(
                  children: [
                    // Scrollable content with iOS-style rubber-band physics
                    ScrollConfiguration(
                      behavior: const _VelvetScrollBehavior(),
                      child: NotificationListener<ScrollNotification>(
                        onNotification: _onScroll,
                        child: widget.body,
                      ),
                    ),

                    // Silky top edge fade scrim so cards melt under the curved rim
                    if (t > 0.01)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: 26,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: t,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppColors.obsidian,
                                    AppColors.obsidian.withValues(alpha: 0.65),
                                    AppColors.obsidian.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Subtle Rose-to-Violet scroll progress indicator along top center
                    if (t > 0.02)
                      Positioned(
                        top: 6,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Opacity(
                              opacity: t * 0.85,
                              child: Container(
                                width: 56,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: _scrollProgress.clamp(0.15, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: AppColors.primaryGradientHorizontal,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VelvetScrollBehavior extends ScrollBehavior {
  const _VelvetScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Clean overscroll without default Android blue/grey glow
    return child;
  }
}
