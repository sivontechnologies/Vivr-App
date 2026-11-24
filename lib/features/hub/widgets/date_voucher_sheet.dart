import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

/// Screen 8 Part A: "Ask for Coffee / Date Voucher" Modal (Feature #5 — Real-World Cafe Perks).
class DateVoucherSheet extends StatefulWidget {
  final VerifiedProfile partner;
  final ValueChanged<String>? onTimeSuggested;

  const DateVoucherSheet({
    super.key,
    required this.partner,
    this.onTimeSuggested,
  });

  static Future<void> show(
    BuildContext context,
    VerifiedProfile partner, {
    ValueChanged<String>? onTimeSuggested,
  }) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DateVoucherSheet(
        partner: partner,
        onTimeSuggested: onTimeSuggested,
      ),
    );
  }

  @override
  State<DateVoucherSheet> createState() => _DateVoucherSheetState();
}

class _DateVoucherSheetState extends State<DateVoucherSheet> {
  bool _dualPassActive = false;
  String? _selectedTime;

  static const List<String> _suggestedTimes = [
    'Tonight • 8:30 PM',
    'Tomorrow • 6:00 PM',
    'Sunday • 4:30 PM',
  ];

  void _toggleDualPass() {
    HapticFeedback.heavyImpact();
    setState(() => _dualPassActive = !_dualPassActive);
  }

