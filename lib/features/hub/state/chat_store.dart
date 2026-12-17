import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vivr/core/models/vivr_profile.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/session_service.dart';
import 'package:vivr/core/services/subscription_service.dart';

/// Coffee Date invite attached to a chat message.
class CoffeeInvite {
  bool accepted = false;
  String? messageId;
}

class ChatMessage {
  String? id;
  String text;
  final bool mine;
  final CoffeeInvite? invite;
  ChatMessage(this.text, {required this.mine, this.invite, this.id});

  bool get isDeleted => text == ChatStore.deletedMarker;
  bool get isImage => !isDeleted && text.startsWith(ChatStore.imagePrefix);
  String get imageSource =>
      isImage ? text.substring(ChatStore.imagePrefix.length) : text;
}

class ChatThread {
  final String? id; // Backend Supabase thread UUID
  final VerifiedProfile profile;
  final List<ChatMessage> messages;
  String tag;
  String timeLabel;
  bool unread;
  int unreadCount;
  bool online;
  int lastMessageAtMs;

  ChatThread({
    this.id,
    required this.profile,
    List<ChatMessage>? messages,
    this.tag = 'Mutual Vibe',
    this.timeLabel = 'Now',
    this.unread = false,
    this.unreadCount = 0,
    this.online = false,
    this.lastMessageAtMs = 0,
  }) : messages = messages != null ? List<ChatMessage>.from(messages) : [];

  String get preview {
    if (messages.isEmpty) return tag;
    if (messages.last.isDeleted) return 'Message deleted';
    return messages.last.isImage ? '📸 Photo' : messages.last.text;
  }
}

/// Manages Sparks strip + max-3 active chat slots, 100% synced with Vivr Backend / Supabase.
class ChatStore extends ChangeNotifier {
  static const String imagePrefix = '__vivr_img__::';
  static const String deletedMarker = '__vivr_deleted__';

  int maxSlots = 2;
  bool unblurredSparks = false;
  final List<ChatThread> active = [];
  final List<ChatThread> archived = [];
  final List<VerifiedProfile> sparks = [];
  final Map<String, String> _sparkThreadIds = {};
  final Map<String, int> _lastSeenAtMs = {};
  String? _seenLoadedForUserId;
  String? _openThreadId;
  bool isLoading = true;
  Timer? _pollTimer;

  int get totalUnreadCount =>
      active.fold(0, (sum, t) => sum + t.unreadCount);

