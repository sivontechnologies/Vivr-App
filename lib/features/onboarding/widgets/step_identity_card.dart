import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

class StepIdentityCard extends StatefulWidget {
  final OnboardingDraft draft;
  final VoidCallback onChanged;
  final VoidCallback onContinue;

  const StepIdentityCard({
    super.key,
    required this.draft,
    required this.onChanged,
    required this.onContinue,
  });

  @override
  State<StepIdentityCard> createState() => _StepIdentityCardState();
}

class _StepIdentityCardState extends State<StepIdentityCard> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _dayCtrl;
  late final TextEditingController _monthCtrl;
  late final TextEditingController _yearCtrl;

  final _nameFocus = FocusNode();
  final _dayFocus = FocusNode();
  final _monthFocus = FocusNode();
  final _yearFocus = FocusNode();

  bool _nameFocused = false;
  bool _dobFocused = false;

  static const _genders = ['Woman', 'Man', 'Non-binary'];
  static const _preferences = ['Women', 'Men', 'Everyone'];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.draft.firstName);
    _dayCtrl = TextEditingController(text: widget.draft.day);
    _monthCtrl = TextEditingController(text: widget.draft.month);
    _yearCtrl = TextEditingController(text: widget.draft.year);

    _nameFocus.addListener(() {
      if (mounted) setState(() => _nameFocused = _nameFocus.hasFocus);
    });
    for (final node in [_dayFocus, _monthFocus, _yearFocus]) {
      node.addListener(() {
        if (mounted) {
          setState(() {
            _dobFocused =
                _dayFocus.hasFocus || _monthFocus.hasFocus || _yearFocus.hasFocus;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dayCtrl.dispose();
    _monthCtrl.dispose();
    _yearCtrl.dispose();
    _nameFocus.dispose();
    _dayFocus.dispose();
    _monthFocus.dispose();
    _yearFocus.dispose();
    super.dispose();
  }

  bool get _canProceed {
    final hasName = widget.draft.firstName.trim().length >= 2;
    final hasValidAge = widget.draft.calculatedAge != null;
    final hasGender = widget.draft.gender.isNotEmpty;
    return hasName && hasValidAge && hasGender;
  }

  @override
  Widget build(BuildContext context) {
    final age = widget.draft.calculatedAge;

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
                    'STEP 01 • PRESENCE',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Let’s set your\npresence.',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.3,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── First Name: Bottom-border glowing input ──
                  const _FieldLabel(text: 'First Name'),
                  const SizedBox(height: 8),
                  _GlowingUnderlineField(
                    focused: _nameFocused,
                    child: TextField(
                      controller: _nameCtrl,
                      focusNode: _nameFocus,
                      textCapitalization: TextCapitalization.words,
                      cursorColor: AppColors.electricViolet,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'How people know you',
                        hintStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 20,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -0.3,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      onChanged: (v) {
                        widget.draft.firstName = v;
                        widget.onChanged();
                        setState(() {});
                      },
                    ),
                  ),

                  const SizedBox(height: 26),

                  // ── Birthday: Sleek DD / MM / YYYY + live Age badge ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const _FieldLabel(text: 'Birthday'),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: VivrCurves.velvet,
                        child: age != null
                            ? Container(
                                key: ValueKey(age),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.glassFill,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.roseGold.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  '$age',
                                  style: const TextStyle(
                                    color: AppColors.roseGold,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              )
                            : const Text(
                                '18+ required',
                                key: ValueKey('hint'),
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: VivrCurves.velvet,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.glassFill,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _dobFocused
                            ? AppColors.electricViolet.withValues(alpha: 0.6)
                            : AppColors.glassBorder,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        _DateSegmentInput(
                          controller: _dayCtrl,
                          focusNode: _dayFocus,
                          hint: 'DD',
                          maxLength: 2,
                          flex: 2,
                          onChanged: (v) {
                            widget.draft.day = v;
                            if (v.length == 2) _monthFocus.requestFocus();
                            widget.onChanged();
                            setState(() {});
                          },
                        ),
                        const _DateDivider(),
                        _DateSegmentInput(
                          controller: _monthCtrl,
                          focusNode: _monthFocus,
                          hint: 'MM',
                          maxLength: 2,
                          flex: 2,
                          onChanged: (v) {
                            widget.draft.month = v;
                            if (v.length == 2) _yearFocus.requestFocus();
                            widget.onChanged();
                            setState(() {});
                          },
                        ),
                        const _DateDivider(),
                        _DateSegmentInput(
                          controller: _yearCtrl,
                          focusNode: _yearFocus,
                          hint: 'YYYY',
                          maxLength: 4,
                          flex: 3,
                          onChanged: (v) {
                            widget.draft.year = v;
                            if (v.length == 4) FocusScope.of(context).unfocus();
                            widget.onChanged();
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Gender: 3 Glass Selection Pills ──
                  const _FieldLabel(text: 'Identity'),
                  const SizedBox(height: 10),
                  Row(
                    children: _genders.map((g) {
                      final selected = widget.draft.gender == g;
                      final isLast = g == _genders.last;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: isLast ? 0 : 10),
                          child: _SelectionGlassPill(
                            label: g,
                            selected: selected,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.draft.gender = g;
                              widget.onChanged();
                              setState(() {});
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 22),

                  // ── Preference: Who you'd like to meet ──
                  const _FieldLabel(text: 'Interested In'),
                  const SizedBox(height: 10),
                  Row(
                    children: _preferences.map((p) {
                      final selected = widget.draft.preference == p;
                      final isLast = p == _preferences.last;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: isLast ? 0 : 10),
                          child: _SelectionGlassPill(
                            label: p,
                            selected: selected,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.draft.preference = p;
                              widget.onChanged();
                              setState(() {});
                            },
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
            label: 'Continue',
            enabled: _canProceed,
            onTap: widget.onContinue,
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.1,
      ),
    );
  }
}

class _GlowingUnderlineField extends StatelessWidget {
  final bool focused;
  final Widget child;

  const _GlowingUnderlineField({
    required this.focused,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: VivrCurves.velvet,
          height: focused ? 1.8 : 1.0,
          decoration: BoxDecoration(
            gradient: focused ? AppColors.primaryGradientHorizontal : null,
            color: focused ? null : AppColors.glassBorder,
            borderRadius: BorderRadius.circular(2),
            boxShadow: focused
                ? [
                    BoxShadow(
                      color: AppColors.roseGold.withValues(alpha: 0.35),
                      blurRadius: 10,
                      spreadRadius: 0.5,
                    ),
                    BoxShadow(
                      color: AppColors.electricViolet.withValues(alpha: 0.35),
                      blurRadius: 12,
                      spreadRadius: 0.5,
                    ),
                  ]
                : null,
          ),
        ),
      ],
    );
  }
}

class _DateSegmentInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final int maxLength;
  final int flex;
  final ValueChanged<String> onChanged;

  const _DateSegmentInput({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.maxLength,
    required this.flex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        cursorColor: AppColors.electricViolet,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(maxLength),
        ],
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 16,
            fontWeight: FontWeight.w400,
            letterSpacing: 1.0,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

class _DateDivider extends StatelessWidget {
  const _DateDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        '/',
        style: TextStyle(
          color: AppColors.textMuted,
          fontSize: 16,
          fontWeight: FontWeight.w300,
        ),
      ),
    );
  }
}

class _SelectionGlassPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SelectionGlassPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return VelvetPress(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: VivrCurves.velvet,
        height: 48,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradientHorizontal : null,
          color: selected ? null : AppColors.glassFill,
          borderRadius: BorderRadius.circular(16),
          border: selected
              ? null
              : Border.all(color: AppColors.glassBorder, width: 1),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.electricViolet.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        padding: selected ? const EdgeInsets.all(1.3) : EdgeInsets.zero,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF17131D) : Colors.transparent,
            borderRadius: BorderRadius.circular(14.7),
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.roseGold.withValues(alpha: 0.14),
                      AppColors.electricViolet.withValues(alpha: 0.12),
                    ],
                  )
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ),
    );
  }
}
