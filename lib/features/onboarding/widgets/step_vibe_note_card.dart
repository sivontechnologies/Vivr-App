import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

class StepVibeNoteCard extends StatefulWidget {
  final OnboardingDraft draft;
  final VoidCallback onChanged;
  final VoidCallback onContinue;

  const StepVibeNoteCard({
    super.key,
    required this.draft,
    required this.onChanged,
    required this.onContinue,
  });

  @override
  State<StepVibeNoteCard> createState() => _StepVibeNoteCardState();
}

class _StepVibeNoteCardState extends State<StepVibeNoteCard> {
  late final TextEditingController _cityCtrl;
  late final TextEditingController _promptCtrl;
  final _cityFocus = FocusNode();
  final _promptFocus = FocusNode();
  bool _cityFocused = false;
  bool _promptFocused = false;

  @override
  void initState() {
    super.initState();
    _cityCtrl = TextEditingController(text: widget.draft.city);
    _promptCtrl = TextEditingController(text: widget.draft.vibePrompt);
    _cityFocus.addListener(() {
      if (mounted) setState(() => _cityFocused = _cityFocus.hasFocus);
    });
    _promptFocus.addListener(() {
      if (mounted) setState(() => _promptFocused = _promptFocus.hasFocus);
    });
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    _promptCtrl.dispose();
    _cityFocus.dispose();
    _promptFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = widget.draft.city.trim().isNotEmpty &&
        widget.draft.vibePrompt.trim().length >= 6;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'STEP 03 • VIBE SIGNATURE',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Set your evening\nfrequency.',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.3,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'Neighborhood / City',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: VivrCurves.velvet,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _cityFocused
                            ? AppColors.roseGold.withValues(alpha: 0.65)
                            : AppColors.glassBorder,
                      ),
                    ),
                    child: TextField(
                      controller: _cityCtrl,
                      focusNode: _cityFocus,
                      textCapitalization: TextCapitalization.words,
                      cursorColor: AppColors.electricViolet,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'e.g., South Delhi, Noida, Bandra',
                        hintStyle: TextStyle(color: AppColors.textMuted),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                      onChanged: (v) {
                        widget.draft.city = v;
                        widget.onChanged();
                        setState(() {});
                      },
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Text(
                    'Your One-Line Vibe Prompt',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: VivrCurves.velvet,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _promptFocused
                            ? AppColors.electricViolet.withValues(alpha: 0.7)
                            : AppColors.glassBorder,
                      ),
                    ),
                    child: TextField(
                      controller: _promptCtrl,
                      focusNode: _promptFocus,
                      maxLines: 2,
                      maxLength: 72,
                      cursorColor: AppColors.electricViolet,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                      decoration: const InputDecoration(
                        counterStyle: TextStyle(color: AppColors.textMuted, fontSize: 11),
                        hintText: 'Late-night coffee & candid film photos',
                        hintStyle: TextStyle(color: AppColors.textMuted),
                        border: InputBorder.none,
                      ),
                      onChanged: (v) {
                        widget.draft.vibePrompt = v;
                        widget.onChanged();
                        setState(() {});
                      },
                    ),
                  ),

                  const SizedBox(height: 14),
                  const Text(
                    'Curated prompts',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: VivrMockData.vibePromptOptions.map((option) {
                      final selected = widget.draft.vibePrompt.trim() == option;
                      return VelvetPress(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _promptCtrl.text = option;
                          widget.draft.vibePrompt = option;
                          widget.onChanged();
                          setState(() {});
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          curve: VivrCurves.velvet,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFF1A1522)
                                : AppColors.glassFill,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? AppColors.electricViolet.withValues(alpha: 0.75)
                                  : AppColors.glassBorder,
                            ),
                          ),
                          child: Text(
                            option,
                            style: TextStyle(
                              color: selected
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          VelvetGradientButton(
            label: 'Continue to Verification',
            enabled: canContinue,
            onTap: widget.onContinue,
          ),
        ],
      ),
    );
  }
}
