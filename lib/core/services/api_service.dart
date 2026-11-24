import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/services/session_service.dart';

/// Centralized API client communicating with Vivr Backend (port 5008 -> Supabase).
class ApiService {
  // Primary: USB adb reverse; Fallback: Local Wi-Fi IPv4
  static const List<String> _baseUrls = [
    'http://127.0.0.1:5008',
    'http://192.168.29.175:5008',
  ];

  static Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    for (final base in _baseUrls) {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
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

        final res = await req.close().timeout(const Duration(seconds: 5));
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

  static Future<void> updateMyProfile(OnboardingDraft draft) async {
    final photos = draft.photos.whereType<String>().toList();
    final promptText = draft.vibePrompt.trim();
    final cityText = draft.city.trim().isNotEmpty ? draft.city.trim() : 'Noida';
    await _request(
      'PUT',
      '/api/profiles/me',
      body: {
        if (draft.firstName.isNotEmpty) 'name': draft.firstName.trim(),
        if (draft.calculatedAge != null) 'age': draft.calculatedAge,
        'city': cityText,
        'bio': promptText.isNotEmpty ? promptText : 'Selfie verified • $cityText',
        if (promptText.isNotEmpty) 'vibe_prompt': promptText,
        if (photos.isNotEmpty) 'photos': photos,
        'selfie_verified': draft.selfieVerified,
      },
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
      );
    }).toList();
  }

  static Future<bool> sendVibe(String receiverId, String action) async {
    final res = await _request(
      'POST',
      '/api/vibes',
      body: {'receiverId': receiverId, 'action': action},
    );
    return res['mutual'] == true;
  }
}
