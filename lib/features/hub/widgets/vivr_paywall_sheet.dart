import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/subscription_service.dart';
import 'package:vivr/core/theme/app_colors.dart';
import 'package:vivr/core/widgets/velvet_press.dart';
import 'package:vivr/features/hub/widgets/welcome_club_dialog.dart';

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
  bool _showMatrix = false;
  late final Razorpay _razorpay;
  String? _pendingOrderId;

  static const _clubPerks = [
    (Icons.forum_rounded, 'Up to 8 Active Chats at a time'),
    (Icons.graphic_eq_rounded, 'Unlimited 3-Min Blind Voice Calls'),
    (Icons.visibility_rounded, 'Unblurred "Who Caught Your Vibe" list'),
    (Icons.replay_rounded, 'Unlimited Rewinds + Club Badge'),
    (Icons.videocam_rounded, 'HD Video Dates unlocked with matches'),
  ];

  static const _vipPerks = [
    (Icons.workspace_premium_rounded, 'Top-of-Queue VIP Spotlight (3–5x visibility)'),
    (Icons.forum_rounded, 'Up to 15 Active Chats at a time'),
    (Icons.tune_rounded, 'Strict Mutual Interest Filter'),
    (Icons.videocam_rounded, 'Direct / Priority HD Video Dates'),
    (Icons.bolt_rounded, 'Priority Vibe Alerts + Instant Reconnect + VIP Badge'),
  ];

  @override
  void initState() {
    super.initState();
    final activePlan = SubscriptionService.instance.entitlements.planId;
    _selectedPlanId = activePlan ?? widget.initialPlanId;
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    SubscriptionService.instance.refresh().then((_) {
      if (!mounted) return;
      final refreshedPlan = SubscriptionService.instance.entitlements.planId;
      if (refreshedPlan != null && refreshedPlan.isNotEmpty) {
        setState(() => _selectedPlanId = refreshedPlan);
      }
    });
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
      final rootNav = Navigator.of(context, rootNavigator: true);
      final tier = _selectedPlanId == 'vip_monthly' ? 'vip' : 'club';
      final planLabel = _planPriceLabel(_selectedPlanId);
      Navigator.pop(context);
      await WelcomeClubCelebrationDialog.show(
        rootNav.context,
        tier: tier,
        planName: planLabel,
      );
      return;
    }

    setState(() {
      _errorMsg =
          verify['message']?.toString() ?? 'Payment verification failed.';
    });
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    ApiService.reportPaymentFailed(
      planId: _selectedPlanId,
      reason: response.message,
    );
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
          'retry': {'enabled': true, 'max_count': 3},
          'config': {
            'display': {
              'blocks': {
                'upi': {
                  'name': 'Pay via UPI',
                  'instruments': [
                    {'method': 'upi'},
                  ],
                },
              },
              'sequence': ['block.upi'],
              'preferences': {'show_default_blocks': true},
            },
          },
          'theme': {
            'color': '#7C3AED',
            'backdrop_color': '#0B0B0F',
          },
        });
        return;
      }

      setState(() {
        _submitting = false;
        _errorMsg = res['code'] == 'RAZORPAY_NOT_CONFIGURED'
            ? 'Razorpay keys not active on server yet.'
            : (res['message']?.toString() ??
                'Could not start Razorpay checkout. Please check internet connection.');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMsg = 'Could not open Razorpay checkout: $e';
      });
    }
  }

  bool get _isVipSelected => _selectedPlanId == 'vip_monthly';

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final local = dt.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SubscriptionService.instance,
      builder: (context, _) {
        final bottomPad = MediaQuery.of(context).viewPadding.bottom;
        final ent = SubscriptionService.instance.entitlements;
        final activePlanId = ent.planId;
        final hasPaidPlan = ent.rawTier == 'club' || ent.rawTier == 'vip';
        final expiresAt = ent.subscriptionExpiresAt;
        final daysLeft = expiresAt != null
            ? expiresAt.difference(DateTime.now()).inDays.clamp(0, 365)
            : 0;
        final accent =
            _isVipSelected ? AppColors.champagneGold : AppColors.roseGold;
        final perks = _isVipSelected ? _vipPerks : _clubPerks;

        return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: BoxDecoration(
        color: AppColors.obsidian,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0.50), width: 1.0),
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF2B2142),
            AppColors.obsidianCard,
            AppColors.obsidian,
          ],
          stops: const [0.0, 0.28, 1.0],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Bar
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: _isVipSelected
                              ? const LinearGradient(
                                  colors: [
                                    AppColors.champagneGold,
                                    AppColors.champagneGoldDeep,
                                  ],
                                )
                              : AppColors.primaryGradientHorizontal,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isVipSelected
                                  ? Icons.workspace_premium_rounded
                                  : Icons.auto_awesome_rounded,
                              color: AppColors.obsidian,
                              size: 13,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isVipSelected ? 'VIVR VIP CLUB' : 'VIVR CLUB',
                              style: const TextStyle(
                                color: AppColors.obsidian,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.07),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textSecondary,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Editorial Title
                  Text(
                    _isVipSelected
                        ? 'Stand Out at the Top'
                        : 'Unlock Unfiltered Vibes',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.highlightReason ??
                        'Selfie verification is always free. Upgrade for more active chats, unlimited blind calls & VIP Spotlight.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  if (hasPaidPlan) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.champagneGold.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.champagneGold.withValues(alpha: 0.45),
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.champagneGold
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_rounded,
                              color: AppColors.champagneGold,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${ent.displayPlanName} • Active',
                                  style: const TextStyle(
                                    color: AppColors.champagneGold,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  expiresAt != null
                                      ? '$daysLeft days left • Valid till ${_formatDate(expiresAt)}'
                                      : 'Active membership on your profile',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),

                  // 3 Sleek Plan Tiles Row + VIP Card
                  Row(
                    children: [
                      Expanded(
                        child: _CompactPlanTile(
                          title: 'Club',
                          duration: '1 Month',
                          price: '₹199',
                          subLabel: '8 Chats',
                          badge: activePlanId == 'club_monthly'
                              ? 'ACTIVE'
                              : 'POPULAR',
                          isActivePlan: activePlanId == 'club_monthly',
                          selected: _selectedPlanId == 'club_monthly',
                          accent: AppColors.electricViolet,
                          onTap: () =>
                              setState(() => _selectedPlanId = 'club_monthly'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CompactPlanTile(
                          title: 'Club 3M',
                          duration: '3 Months',
                          price: '₹449',
                          subLabel: '₹150 / mo',
                          badge: activePlanId == 'club_quarterly'
                              ? 'ACTIVE'
                              : 'SAVE 25%',
                          isActivePlan: activePlanId == 'club_quarterly',
                          selected: _selectedPlanId == 'club_quarterly',
                          accent: AppColors.electricViolet,
                          onTap: () => setState(
                            () => _selectedPlanId = 'club_quarterly',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _VipSpotlightTile(
                    selected: _selectedPlanId == 'vip_monthly',
                    isActivePlan: activePlanId == 'vip_monthly',
                    onTap: () =>
                        setState(() => _selectedPlanId = 'vip_monthly'),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedPlanId = 'test_1inr');
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedPlanId == 'test_1inr'
                            ? const Color(0xFF22C55E).withValues(alpha: 0.14)
                            : AppColors.obsidianCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _selectedPlanId == 'test_1inr'
                              ? const Color(0xFF22C55E)
                              : AppColors.glassBorder,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Temporary Live Payment Test (1 Day Club)',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '₹1',
                            style: TextStyle(
                              color: Color(0xFF4ADE80),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Dynamic Perks Card for Selected Plan
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isVipSelected
                              ? 'EVERYTHING IN VIP CLUB'
                              : 'WHAT YOU UNLOCK WITH CLUB',
                          style: TextStyle(
                            color: accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...perks.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    item.$1,
                                    color: accent,
                                    size: 15,
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    item.$2,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Collapsible Full Comparison Matrix
                  GestureDetector(
                    onTap: () => setState(() => _showMatrix = !_showMatrix),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _showMatrix
                              ? 'Hide full plan comparison'
                              : 'Compare Free vs Club vs VIP',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _showMatrix
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textSecondary,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                  if (_showMatrix) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.obsidianCard,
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
                            feature: 'Active Pool',
                            freeVal: 'Standard',
                            clubVal: 'Priority',
                            vipVal: 'Top Spotlight',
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
                  ],

                  const SizedBox(height: 16),
                  if (_errorMsg != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.champagneGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.champagneGold.withValues(alpha: 0.45),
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
                        ? 'Opening Checkout...'
                        : (_selectedPlanId == activePlanId && hasPaidPlan)
                            ? 'Extend ${_planPriceLabel(_selectedPlanId)}'
                            : 'Continue with ${_planPriceLabel(_selectedPlanId)}',
                    enabled: !_submitting,
                    onTap: _submitting ? () {} : _onContinue,
                  ),
                  const SizedBox(height: 10),
                  const Center(
                    child: Text(
                      'Secured by Razorpay • Cancel anytime',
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
      },
    );
  }

  String _planPriceLabel(String id) {
    switch (id) {
      case 'test_1inr':
        return 'Live Test ₹1';
      case 'club_quarterly':
        return 'Vivr Club ₹449';
      case 'vip_monthly':
        return 'Vivr VIP ₹699/mo';
      default:
        return 'Vivr Club ₹199/mo';
    }
  }
}

class _CompactPlanTile extends StatelessWidget {
  final String title;
  final String duration;
  final String price;
  final String subLabel;
  final String badge;
  final bool selected;
  final bool isActivePlan;
  final Color accent;
  final VoidCallback onTap;

  const _CompactPlanTile({
    required this.title,
    required this.duration,
    required this.price,
    required this.subLabel,
    required this.badge,
    required this.selected,
    this.isActivePlan = false,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isActivePlan
        ? const Color(0xFF22C55E)
        : selected
            ? accent
            : AppColors.glassBorder;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isActivePlan
              ? const Color(0xFF22C55E).withValues(alpha: 0.12)
              : selected
                  ? accent.withValues(alpha: 0.16)
                  : AppColors.obsidianCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: borderColor,
            width: (selected || isActivePlan) ? 1.8 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: borderColor.withValues(alpha: 0.22),
                    blurRadius: 16,
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: (isActivePlan ? const Color(0xFF22C55E) : accent)
                    .withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  color: isActivePlan ? const Color(0xFF4ADE80) : accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              duration,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              price,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$title • $subLabel',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VipSpotlightTile extends StatelessWidget {
  final bool selected;
  final bool isActivePlan;
  final VoidCallback onTap;

  const _VipSpotlightTile({
    required this.selected,
    this.isActivePlan = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const vipAccent = AppColors.champagneGold;
    final borderColor =
        isActivePlan ? const Color(0xFF22C55E) : (selected ? vipAccent : AppColors.glassBorder);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: [
                    const Color(0xFFF43F5E).withValues(alpha: 0.22),
                    const Color(0xFFF59E0B).withValues(alpha: 0.14),
                  ],
                )
              : null,
          color: selected ? null : AppColors.obsidianCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: borderColor,
            width: (selected || isActivePlan) ? 1.8 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: borderColor.withValues(alpha: 0.25),
                    blurRadius: 18,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.champagneGold, AppColors.champagneGoldDeep],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Vivr VIP Club',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        isActivePlan ? 'ACTIVE' : 'SPOTLIGHT',
                        style: TextStyle(
                          color: isActivePlan
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFFFBBF24),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    '15 Chats • Strict Interest Filter • Top Spotlight • Direct HD Date',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹699',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '/month',
                  style: TextStyle(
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
                color: AppColors.champagneGold,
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
