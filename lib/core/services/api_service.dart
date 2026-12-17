import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/services/session_service.dart';

/// Centralized API client communicating with live Vivr Backend (https://backend.vivr.in -> Supabase).
class ApiService {
  static const List<String> _baseUrls = [
    'https://backend.vivr.in',
  ];

  static Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final timeoutSec = path.contains('/media/upload')
        ? 60
        : path.contains('/subscription/')
            ? 25
            : 15;
    for (final base in _baseUrls) {
      final client = HttpClient()
        ..connectionTimeout = Duration(seconds: timeoutSec);
      try {
        final uri = Uri.parse('$base$path');
        final req = await client.openUrl(method, uri);
        req.headers.contentType = ContentType.json;

        if (auth) {
          final token = await SessionService.getAuthToken();
          if (token != null && token.isNotEmpty) {
            req.headers.set('Authorization', 'Bearer $token');
          }
        }

        if (body != null) {
          req.write(jsonEncode(body));
        }

        final res = await req.close().timeout(Duration(seconds: timeoutSec));
        final raw = await res.transform(utf8.decoder).join();
        final decoded = raw.isNotEmpty
            ? jsonDecode(raw) as Map<String, dynamic>
            : <String, dynamic>{};
        return decoded;
      } catch (e) {
        debugPrint('[ApiService] $method $base$path failed: $e');
      } finally {
        client.close(force: true);
      }
    }
    return {'success': false, 'message': 'Cannot reach Vivr server'};
  }

  static Future<bool> sendOtp(String phone) async {
    final res = await _request(
      'POST',
      '/api/auth/send-otp',
      body: {'phone': phone},
      auth: false,
    );
    return res['success'] == true;
  }

  static Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    final res = await _request(
      'POST',
      '/api/auth/verify-otp',
      body: {'phone': phone, 'otp': otp},
      auth: false,
    );
    if (res['success'] == true && res['token'] != null) {
      final user = res['user'] as Map<String, dynamic>?;
      await SessionService.saveAuthToken(
        res['token'] as String,
        (user?['id'] ?? '').toString(),
      );
    }
    return res;
  }

  static Future<Map<String, dynamic>> oauthLogin(
    String email,
    String? name,
    String provider,
  ) async {
    final res = await _request(
      'POST',
      '/api/auth/oauth',
      body: {'email': email, 'name': name, 'provider': provider},
      auth: false,
    );
    if (res['success'] == true && res['token'] != null) {
      final user = res['user'] as Map<String, dynamic>?;
      await SessionService.saveAuthToken(
        res['token'] as String,
        (user?['id'] ?? '').toString(),
      );
    }
    return res;
  }

  static Future<Map<String, dynamic>?> getMyProfile() async {
    final res = await _request('GET', '/api/auth/me');
    if (res['success'] != true) return null;
    return res['user'] as Map<String, dynamic>?;
  }

  static Future<VerifiedProfile?> getProfileById(String id) async {
    final res = await _request('GET', '/api/profiles/$id');
    if (res['success'] != true || res['profile'] is! Map<String, dynamic>) {
      return null;
    }
    final p = res['profile'] as Map<String, dynamic>;
    final rawPhotos = (p['photos'] as List?)?.cast<String>() ?? [];
    return VerifiedProfile(
      id: p['id'].toString(),
      name: (p['name'] ?? 'Member').toString(),
      age: (p['age'] as num?)?.toInt() ?? 24,
      city: (p['city'] ?? 'Noida').toString(),
      vibePrompt:
          (p['vibe_prompt'] ?? 'Late-night coffee & candid talks').toString(),
      sharedVibe: (p['bio'] ?? 'Blind Vibe Room').toString(),
      photos: rawPhotos,
      voiceTag: '0:24',
      vipSpotlight: p['subscription_tier'] == 'vip',
    );
  }

  /// Uploads a local image file to a Supabase Storage bucket ('profile-photos'
  /// or 'live-moments') via `/api/media/upload` and returns its public URL.
  /// Existing `http(s)://` or `assets/` paths are returned unchanged.
  static Future<String> uploadImageToBucket({
    required String filePath,
    required String bucket,
  }) async {
    final trimmed = filePath.trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('assets/')) {
      return trimmed;
    }

    final file = File(trimmed);
    if (!file.existsSync()) return trimmed;

    final bytes = await file.readAsBytes();
    final lower = trimmed.toLowerCase();
    final mimeType = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';
    final fileName = trimmed.split(Platform.pathSeparator).last;

    for (int attempt = 0; attempt < 2; attempt++) {
      final res = await _request(
        'POST',
        '/api/media/upload',
        body: {
          'bucket': bucket,
          'base64': base64Encode(bytes),
          'mimeType': mimeType,
          'fileName': fileName,
        },
      );
      if (res['success'] == true && res['url'] is String) {
        return res['url'] as String;
      }
      if (attempt == 0) {
        await Future.delayed(const Duration(milliseconds: 600));
      }
    }
    return '';
  }

  static Future<bool> updateMyProfile(OnboardingDraft draft) async {
    final uploadedUrls = <String>[];
    bool hadUploadFailure = false;
    for (int i = 0; i < draft.photos.length; i++) {
      final localOrUrl = draft.photos[i];
      if (localOrUrl == null || localOrUrl.trim().isEmpty) continue;
      final url = await uploadImageToBucket(
        filePath: localOrUrl,
        bucket: 'profile-photos',
      );
      if (url.startsWith('http://') || url.startsWith('https://')) {
        draft.photos[i] = url;
        uploadedUrls.add(url);
      } else {
        hadUploadFailure = true;
      }
    }
    final promptText = draft.vibePrompt.trim();
    final cityText = draft.city.trim().isNotEmpty ? draft.city.trim() : 'Noida';
    final res = await _request(
      'PUT',
      '/api/profiles/me',
      body: {
        if (draft.firstName.isNotEmpty) 'name': draft.firstName.trim(),
        if (draft.calculatedAge != null) 'age': draft.calculatedAge,
        'city': cityText,
        if (draft.gender.isNotEmpty) 'gender': draft.gender,
        if (draft.preference.isNotEmpty) 'interested_in': draft.preference,
        'bio': promptText.isNotEmpty ? promptText : 'Selfie verified • $cityText',
        if (promptText.isNotEmpty) 'vibe_prompt': promptText,
        if (uploadedUrls.isNotEmpty) 'photos': uploadedUrls,
        'selfie_verified': draft.selfieVerified,
      },
    );
    return res['success'] == true && !hadUploadFailure;
  }

  static Future<void> updateFcmToken(String token) async {
    if (token.trim().isEmpty) return;
    await _request(
      'PUT',
      '/api/profiles/me',
      body: {'fcm_token': token.trim()},
    );
  }

  static Future<void> updateSettings({
    bool? activePoolVisible,
    bool? blindVibeEnabled,
    bool? hideExactDistance,
  }) async {
    await _request(
      'PATCH',
      '/api/profiles/settings',
      body: {
        if (activePoolVisible != null) 'active_pool_visible': activePoolVisible,
        if (blindVibeEnabled != null) 'blind_vibe_enabled': blindVibeEnabled,
        if (hideExactDistance != null) 'hide_exact_distance': hideExactDistance,
      },
    );
  }

  static Future<List<VerifiedProfile>?> getDiscoveryFeed() async {
    final res = await _request('GET', '/api/profiles/discovery');
    if (res['success'] != true || res['profiles'] is! List) return null;

    final list = (res['profiles'] as List).cast<Map<String, dynamic>>();
    if (list.isEmpty) return null;

    return list.map<VerifiedProfile>((p) {
      final rawPhotos = (p['photos'] as List?)?.cast<String>() ?? [];
      return VerifiedProfile(
        id: p['id'].toString(),
        name: (p['name'] ?? 'Member').toString(),
        age: (p['age'] as num?)?.toInt() ?? 24,
        city: (p['city'] ?? 'Noida').toString(),
        vibePrompt:
            (p['vibe_prompt'] ?? 'Late-night coffee & candid talks').toString(),
        sharedVibe: (p['bio'] ?? '94% Vibe Sync').toString(),
        photos: rawPhotos.isNotEmpty
            ? rawPhotos
            : [VivrMockData.sampleGalleryPhotos.first],
        voiceTag: '0:24',
        vipSpotlight:
            p['vipSpotlight'] == true || p['subscription_tier'] == 'vip',
      );
    }).toList();
  }

  static Future<bool> sendVibe(
    String receiverId,
    String action, {
    bool activateChat = false,
  }) async {
    final res = await sendVibeWithThread(
      receiverId,
      action,
      activateChat: activateChat,
    );
    return res['mutual'] == true;
  }

  static Future<Map<String, dynamic>> sendVibeWithThread(
    String receiverId,
    String action, {
    bool activateChat = false,
  }) async {
    return _request(
      'POST',
      '/api/vibes',
      body: {
        'receiverId': receiverId,
        'action': action,
        if (activateChat) 'activateChat': true,
      },
    );
  }

  // ── Vibe Rooms & Live Moments ──

  static Future<List<VibeRoomPreview>?> getVibeRooms() async {
    final res = await _request('GET', '/api/vibe-rooms');
    if (res['success'] != true || res['rooms'] is! List) return null;

    final list = (res['rooms'] as List).cast<Map<String, dynamic>>();
    if (list.isEmpty) return null;

    final fallbacks = VivrMockData.vibeRooms;
    return List.generate(list.length, (i) {
      final r = list[i];
      final fb = fallbacks[i % fallbacks.length];
      return VibeRoomPreview(
        id: r['id'].toString(),
        title: (r['title'] ?? fb.title).toString(),
        subtitle: (r['subtitle'] ?? fb.subtitle).toString(),
        scheduleLabel: (r['schedule_label'] ?? fb.scheduleLabel).toString(),
        activeCount: (r['active_count'] as num?)?.toInt() ?? 0,
        matchName: fb.matchName,
        matchPrompt: fb.matchPrompt,
        matchPhoto: fb.matchPhoto,
      );
    });
  }

  static Future<Map<String, dynamic>?> getZegoConfig() async {
    final res = await _request('GET', '/api/vibe-rooms/zego-config');
    if (res['success'] != true) return null;
    return res;
  }

  static Future<void> joinVibeRoom(String roomId) async {
    await _request('POST', '/api/vibe-rooms/$roomId/join');
  }

  static Future<void> leaveVibeRoom(String roomId) async {
    await _request('POST', '/api/vibe-rooms/$roomId/leave');
  }

  static Future<bool> postLiveMoment(
    String frontPhotoUrl,
    String rearPhotoUrl,
  ) async {
    final uploaded = await Future.wait([
      uploadImageToBucket(filePath: frontPhotoUrl, bucket: 'live-moments'),
      uploadImageToBucket(filePath: rearPhotoUrl, bucket: 'live-moments'),
    ]);
    final res = await _request(
      'POST',
      '/api/vibe-rooms/live-moment',
      body: {
        'frontPhotoUrl': uploaded[0],
        'rearPhotoUrl': uploaded[1],
      },
    );
    return res['success'] == true;
  }

  // ── Chats & 3-Slot Cap ──

  static Future<Map<String, dynamic>?> getChats() async {
    final res = await _request('GET', '/api/chats');
    if (res['success'] != true) return null;
    return res;
  }

  static Future<Map<String, dynamic>> updateThreadStatus(
    String threadId,
    String status,
  ) async {
    return _request(
      'PATCH',
      '/api/chats/$threadId/status',
      body: {'status': status},
    );
  }

  static Future<List<Map<String, dynamic>>?> getMessages(String threadId) async {
    final res = await _request('GET', '/api/chats/$threadId/messages');
    if (res['success'] != true || res['messages'] is! List) return null;
    return (res['messages'] as List).cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>?> sendMessage(
    String threadId,
    String content, {
    String messageType = 'text',
  }) async {
    final res = await _request(
      'POST',
      '/api/chats/$threadId/messages',
      body: {'content': content, 'messageType': messageType},
    );
    if (res['success'] != true) return null;
    return res['message'] as Map<String, dynamic>?;
  }

  static Future<bool> deleteMessage(String threadId, String messageId) async {
    final res = await _request(
      'DELETE',
      '/api/chats/$threadId/messages/$messageId',
    );
    return res['success'] == true;
  }

  static Future<bool> acceptCoffeeInvite(String messageId) async {
    final res = await _request(
      'PATCH',
      '/api/chats/messages/$messageId/accept-coffee',
    );
    return res['success'] == true;
  }

  // ── Safety, Unmatch & Account Deletion ──

  static Future<bool> unmatchThread(String threadId) async {
    final res = await _request('DELETE', '/api/chats/$threadId');
    return res['success'] == true;
  }

  static Future<bool> blockUser(String targetUserId) async {
    final res = await _request(
      'POST',
      '/api/safety/block',
      body: {'targetUserId': targetUserId},
    );
    return res['success'] == true;
  }

  static Future<bool> reportUser(
    String targetUserId,
    String reason, {
    bool alsoBlock = true,
  }) async {
    final res = await _request(
      'POST',
      '/api/safety/report',
      body: {
        'targetUserId': targetUserId,
        'reason': reason,
        'alsoBlock': alsoBlock,
      },
    );
    return res['success'] == true;
  }

  static Future<bool> deleteAccount() async {
    final res = await _request('DELETE', '/api/profiles/me');
    return res['success'] == true;
  }

  static Future<List<Map<String, dynamic>>> getBlockedUsers() async {
    final res = await _request('GET', '/api/safety/blocks');
    if (res['success'] != true || res['blockedUsers'] is! List) return [];
    return (res['blockedUsers'] as List).cast<Map<String, dynamic>>();
  }

  static Future<bool> unblockUser(String targetUserId) async {
    final res = await _request('DELETE', '/api/safety/block/$targetUserId');
    return res['success'] == true;
  }

  static Future<bool> removeUser(String targetUserId) async {
    final res = await _request('DELETE', '/api/safety/remove/$targetUserId');
    return res['success'] == true;
  }

  // ── Subscription, Trial & Quota Endpoints ──

  static Future<Map<String, dynamic>> getSubscriptionStatus() async {
    return _request('GET', '/api/subscription/status');
  }

  static Future<Map<String, dynamic>> startBlindCall() async {
    return _request('POST', '/api/vibe-rooms/blind-call/start');
  }

  static Future<Map<String, dynamic>> rewindLastSkip({
    String? receiverId,
  }) async {
    return _request(
      'POST',
      '/api/vibes/rewind',
      body: receiverId != null ? {'receiverId': receiverId} : null,
    );
  }

  static Future<Map<String, dynamic>> createSubscriptionOrder(
    String planId,
  ) async {
    return _request(
      'POST',
      '/api/subscription/create-order',
      body: {'planId': planId},
    );
  }

  static Future<Map<String, dynamic>> verifySubscriptionPayment({
    required String planId,
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    return _request(
      'POST',
      '/api/subscription/verify-payment',
      body: {
        'planId': planId,
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      },
    );
  }

  static Future<void> reportPaymentFailed({
    required String planId,
    String? reason,
  }) async {
    try {
      await _request(
        'POST',
        '/api/subscription/payment-failed',
        body: {
          'planId': planId,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
        },
      );
    } catch (_) {}
  }
}
