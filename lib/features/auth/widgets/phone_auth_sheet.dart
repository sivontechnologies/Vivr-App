import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/constants/app_constants.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/motion/vivr_curves.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/features/hub/screens/vivr_main_shell.dart';
import 'package:vivr/features/onboarding/screens/onboarding_screen.dart';

class PhoneAuthSheet extends StatefulWidget {
  final VoidCallback onBack;

  const PhoneAuthSheet({super.key, required this.onBack});

  @override
  State<PhoneAuthSheet> createState() => _PhoneAuthSheetState();
}

class _PhoneAuthSheetState extends State<PhoneAuthSheet>
    with TickerProviderStateMixin {
  bool _otpSent = false;
  bool _isLoading = false;
  String _selectedCode = '+91';
  String _phone = '';
  String _otp = '';
  String? _errorMsg;
  int _resendSeconds = AppConstants.otpTimeoutSeconds;
  Timer? _resendTimer;

  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _phoneFocus = FocusNode();
  final _otpFocus = FocusNode();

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
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    final ok = await ApiService.sendOtp('$_selectedCode$_phone');

    if (!mounted) return;
    if (!ok) {
      HapticFeedback.heavyImpact();
      setState(() {
        _isLoading = false;
        _errorMsg = 'Cannot reach Vivr server. Make sure backend is running.';
      });
      return;
    }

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
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    final res = await ApiService.verifyOtp('$_selectedCode$_phone', _otp);

    if (!mounted) return;
    if (res['success'] != true) {
      HapticFeedback.heavyImpact();
      final msg = (res['message'] ?? 'Incorrect or expired OTP').toString();
      _otpCtrl.clear();
      setState(() {
        _isLoading = false;
        _otp = '';
        _errorMsg = msg;
      });
      _otpFocus.requestFocus();
      return;
    }

    setState(() => _isLoading = false);

    final user = res['user'] as Map<String, dynamic>?;
    final isNewUser = res['isNewUser'] == true ||
        user == null ||
        (user['name'] ?? '').toString() == 'New Member';

    if (!isNewUser) {
      final rawPhotos = (user['photos'] as List?)?.cast<String>() ?? [];
      final age = (user['age'] as num?)?.toInt() ?? 23;
      final birthYear = DateTime.now().year - age;
      final draft = OnboardingDraft(
        firstName: (user['name'] ?? 'Member').toString(),
        city: (user['city'] ?? 'Noida').toString(),
        vibePrompt: (user['vibe_prompt'] ?? user['bio'] ?? '').toString(),
        selfieVerified: user['selfie_verified'] == true,
        photos: [
          rawPhotos.isNotEmpty
              ? rawPhotos.first
              : VivrMockData.sampleGalleryPhotos.first,
          rawPhotos.length > 1
              ? rawPhotos[1]
              : VivrMockData.sampleGalleryPhotos[1],
          rawPhotos.length > 2
              ? rawPhotos[2]
              : VivrMockData.sampleGalleryPhotos[2],
        ],
      );
      draft.day = '15';
      draft.month = '06';
      draft.year = birthYear.toString();

      await SessionService.saveUserDraft(draft);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        VivrCurves.route(VivrMainShell(userDraft: draft)),
        (route) => false,
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context).push(
      VivrCurves.route(const OnboardingScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _sheetSlide,
      child: FadeTransition(
        opacity: _sheetOpacity,
        child: Padding(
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
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Compact Top Inline Error Pill (same screen, top)
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: VivrCurves.velvet,
                      child: (_otpSent && _errorMsg != null)
                          ? Padding(
                              key: ValueKey(_errorMsg),
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF261218),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.error.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: AppColors.error,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        _errorMsg!.contains('Invalid')
                                            ? 'Incorrect or expired OTP. Try again.'
                                            : _errorMsg!,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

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
                            child: Icon(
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
                            style: TextStyle(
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
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Phone Input
                    if (!_otpSent) ...[
                      _buildPhoneInput(),
                      if (_errorMsg != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _errorMsg!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],

                    // OTP Input
                    if (_otpSent)
                      _buildOtpInput(),

                    const SizedBox(height: 24),

                    // CTA Button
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
                      Center(
                        child: _resendSeconds > 0
                            ? Text(
                                'Resend code in ${_resendSeconds}s',
                                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                              )
                            : GestureDetector(
                                onTap: _sendOtp,
                                child: Text(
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

  Widget _buildPhoneInput() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              _showCountryPicker();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: AppColors.glassBorder),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    _selectedCode,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textMuted, size: 18),
                ],
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _phoneCtrl,
              focusNode: _phoneFocus,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              onChanged: (v) => setState(() => _phone = v),
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
              ),
              decoration: InputDecoration(
                hintText: '00000 00000',
                hintStyle: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 18,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              cursorColor: AppColors.electricViolet,
            ),
          ),
        ],
      ),
    );
  }

  void _showCountryPicker() {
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
          title: Text(codes[i], style: TextStyle(color: AppColors.textPrimary)),
          onTap: () {
            setState(() => _selectedCode = codes[i]);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  Widget _buildOtpInput() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _otpCtrl,
          focusNode: _otpFocus,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: AppConstants.otpLength,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (v) {
            setState(() {
              _otp = v;
              _errorMsg = null;
            });
            if (v.length == AppConstants.otpLength) _verifyOtp();
          },
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: 12,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: '------',
            hintStyle: TextStyle(
              color: AppColors.textMuted,
              letterSpacing: 12,
              fontSize: 28,
            ),
            filled: true,
            fillColor: const Color(0xFF1A1A24),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: _errorMsg != null ? AppColors.error : AppColors.glassBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: _errorMsg != null ? AppColors.error : AppColors.glassBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: _errorMsg != null ? AppColors.error : AppColors.electricViolet,
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
          ),
          cursorColor: AppColors.electricViolet,
        ),
        if (_errorMsg != null) ...[
          const SizedBox(height: 10),
          Text(
            _errorMsg!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.error,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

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
    with TickerProviderStateMixin {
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