  Future<void> _ensureSeenLoaded(String? myId) async {
    if (myId == null || myId.isEmpty || _seenLoadedForUserId == myId) return;
    _seenLoadedForUserId = myId;
    _lastSeenAtMs.clear();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('vivr_chat_last_seen_$myId');
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is num) _lastSeenAtMs[k] = v.toInt();
        });
      } catch (_) {}
    }
  }

  Future<void> _saveSeenMap(String? myId) async {
    if (myId == null || myId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('vivr_chat_last_seen_$myId', jsonEncode(_lastSeenAtMs));
  }

  void setOpenThread(ChatThread? thread) {
    _openThreadId = thread?.id;
    if (thread != null) {
      markRead(thread);
    }
  }

  ChatStore() {
    syncFromBackend();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      syncFromBackend(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  VerifiedProfile _mapPartner(
    Map<String, dynamic> p, {
    bool isVipSender = false,
  }) {
    final rawPhotos = (p['photos'] as List?)?.cast<String>() ?? [];
    return VerifiedProfile(
      id: p['id'].toString(),
      name: (p['name'] ?? 'Member').toString(),
      age: (p['age'] as num?)?.toInt() ?? 24,
      city: (p['city'] ?? 'Noida').toString(),
      vibePrompt: (p['vibe_prompt'] ?? p['bio'] ?? 'Late-night coffee & talks').toString(),
      sharedVibe: '94% Vibe Sync',
      photos: rawPhotos.isNotEmpty
          ? rawPhotos
          : [VivrMockData.sampleGalleryPhotos.first],
      voiceTag: '0:24',
      vipSpotlight:
          isVipSender || p['subscription_tier']?.toString() == 'vip',
    );
  }

  Future<void> syncFromBackend({bool silent = false}) async {
    if (!silent) {
      isLoading = true;
      notifyListeners();
    }

    final res = await ApiService.getChats();
    isLoading = false;
    if (res == null) {
      notifyListeners();
      return;
    }

    final myId = await SessionService.getUserId();
    await _ensureSeenLoaded(myId);

    final serverMaxSlots = (res['maxSlots'] as num?)?.toInt();
    if (serverMaxSlots != null && serverMaxSlots > 0) {
      maxSlots = serverMaxSlots;
    } else {
      maxSlots = SubscriptionService.instance.entitlements.maxChatSlots;
    }
    if (res.containsKey('unblurredSparks')) {
      unblurredSparks = res['unblurredSparks'] == true;
    } else {
      unblurredSparks =
          SubscriptionService.instance.entitlements.unblurredSparks;
    }

    final liveSparks = (res['sparks'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final liveActive = (res['active'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final liveArchived = (res['archived'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    // Preserve loaded messages by thread id during background polling
    final existingMsgs = <String, List<ChatMessage>>{};
    for (final t in [...active, ...archived]) {
      if (t.id != null && t.messages.isNotEmpty) {
        existingMsgs[t.id!] = List<ChatMessage>.from(t.messages);
      }
    }

    active.clear();
    archived.clear();
    sparks.clear();
    _sparkThreadIds.clear();

    bool seenUpdated = false;
    final threadsToFetchUnread = <ChatThread>[];

    for (final t in liveActive) {
      final partner = t['partner'] as Map<String, dynamic>?;
      if (partner == null) continue;
      final tid = t['id'].toString();
      final lastMsg = (t['last_message'] ?? '').toString();
      final lastMsgAtMs =
          DateTime.tryParse((t['last_message_at'] ?? '').toString())
              ?.millisecondsSinceEpoch ??
          0;
      final seenAtMs = _lastSeenAtMs[tid] ?? 0;

      if (_openThreadId == tid && lastMsgAtMs > seenAtMs) {
        _lastSeenAtMs[tid] = lastMsgAtMs;
        seenUpdated = true;
      }

      final thread = ChatThread(
        id: tid,
        profile: _mapPartner(partner),
        messages: existingMsgs[tid] ??
            (lastMsg.isNotEmpty ? [ChatMessage(lastMsg, mine: false)] : []),
        timeLabel: 'Now',
        online: true,
        lastMessageAtMs: lastMsgAtMs,
      );
      active.add(thread);

      if (_openThreadId != tid && lastMsgAtMs > seenAtMs) {
        threadsToFetchUnread.add(thread);
      }
    }

    if (threadsToFetchUnread.isNotEmpty) {
      await Future.wait(
        threadsToFetchUnread.map((thread) async {
          final tid = thread.id!;
          final rawMsgs = await ApiService.getMessages(tid);
          if (rawMsgs == null) return;
          final seenAtMs = _lastSeenAtMs[tid] ?? 0;

          int lastMineIndex = -1;
          final parsed = <ChatMessage>[];
          final createdAtList = <int>[];

          for (int i = 0; i < rawMsgs.length; i++) {
            final m = rawMsgs[i];
            final isMine = myId != null && m['sender_id'].toString() == myId;
            if (isMine) lastMineIndex = i;
            final isCoffee = m['message_type'] == 'coffee_invite';
            CoffeeInvite? invite;
            if (isCoffee) {
              invite = CoffeeInvite()
                ..messageId = m['id'].toString()
                ..accepted = m['coffee_accepted'] == true;
            }
            parsed.add(ChatMessage(
              (m['content'] ?? '').toString(),
              mine: isMine,
              invite: invite,
              id: m['id']?.toString(),
            ));
            final ms =
                DateTime.tryParse((m['created_at'] ?? '').toString())
                    ?.millisecondsSinceEpoch ??
                0;
            createdAtList.add(ms);
            if (ms > thread.lastMessageAtMs) {
              thread.lastMessageAtMs = ms;
            }
          }

          if (parsed.isNotEmpty) {
            thread.messages
              ..clear()
              ..addAll(parsed);
          }

          int unread = 0;
          for (int i = 0; i < parsed.length; i++) {
            if (parsed[i].mine) continue;
            if (seenAtMs > 0) {
              if (createdAtList[i] > seenAtMs) unread++;
            } else if (i > lastMineIndex) {
              unread++;
            }
          }
          thread.unreadCount = unread;
          thread.unread = unread > 0;
        }),
      );
    }

    if (seenUpdated) {
      await _saveSeenMap(myId);
    }

    for (final t in liveArchived) {
      final partner = t['partner'] as Map<String, dynamic>?;
      if (partner == null) continue;
      final tid = t['id'].toString();
      final lastMsg = (t['last_message'] ?? '').toString();
      archived.add(ChatThread(
        id: tid,
        profile: _mapPartner(partner),
        messages: existingMsgs[tid] ??
            (lastMsg.isNotEmpty ? [ChatMessage(lastMsg, mine: false)] : []),
        timeLabel: 'Archived',
      ));
    }

    for (final t in liveSparks) {
      final partner = t['partner'] as Map<String, dynamic>?;
      if (partner == null) continue;
      final p = _mapPartner(
        partner,
        isVipSender: t['is_vip_sender'] == true,
      );
      final rawTid = t['id']?.toString();
      if (rawTid != null && rawTid.isNotEmpty && rawTid != 'null') {
        _sparkThreadIds[p.id] = rawTid;
      }
      sparks.add(p);
    }

    notifyListeners();
  }

  Future<void> loadMessages(ChatThread t) async {
    if (t.id == null) return;
    final rawMsgs = await ApiService.getMessages(t.id!);
    if (rawMsgs == null) return;

    final myId = await SessionService.getUserId();
    t.messages.clear();
    int latestMs = t.lastMessageAtMs;
    for (final m in rawMsgs) {
      final isMine = myId != null && m['sender_id'].toString() == myId;
      final isCoffee = m['message_type'] == 'coffee_invite';
      CoffeeInvite? invite;
      if (isCoffee) {
        invite = CoffeeInvite()
          ..messageId = m['id'].toString()
          ..accepted = m['coffee_accepted'] == true;
      }
      t.messages.add(ChatMessage(
        (m['content'] ?? '').toString(),
        mine: isMine,
        invite: invite,
        id: m['id']?.toString(),
      ));
      final ms =
          DateTime.tryParse((m['created_at'] ?? '').toString())
              ?.millisecondsSinceEpoch ??
          0;
      if (ms > latestMs) latestMs = ms;
    }
    t.lastMessageAtMs = latestMs;
    if (_openThreadId == t.id) {
      markRead(t);
    } else {
      notifyListeners();
    }
  }

  bool get isFull => active.length >= maxSlots;

  ChatThread? threadFor(String id) {
    for (final t in active) {
      if (t.profile.id == id) return t;
    }
    return null;
  }

  static int syncFor(VerifiedProfile p) =>
      86 + (p.id.codeUnits.fold<int>(0, (a, b) => a + b) % 11);

  /// Moves a spark into an active slot immediately and persists in background.
  Future<ChatThread?> startChat(VerifiedProfile p) async {
    final existing = threadFor(p.id);
    if (existing != null) return existing;
    if (isFull) return null;
    sparks.removeWhere((s) => s.id == p.id);
    final knownThreadId = _sparkThreadIds.remove(p.id);
    String? resolvedId = (knownThreadId != null &&
            knownThreadId.isNotEmpty &&
            knownThreadId != 'null')
        ? knownThreadId
        : null;

    if (resolvedId != null) {
      final res = await ApiService.updateThreadStatus(resolvedId, 'active');
      if (res['success'] != true) return null;
    } else {
      final res = await ApiService.sendVibeWithThread(
        p.id,
        'vibe',
        activateChat: true,
      );
      if (res['success'] != true) return null;
      final tMap = res['thread'] as Map<String, dynamic>?;
      resolvedId = tMap?['id']?.toString();
    }

    if (resolvedId == null || resolvedId.isEmpty || resolvedId == 'null') {
      await syncFromBackend(silent: true);
      return threadFor(p.id);
    }

    final created = ChatThread(id: resolvedId, profile: p, online: true);
    active.insert(0, created);
    notifyListeners();
    // Refresh messages & metadata in background without blocking navigation
    syncFromBackend(silent: true);
    return created;
  }

  /// Called when mutual vibe is triggered (e.g., Blind Vibe Room or right swipe).
  Future<void> addMutual(VerifiedProfile p) async {
    await ApiService.sendVibe(p.id, 'vibe');
    await syncFromBackend(silent: true);
  }

  void archive(ChatThread t) {
    active.remove(t);
    archived.insert(0, t);
    notifyListeners();
    if (t.id != null) {
      ApiService.updateThreadStatus(t.id!, 'archived');
    }
  }

  /// Restores an archived chat into a free slot. Returns false if full.
  bool restore(ChatThread t) {
    if (isFull) return false;
    archived.remove(t);
    active.insert(0, t);
    notifyListeners();
    if (t.id != null) {
      ApiService.updateThreadStatus(t.id!, 'active');
    }
    return true;
  }

  Future<void> send(ChatThread t, String text, {bool mine = true}) async {
    final msg = ChatMessage(text, mine: mine);
    t.messages.add(msg);
    t.timeLabel = 'Now';
    t.unread = false;
    notifyListeners();

    if (mine) {
      var threadId = t.id;
      if (threadId == null) {
        await ApiService.sendVibe(t.profile.id, 'vibe', activateChat: true);
        await syncFromBackend(silent: true);
        threadId = threadFor(t.profile.id)?.id;
      }
      if (threadId != null) {
        final saved = await ApiService.sendMessage(threadId, text);
        if (saved != null && saved['id'] != null) {
          msg.id = saved['id'].toString();
        }
      }
    }
  }

  Future<bool> deleteMessage(ChatThread t, ChatMessage m) async {
    if (!m.mine || m.isDeleted) return false;
    final oldText = m.text;
    m.text = deletedMarker;
    notifyListeners();
    if (t.id != null && m.id != null) {
      final ok = await ApiService.deleteMessage(t.id!, m.id!);
      if (!ok) {
        m.text = oldText;
        notifyListeners();
        return false;
      }
    }
    return true;
  }

  Future<void> sendPhoto(ChatThread t, String localPath) async {
    t.messages.add(ChatMessage('$imagePrefix$localPath', mine: true));
    t.timeLabel = 'Now';
    t.unread = false;
    notifyListeners();

    final publicUrl = await ApiService.uploadImageToBucket(
      filePath: localPath,
      bucket: 'live-moments',
    );
    var threadId = t.id;
    if (threadId == null) {
      await ApiService.sendVibe(t.profile.id, 'vibe', activateChat: true);
      await syncFromBackend(silent: true);
      threadId = threadFor(t.profile.id)?.id;
    }
    if (threadId != null) {
      await ApiService.sendMessage(threadId, '$imagePrefix$publicUrl');
    }
  }

  CoffeeInvite? coffeeInviteOf(ChatThread t) {
    for (final m in t.messages.reversed) {
      if (m.invite != null) return m.invite;
    }
    return null;
  }

  CoffeeInvite sendCoffeeInvite(ChatThread t) {
    final invite = CoffeeInvite();
    t.messages.add(ChatMessage('Coffee Date invite', mine: true, invite: invite));
    t.timeLabel = 'Now';
    notifyListeners();

    if (t.id != null) {
      ApiService.sendMessage(
        t.id!,
        'Coffee Date invite',
        messageType: 'coffee_invite',
      ).then((msg) {
        if (msg != null) {
          invite.messageId = msg['id']?.toString();
        }
      });
    }
    return invite;
  }

  Future<void> acceptCoffeeInvite(ChatThread t, CoffeeInvite invite) async {
    invite.accepted = true;
    notifyListeners();

    if (invite.messageId != null) {
      await ApiService.acceptCoffeeInvite(invite.messageId!);
    }
    if (t.id != null) {
      await ApiService.sendMessage(t.id!, 'Coffee sounds perfect. I am in!');
      await loadMessages(t);
    }
  }

  void markRead(ChatThread t) {
    final tid = t.id;
    final wasUnread = t.unread || t.unreadCount > 0;
    t.unread = false;
    t.unreadCount = 0;

    if (tid != null) {
      final seenMs = t.lastMessageAtMs > 0
          ? t.lastMessageAtMs
          : DateTime.now().millisecondsSinceEpoch;
      if (seenMs > (_lastSeenAtMs[tid] ?? 0)) {
        _lastSeenAtMs[tid] = seenMs;
        SessionService.getUserId().then((myId) {
          _saveSeenMap(myId);
        });
      }
    }

    if (wasUnread) {
      notifyListeners();
    }
  }

  void removeThread(ChatThread t) {
    active.remove(t);
    archived.remove(t);
    notifyListeners();
  }
}
