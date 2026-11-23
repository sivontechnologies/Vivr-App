import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';

class PhoneAuthSheet extends StatefulWidget {
  final VoidCallback onBack;

  const PhoneAuthSheet({super.key, required this.onBack});

  @override
  State<PhoneAuthSheet> createState() => _PhoneAuthSheetState();
}

class _PhoneAuthSheetState extends State<PhoneAuthSheet>
    with SingleTickerProviderStateMixin {
  // State
  bool _otpSent = false;
  bool _isLoading = false;
  String _selectedCode = '+91';
  String _phone = '';
  String _otp = '';
  int _resendSeconds = AppConstants.otpTimeoutSeconds;
  Timer? _resendTimer;

  // Controllers
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _phoneFocus = FocusNode();
  final _otpFocus = FocusNode();

  // Entrance animation
  late AnimationController _sheetCtrl;
  late Animation<double> _sheetOpacity;
  late Animation<Offset> _sheetSlide;

  @override
  void initState() {
    super.initState();
    _sheetCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _sheetOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _sheetCtrl, curve: Curves.easeOut),
    );
    _sheetSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _sheetCtrl, curve: Curves.easeOut),
    );
    _sheetCtrl.forward();

    // Auto-focus phone input
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _phoneFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _sheetCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _phoneFocus.dispose();
    _otpFocus.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendSeconds = AppConstants.otpTimeoutSeconds;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        if (_resendSeconds > 0) {
          _resendSeconds--;
        } else {
          t.cancel();
        }
      });
    });
  }

  Future<void> _sendOtp() async {
    if (_phone.length < 10) return;
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    await Future.delayed(const Duration(seconds: 1)); // simulate API

    // TODO: Supabase phone OTP
    // await Supabase.instance.client.auth.signInWithOtp(phone: '$_selectedCode$_phone');

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _otpSent = true;
    });
    _startResendTimer();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _otpFocus.requestFocus();
    });
  }

  Future<void> _verifyOtp() async {
    if (_otp.length < AppConstants.otpLength) return;
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    await Future.delayed(const Duration(seconds: 1)); // simulate verify

    // TODO: Supabase OTP verify
    // await Supabase.instance.client.auth.verifyOTP(phone: '$_selectedCode$_phone', token: _otp, type: OtpType.sms);

    if (!mounted) return;
    setState(() => _isLoading = false);
    // Navigate to home / onboarding
    Navigator.of(context).pushReplacementNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _sheetSlide,
      child: FadeTransition(
        opacity: _sheetOpacity,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(context).viewInsets.bottom,
          ),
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
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            if (_otpSent) {
                              setState(() { _otpSent = false; _otpCtrl.clear(); });
                            } else {
                              widget.onBack();
                            }
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.glassFill,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.glassBorder),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: AppColors.textSecondary,
                              size: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            _otpSent ? 'Enter OTP' : 'Your Phone Number',
                            key: ValueKey(_otpSent),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        _otpSent
                            ? 'We sent a 6-digit code to\n$_selectedCode ${'•' * 6}${_phone.substring(_phone.length > 4 ? _phone.length - 4 : 0)}'
                            : 'We\'ll send you a one-time verification code.',
                        key: ValueKey(_otpSent),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Phone Input ──
                    if (!_otpSent)
                      _PhoneInput(
                        controller: _phoneCtrl,
                        focusNode: _phoneFocus,
                        selectedCode: _selectedCode,
                        onCodeChanged: (code) => setState(() => _selectedCode = code),
                        onPhoneChanged: (p) => setState(() => _phone = p),
                      ),

                    // ── OTP Input ──
                    if (_otpSent)
                      _OtpInput(
                        controller: _otpCtrl,
                        focusNode: _otpFocus,
                        onCompleted: (otp) {
                          setState(() => _otp = otp);
                          _verifyOtp();
                        },
                      ),

                    const SizedBox(height: 24),

                    // ── CTA Button ──
                    if (!_otpSent)
                      _GradientCTAButton(
                        label: 'Send Verification Code',
                        isLoading: _isLoading,
                        enabled: _phone.length >= 10,
                        onTap: _sendOtp,
                      ),

                    if (_otpSent) ...[
                      _GradientCTAButton(
                        label: 'Verify & Continue',
                        isLoading: _isLoading,
                        enabled: _otp.length >= AppConstants.otpLength,
                        onTap: _verifyOtp,
                      ),

                      const SizedBox(height: 16),

                      // Resend
                      Center(
                        child: _resendSeconds > 0
                            ? Text(
                                'Resend code in ${_resendSeconds}s',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                ),
                              )
                            : GestureDetector(
                                onTap: _sendOtp,
                                child: const Text(
                                  'Resend Code',
                                  style: TextStyle(
                                    color: AppColors.electricViolet,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Phone Input Widget ──
class _PhoneInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String selectedCode;
  final ValueChanged<String> onCodeChanged;
  final ValueChanged<String> onPhoneChanged;

  const _PhoneInput({
    required this.controller,
    required this.focusNode,
    required this.selectedCode,
    required this.onCodeChanged,
    required this.onPhoneChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          // Country code selector
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              _showCountryPicker(context, onCodeChanged);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: const BoxDecoration(
                border: Border(
                  right: BorderSide(color: AppColors.glassBorder),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    selectedCode,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textMuted, size: 18),
                ],
              ),
            ),
          ),

          // Phone number field
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              onChanged: onPhoneChanged,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                hintText: '00000 00000',
                hintStyle: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 18,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 16),
              ),
              cursorColor: AppColors.electricViolet,
            ),
          ),
        ],
      ),
    );
  }

  void _showCountryPicker(BuildContext context, ValueChanged<String> onSelect) {
    final codes = ['+91', '+1', '+44', '+61', '+971', '+65', '+81', '+49'];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.obsidianCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ListView.builder(
        shrinkWrap: true,
        itemCount: codes.length,
        itemBuilder: (_, i) => ListTile(
          title: Text(codes[i], style: const TextStyle(color: AppColors.textPrimary)),
          onTap: () {
            onSelect(codes[i]);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }
}

// ── OTP Input Widget ──
class _OtpInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onCompleted;

  const _OtpInput({
    required this.controller,
    required this.focusNode,
    required this.onCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: AppConstants.otpLength,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (v) {
        if (v.length == AppConstants.otpLength) onCompleted(v);
      },
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: 12,
      ),
      decoration: InputDecoration(
        counterText: '',
        hintText: '------',
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          letterSpacing: 12,
          fontSize: 28,
        ),
        filled: true,
        fillColor: const Color(0xFF1A1A24),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.electricViolet, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 18),
      ),
      cursorColor: AppColors.electricViolet,
    );
  }
}