  void _pickTime(String time) {
    HapticFeedback.lightImpact();
    setState(() => _selectedTime = time);
    widget.onTimeSuggested?.call(time);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.obsidianCard,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        content: Text(
          'Date time suggested: $time at Noir Roastery.',
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
        ),
        duration: const Duration(milliseconds: 1800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.partner;
    final yourCode = 'VIVR-YOU-784';
    final partnerCode = 'VIVR-${p.name.toUpperCase()}-921';

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xF2101016),
            border: Border(top: BorderSide(color: AppColors.glassBorder)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.glassBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Date Perks & Lounge Pass',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _dualPassActive
                              ? const Color(0xFF13221D)
                              : AppColors.glassFill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _dualPassActive
                                ? AppColors.success.withValues(alpha: 0.5)
                                : AppColors.glassBorder,
                          ),
                        ),
                        child: Text(
                          _dualPassActive
                              ? 'Dual Pass Active'
                              : 'Locked • Needs Both',
                          style: TextStyle(
                            color: _dualPassActive
                                ? AppColors.success
                                : AppColors.roseGold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // ── Sleek Dark Pass Card (#121219, 1px gradient/glass border, 24px radius) ──
                  GradientBorderContainer(
                    borderRadius: 24,
                    strokeWidth: 1.2,
                    fillColor: const Color(0xFF121219),
                    gradient: LinearGradient(
                      colors: [
                        _dualPassActive
                            ? AppColors.success.withValues(alpha: 0.6)
                            : AppColors.roseGold.withValues(alpha: 0.45),
                        _dualPassActive
                            ? AppColors.success.withValues(alpha: 0.6)
                            : AppColors.electricViolet.withValues(alpha: 0.45),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_dualPassActive
                                ? AppColors.success
                                : AppColors.electricViolet)
                            .withValues(alpha: 0.12),
                        blurRadius: 24,
                      ),
                    ],
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Partner cafe preview + offer tag
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.local_cafe_rounded,
                                          color: AppColors.roseGold, size: 16),
                                      const SizedBox(width: 7),
                                      const Flexible(
                                        child: Text(
                                          'Noir Roastery',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  const Text(
                                    'Select Partner Lounge • 24-Hr Check',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradientHorizontal,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                '25% Off First Date',
                                style: TextStyle(
                                  color: AppColors.obsidian,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // ── Dual-QR Unlock Status (Your QR & Match QR) ──
                        Row(
                          children: [
                            // Your QR Slot
                            Expanded(
                              child: _QrSlot(
                                title: 'Your QR',
                                code: yourCode,
                                active: _dualPassActive,
                              ),
                            ),
                            const SizedBox(width: 14),
                            // Match QR Slot
                            Expanded(
                              child: _QrSlot(
                                title: "${p.name}'s QR",
                                code: partnerCode,
                                active: _dualPassActive,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Status subtitle inside card
                        Center(
                          child: Text(
                            _dualPassActive
                                ? 'Dual Pass Unlocked • Present QR at billing'
                                : 'Locked until both scan • Real chemistry unlocked',
                            style: TextStyle(
                              color: _dualPassActive
                                  ? AppColors.success
                                  : AppColors.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Action to Toggle / Generate Pass
                  VelvetGradientButton(
                    label: _dualPassActive
                        ? 'Dual Pass Active (Verified)'
                        : 'Generate / Scan Pass',
                    icon: _dualPassActive
                        ? Icons.check_circle_rounded
                        : Icons.qr_code_scanner_rounded,
                    height: 52,
                    onTap: _toggleDualPass,
                  ),

                  const SizedBox(height: 22),

                  // ── Secondary Action: "Suggest Time" quick pills ──
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'SUGGEST DATE TIME',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _suggestedTimes.map((time) {
                      final selected = _selectedTime == time;
                      return VelvetPress(
                        onTap: () => _pickTime(time),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.electricViolet.withValues(alpha: 0.18)
                                : AppColors.glassFill,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? AppColors.electricViolet
                                  : AppColors.glassBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.access_time_rounded,
                                color: selected
                                    ? AppColors.electricViolet
                                    : AppColors.textMuted,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                time,
                                style: TextStyle(
                                  color: selected
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QrSlot extends StatelessWidget {
  final String title;
  final String code;
  final bool active;

  const _QrSlot({
    required this.title,
    required this.code,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F15),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active
              ? AppColors.success.withValues(alpha: 0.45)
              : AppColors.glassBorder,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(
                active
                    ? Icons.lock_open_rounded
                    : Icons.lock_outline_rounded,
                color: active ? AppColors.success : AppColors.textMuted,
                size: 13,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SizedBox(
              width: 80,
              height: 80,
              child: CustomPaint(painter: _MiniQrPainter(code, active)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            code,
            style: TextStyle(
              color: active ? AppColors.success : AppColors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniQrPainter extends CustomPainter {
  final String seed;
  final bool active;
  _MiniQrPainter(this.seed, this.active);

  @override
  void paint(Canvas canvas, Size size) {
    const n = 15;
    final cell = size.width / n;
    final paint = Paint()
      ..color = active ? const Color(0xFF0B0B0F) : const Color(0xFF6B7280);
    int h = seed.codeUnits.fold<int>(17, (a, b) => (a * 31 + b) & 0x7fffffff);

    bool inFinder(int x, int y) =>
        (x < 5 && y < 5) || (x >= n - 5 && y < 5) || (x < 5 && y >= n - 5);

    for (int y = 0; y < n; y++) {
      for (int x = 0; x < n; x++) {
        if (inFinder(x, y)) continue;
        h = (h * 1103515245 + 12345) & 0x7fffffff;
        if ((h >> 16) % 100 < 46) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell + 0.3, cell + 0.3),
            paint,
          );
        }
      }
    }

    void finder(int ox, int oy) {
      canvas.drawRect(
          Rect.fromLTWH(ox * cell, oy * cell, 5 * cell, 5 * cell), paint);
      canvas.drawRect(
        Rect.fromLTWH((ox + 1) * cell, (oy + 1) * cell, 3 * cell, 3 * cell),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
          Rect.fromLTWH((ox + 2) * cell, (oy + 2) * cell, 1 * cell, 1 * cell),
          paint);
    }

    finder(0, 0);
    finder(n - 5, 0);
    finder(0, n - 5);
  }

  @override
  bool shouldRepaint(covariant _MiniQrPainter old) =>
      old.seed != seed || old.active != active;
}
