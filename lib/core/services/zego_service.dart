import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/session_service.dart';

class ZegoConfigData {
  final int appId;
  final String appSign;
  final String userId;
  final String userName;

  const ZegoConfigData({
    required this.appId,
    required this.appSign,
    required this.userId,
    required this.userName,
  });
}

/// Fetches ZEGOCLOUD AppID & AppSign from Vivr Backend (.env) and builds
/// deterministic room IDs so two matched users join the exact same call.
class ZegoService {
  static const int _fallbackAppId = 1104442538;
  static const String _fallbackAppSign =
      '738697faa6ce9a8eca888dfdd5930029b82728f8a0586f562ac3e1abd625527b';

  static Future<ZegoConfigData> loadConfig() async {
    final remote = await ApiService.getZegoConfig();
    final appId = (remote?['appId'] as num?)?.toInt() ?? _fallbackAppId;
    final appSign = (remote?['appSign'] as String?) ?? _fallbackAppSign;

    final uid = await SessionService.getUserId();
    final draft = await SessionService.getUserDraft();
    final safeUid = (uid != null && uid.isNotEmpty)
        ? uid.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '')
        : 'vivr_${draft.firstName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';

    return ZegoConfigData(
      appId: appId,
      appSign: appSign,
      userId: safeUid,
      userName: draft.firstName.trim().isNotEmpty
          ? draft.firstName.trim()
          : 'Vivr Member',
    );
  }

  static String deterministicDateCallId(String myUserId, String partnerId) {
    final ids = [
      myUserId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), ''),
      partnerId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), ''),
    ]..sort();
    return 'vivr_date_${ids[0]}_${ids[1]}';
  }

  static String blindRoomCallId(String roomId) {
    final clean = roomId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
    return 'vivr_blind_${clean.isEmpty ? "lounge" : clean}';
  }
}