// ── Gradient CTA Button ──
class _GradientCTAButton extends StatefulWidget {
  final String label;
  final bool isLoading;
  final bool enabled;
  final VoidCallback onTap;

  const _GradientCTAButton({
    required this.label,
    required this.isLoading,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_GradientCTAButton> createState() => _GradientCTAButtonState();
}

class _GradientCTAButtonState extends State<_GradientCTAButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _scale = Tween<double>(begin: 1.0, end: 0.98).animate(_pressCtrl);
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled ? (_) { _pressCtrl.forward(); HapticFeedback.lightImpact(); } : null,
      onTapUp: widget.enabled ? (_) { _pressCtrl.reverse(); widget.onTap(); } : null,
      onTapCancel: () => _pressCtrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedOpacity(
          opacity: widget.enabled ? 1.0 : 0.45,
          duration: const Duration(milliseconds: 200),
          child: Container(
            width: double.infinity,
            height: 58,
            decoration: BoxDecoration(
              gradient: widget.enabled
                  ? const LinearGradient(
                      colors: [AppColors.roseGold, AppColors.accentMid, AppColors.electricViolet],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                  : null,
              color: widget.enabled ? null : const Color(0xFF2A2A36),
              borderRadius: BorderRadius.circular(16),
              boxShadow: widget.enabled
                  ? [
                      BoxShadow(
                        color: AppColors.electricViolet.withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      )
                    ]
                  : null,
            ),
            child: Center(
              child: widget.isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      widget.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
