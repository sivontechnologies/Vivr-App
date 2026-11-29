import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/subscription_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';

class VivrPaywallSheet extends StatefulWidget {
  final String? highlightReason;
  final String initialPlanId;

  const VivrPaywallSheet({
    super.key,
    this.highlightReason,
    this.initialPlanId = 'club_monthly',
  });

  static Future<void> show(
    BuildContext context, {
    String? reason,
    String initialPlanId = 'club_monthly',
  }) {
    HapticFeedback.mediumImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VivrPaywallSheet(
        highlightReason: reason,
        initialPlanId: initialPlanId,
      ),
    );
  }

  @override
  State<VivrPaywallSheet> createState() => _VivrPaywallSheetState();
}

class _VivrPaywallSheetState extends State<VivrPaywallSheet> {
  late String _selectedPlanId;
  bool _submitting = false;
  String? _errorMsg;
  late final Razorpay _razorpay;
  String? _pendingOrderId;

  @override
  void initState() {
    super.initState();
    _selectedPlanId = widget.initialPlanId;
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    SubscriptionService.instance.refresh();
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    if (!mounted) return;
    setState(() => _submitting = true);

    final verify = await ApiService.verifySubscriptionPayment(
      planId: _selectedPlanId,
      orderId: response.orderId ?? _pendingOrderId ?? '',
      paymentId: response.paymentId ?? '',
      signature: response.signature ?? '',
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (verify['success'] == true) {
      if (verify['entitlements'] is Map<String, dynamic>) {
        SubscriptionService.instance.updateFromJson(
          verify['entitlements'] as Map<String, dynamic>,
        );
      }
      await SubscriptionService.instance.refresh();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF22C55E),
          content: Text(
            '${verify['message'] ?? 'Membership activated'}! All perks unlocked.',
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.obsidian,
        content: Text(
          verify['message']?.toString() ?? 'Payment verification failed.',
          style: const TextStyle(color: AppColors.textPrimary),
        ),
      ),
    );
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _errorMsg = response.message ?? 'Payment cancelled or failed.';
    });
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    if (!mounted) return;
    setState(() => _submitting = false);
  }

  Future<void> _onContinue() async {
    setState(() {
      _submitting = true;
      _errorMsg = null;
    });
    HapticFeedback.lightImpact();

    try {
      final res = await ApiService.createSubscriptionOrder(_selectedPlanId);
      if (!mounted) return;

      if (res['success'] == true && res['orderId'] != null) {
        _pendingOrderId = res['orderId']?.toString();
        _razorpay.open({
          'key': res['keyId'],
          'amount': res['amount'],
          'currency': res['currency'] ?? 'INR',
          'name': 'Vivr',
          'description': _planPriceLabel(_selectedPlanId),
          'order_id': res['orderId'],
          'theme': {'color': '#7C3AED'},
        });
        return;
      }

      setState(() {
        _submitting = false;
        _errorMsg = res['code'] == 'RAZORPAY_NOT_CONFIGURED'
            ? 'Razorpay keys not active on server yet.'
            : (res['message']?.toString() ?? 'Could not start Razorpay checkout. Please check internet connection.');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMsg = 'Could not open Razorpay checkout: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ent = SubscriptionService.instance.entitlements;
    final bottomPad = MediaQuery.of(context).viewPadding.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: AppColors.obsidianCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppColors.glassBorder),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.glassBorder,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'VIVR MEMBERSHIP',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Upgrade Your Vibe',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.highlightReason ??
                        'Selfie verification is always free. Unlock more active chats, unlimited blind calls, and strict VIP filters.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                  if (ent.trialActive) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF22C55E).withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: Color(0xFF22C55E),
                            size: 16,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Your 3-Day Free Trial is active — Club perks unlocked.',
                              style: TextStyle(
                                color: Color(0xFF22C55E),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),

                  // 3 Plan Cards: Club ₹199, 3-Month ₹449, VIP ₹699
                  _PlanCard(
                    id: 'club_monthly',
                    title: 'Vivr Club',
                    price: '₹199',
                    period: '/month',
                    badge: 'POPULAR',
                    subtitle:
                        '8 active chats • Unlimited blind calls & rewinds • Unblurred Sparks • Club Badge',
                    selected: _selectedPlanId == 'club_monthly',
                    accent: AppColors.electricViolet,
                    onTap: () => setState(() => _selectedPlanId = 'club_monthly'),
                  ),
                  const SizedBox(height: 10),
                  _PlanCard(
                    id: 'club_quarterly',
                    title: 'Vivr Club · 3 Months',
                    price: '₹449',
                    period: '/3 months',
                    badge: 'SAVE 25%',
                    subtitle:
                        'All Vivr Club perks for 90 days (just ₹150/month)',
                    selected: _selectedPlanId == 'club_quarterly',
                    accent: AppColors.electricViolet,
                    onTap: () =>
                        setState(() => _selectedPlanId = 'club_quarterly'),
                  ),
                  const SizedBox(height: 10),
                  _PlanCard(
                    id: 'vip_monthly',
                    title: 'Vivr VIP Club',
                    price: '₹699',
                    period: '/month',
                    badge: 'VIP SPOTLIGHT',
                    subtitle:
                        '15 active chats • Strict Interest Filter • Top-of-queue Spotlight • Direct HD Video Date • VIP Badge',
                    selected: _selectedPlanId == 'vip_monthly',
                    accent: const Color(0xFFF43F5E),
                    onTap: () => setState(() => _selectedPlanId = 'vip_monthly'),
                  ),
                  const SizedBox(height: 20),

                  // Feature Matrix Comparison
                  const Text(
                    'FEATURE COMPARISON',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.obsidian,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: const Column(
                      children: [
                        _MatrixRow(
                          feature: 'Selfie Verification',
                          freeVal: 'Free',
                          clubVal: 'Club Badge',
                          vipVal: 'VIP Badge',
                        ),
                        _MatrixRow(
                          feature: 'Active Chats',
                          freeVal: 'Max 2',
                          clubVal: 'Up to 8',
                          vipVal: 'Up to 15',
                        ),
                        _MatrixRow(
                          feature: 'Blind Voice Calls',
                          freeVal: '2 / day',
                          clubVal: 'Unlimited',
                          vipVal: 'Unlimited+',
                        ),
                        _MatrixRow(
                          feature: 'Who Caught Vibe',
                          freeVal: 'Blurred',
                          clubVal: 'Unblurred',
                          vipVal: 'Priority',
                        ),
                        _MatrixRow(
                          feature: 'Interest Filter',
                          freeVal: 'Standard',
                          clubVal: 'Basic',
                          vipVal: 'Strict VIP',
                        ),
                        _MatrixRow(
                          feature: 'Rewind Skip',
                          freeVal: '1 / day',
                          clubVal: 'Unlimited',
                          vipVal: 'Unlimited',
                        ),
                        _MatrixRow(
                          feature: 'HD Video Date',
                          freeVal: 'Limited',
                          clubVal: 'Matches',
                          vipVal: 'Direct',
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_errorMsg != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF43F5E).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFF43F5E).withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        _errorMsg!,
                        style: const TextStyle(
                          color: Color(0xFFFCA5A5),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  VelvetGradientButton(
                    label: _submitting
                        ? 'Starting Checkout...'
                        : 'Continue with ${_planPriceLabel(_selectedPlanId)}',
                    enabled: !_submitting,
                    onTap: _submitting ? () {} : _onContinue,
                  ),
                  const SizedBox(height: 8),
                  const Center(
                    child: Text(
                      'Cancel anytime • Digital subscription terms apply',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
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

  String _planPriceLabel(String id) {
    switch (id) {
      case 'club_quarterly':
        return 'Vivr Club ₹449';
      case 'vip_monthly':
        return 'Vivr VIP ₹699/mo';
      default:
        return 'Vivr Club ₹199/mo';
    }
  }
}

class _PlanCard extends StatelessWidget {
  final String id;
  final String title;
  final String price;
  final String period;
  final String badge;
  final String subtitle;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _PlanCard({
    required this.id,
    required this.title,
    required this.price,
    required this.period,
    required this.badge,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : AppColors.obsidian,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? accent : AppColors.glassBorder,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            color: accent,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  period,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MatrixRow extends StatelessWidget {
  final String feature;
  final String freeVal;
  final String clubVal;
  final String vipVal;
  final bool isLast;

  const _MatrixRow({
    required this.feature,
    required this.freeVal,
    required this.clubVal,
    required this.vipVal,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 9, top: 4),
      decoration: isLast
          ? null
          : const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.glassBorder, width: 0.5),
              ),
            ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              feature,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              freeVal,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              clubVal,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.electricViolet,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              vipVal,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Color(0xFFF43F5E),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
