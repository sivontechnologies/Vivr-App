import 'package:flutter/foundation.dart';
import 'package:vivr/core/services/api_service.dart';

class VivrEntitlements {
  final String rawTier; // 'free' | 'club' | 'vip'
  final String effectiveTier;
  final String? planId;
  final bool trialActive;
  final DateTime? trialEndsAt;
  final DateTime? subscriptionExpiresAt;
  final String? badge; // 'club' | 'vip' | null
  final int maxChatSlots;
  final int blindCallsPerDay; // -1 = unlimited
  final int blindCallsUsedToday;
  final int blindCallsRemaining; // -1 = unlimited
  final int rewindsPerDay; // -1 = unlimited
  final int rewindsUsedToday;
  final int rewindsRemaining; // -1 = unlimited
  final bool unblurredSparks;
  final bool priorityPool;
  final bool vipSpotlight;
  final bool strictInterestFilter;
  final bool directVideoDate;
  final bool instantReconnect;
  final bool priorityVibeAlerts;

  const VivrEntitlements({
    this.rawTier = 'free',
    this.effectiveTier = 'free',
    this.planId,
    this.trialActive = false,
    this.trialEndsAt,
    this.subscriptionExpiresAt,
    this.badge,
    this.maxChatSlots = 2,
    this.blindCallsPerDay = 2,
    this.blindCallsUsedToday = 0,
    this.blindCallsRemaining = 2,
    this.rewindsPerDay = 1,
    this.rewindsUsedToday = 0,
    this.rewindsRemaining = 1,
    this.unblurredSparks = false,
    this.priorityPool = false,
    this.vipSpotlight = false,
    this.strictInterestFilter = false,
    this.directVideoDate = false,
    this.instantReconnect = false,
    this.priorityVibeAlerts = false,
  });

  factory VivrEntitlements.fromJson(Map<String, dynamic> j) {
    return VivrEntitlements(
      rawTier: (j['rawTier'] ?? 'free').toString(),
      effectiveTier: (j['effectiveTier'] ?? 'free').toString(),
      planId: j['planId']?.toString(),
      trialActive: j['trialActive'] == true,
      trialEndsAt: j['trialEndsAt'] != null
          ? DateTime.tryParse(j['trialEndsAt'].toString())
          : null,
      subscriptionExpiresAt: j['subscriptionExpiresAt'] != null
          ? DateTime.tryParse(j['subscriptionExpiresAt'].toString())
          : null,
      badge: j['badge']?.toString(),
      maxChatSlots: (j['maxChatSlots'] as num?)?.toInt() ?? 2,
      blindCallsPerDay: (j['blindCallsPerDay'] as num?)?.toInt() ?? 2,
      blindCallsUsedToday: (j['blindCallsUsedToday'] as num?)?.toInt() ?? 0,
      blindCallsRemaining: (j['blindCallsRemaining'] as num?)?.toInt() ?? 2,
      rewindsPerDay: (j['rewindsPerDay'] as num?)?.toInt() ?? 1,
      rewindsUsedToday: (j['rewindsUsedToday'] as num?)?.toInt() ?? 0,
      rewindsRemaining: (j['rewindsRemaining'] as num?)?.toInt() ?? 1,
      unblurredSparks: j['unblurredSparks'] == true,
      priorityPool: j['priorityPool'] == true,
      vipSpotlight: j['vipSpotlight'] == true,
      strictInterestFilter: j['strictInterestFilter'] == true,
      directVideoDate: j['directVideoDate'] == true,
      instantReconnect: j['instantReconnect'] == true,
      priorityVibeAlerts: j['priorityVibeAlerts'] == true,
    );
  }

  String get displayPlanName {
    if (rawTier == 'vip') return 'Vivr VIP Club';
    if (rawTier == 'club') return 'Vivr Club';
    if (trialActive) return '3-Day Free Trial (Club Perks)';
    return 'Free Plan';
  }
}

class SubscriptionService extends ChangeNotifier {
  SubscriptionService._();
  static final SubscriptionService instance = SubscriptionService._();

  VivrEntitlements entitlements = const VivrEntitlements();
  bool razorpayConfigured = false;
  String? razorpayKeyId;
  bool isLoading = false;

  Future<void> refresh() async {
    isLoading = true;
    try {
      final res = await ApiService.getSubscriptionStatus();
      if (res['success'] == true) {
        final ent = res['entitlements'];
        if (ent is Map<String, dynamic>) {
          entitlements = VivrEntitlements.fromJson(ent);
        }
        razorpayConfigured = res['razorpayConfigured'] == true;
        razorpayKeyId = res['razorpayKeyId']?.toString();
      }
    } catch (_) {
      // Keep cached entitlements if offline
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void updateFromJson(Map<String, dynamic>? json) {
    if (json == null) return;
    entitlements = VivrEntitlements.fromJson(json);
    notifyListeners();
  }
}
