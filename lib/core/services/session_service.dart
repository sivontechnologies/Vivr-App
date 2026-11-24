import 'package:shared_preferences/shared_preferences.dart';
import 'package:vivr/core/models/vivr_profile.dart';

class SessionService {
  static const String _keyLoggedIn = 'vivr_is_logged_in';
  static const String _keyToken = 'vivr_auth_token';
  static const String _keyUserId = 'vivr_user_id';
  static const String _keyName = 'vivr_user_name';
  static const String _keyAge = 'vivr_user_age';
  static const String _keyCity = 'vivr_user_city';
  static const String _keyVibePrompt = 'vivr_user_vibe_prompt';
  static const String _keyVerified = 'vivr_user_selfie_verified';
  static const String _keyCoverPhoto = 'vivr_user_cover_photo';

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLoggedIn) ?? false;
  }

  static Future<void> setLoggedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, value);
  }

  static Future<void> saveUserDraft(OnboardingDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, true);
    if (draft.firstName.isNotEmpty) {
      await prefs.setString(_keyName, draft.firstName.trim());
    }
    final age = draft.calculatedAge;
    if (age != null) {
      await prefs.setInt(_keyAge, age);
    }
    if (draft.city.isNotEmpty) {
      await prefs.setString(_keyCity, draft.city.trim());
    }
    if (draft.vibePrompt.isNotEmpty) {
      await prefs.setString(_keyVibePrompt, draft.vibePrompt.trim());
    }
    await prefs.setBool(_keyVerified, draft.selfieVerified);
    final firstPhoto = draft.photos.firstWhere((p) => p != null, orElse: () => null);
    if (firstPhoto != null) {
      await prefs.setString(_keyCoverPhoto, firstPhoto);
    }
  }

  static Future<OnboardingDraft> getUserDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_keyName) ?? 'Aarav';
    final age = prefs.getInt(_keyAge) ?? 23;
    final city = prefs.getString(_keyCity) ?? 'South Delhi';
    final vibePrompt = prefs.getString(_keyVibePrompt) ??
        'Late-night coffee & candid film photos';
    final verified = prefs.getBool(_keyVerified) ?? true;
    final coverPhoto = prefs.getString(_keyCoverPhoto);

    final draft = OnboardingDraft(
      firstName: name,
      city: city,
      vibePrompt: vibePrompt,
      selfieVerified: verified,
      photos: [
        coverPhoto ?? VivrMockData.sampleGalleryPhotos.first,
        VivrMockData.sampleGalleryPhotos[1],
        VivrMockData.sampleGalleryPhotos[2],
      ],
    );
    // Inject calculated age representation
    final birthYear = DateTime.now().year - age;
    draft.day = '15';
    draft.month = '06';
    draft.year = birthYear.toString();

    return draft;
  }

  static Future<void> saveAuthToken(String token, String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, token);
    await prefs.setString(_keyUserId, userId);
    await prefs.setBool(_keyLoggedIn, true);
  }

  static Future<String?> getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyToken);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, false);
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUserId);
  }
}
