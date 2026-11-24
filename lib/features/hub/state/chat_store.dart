import 'package:flutter/foundation.dart';
import 'package:vivr/core/models/vivr_profile.dart';

/// Coffee Date invite attached to a chat message (mock, local only).
class CoffeeInvite {
  bool accepted = false;
}

class ChatMessage {
  final String text;
  final bool mine;
  final CoffeeInvite? invite;
  const ChatMessage(this.text, {required this.mine, this.invite});
}

class ChatThread {
  final VerifiedProfile profile;
  final List<ChatMessage> messages;
  String tag;
  String timeLabel;
  bool unread;
  bool online;

  ChatThread({
    required this.profile,
    List<ChatMessage>? messages,
    this.tag = 'Matched via 2-Min Vibe Room',
    this.timeLabel = 'Now',
    this.unread = false,
    this.online = false,
  }) : messages = messages != null ? List<ChatMessage>.from(messages) : [];

  String get preview => messages.isEmpty ? tag : messages.last.text;
}

/// Local-only mock state for Sparks strip + max-3 active chat slots.
class ChatStore extends ChangeNotifier {
  static const int maxSlots = 3;

  final List<ChatThread> active = [];
  final List<ChatThread> archived = [];
  final List<VerifiedProfile> sparks = [];

  ChatStore() {
    final feed = VivrMockData.discoveryFeed;
    active.add(ChatThread(
      profile: feed[1], // Meera
      messages: [
        const ChatMessage('Loved your 35mm gallery shots.', mine: false),
      ],
      timeLabel: '1h',
      online: true,
    ));
    active.add(ChatThread(
      profile: feed[2], // Kabir
      messages: [
        const ChatMessage('Down for that late-night espresso run?', mine: false),
      ],
      timeLabel: '2m',
      unread: true,
    ));
    sparks.addAll([feed[0], feed[3]]); // Aanya, Tara
  }

  bool get isFull => active.length >= maxSlots;

  ChatThread? threadFor(String id) {
    for (final t in active) {
      if (t.profile.id == id) return t;
    }
    return null;
  }

  /// Vibe match percentage (deterministic mock).
  static int syncFor(VerifiedProfile p) =>
      86 + (p.id.codeUnits.fold<int>(0, (a, b) => a + b) % 11);

  /// Moves a spark into an active slot. Returns the thread, or null if full.
  ChatThread? startChat(VerifiedProfile p) {
    final existing = threadFor(p.id);
    if (existing != null) return existing;
    if (isFull) return null;
    sparks.removeWhere((s) => s.id == p.id);
    final t = ChatThread(profile: p, online: true);
    active.insert(0, t);
    notifyListeners();
    return t;
  }

  /// Called when both sides accepted inside a Vibe Room.
  void addMutual(VerifiedProfile p) {
    if (threadFor(p.id) != null) return;
    if (!isFull) {
      final t = startChat(p);
      t?.unread = true;
      t?.messages.add(const ChatMessage(
        'Mutual spark from the Vibe Room. Say hi.',
        mine: false,
      ));
      t?.timeLabel = 'Now';
      notifyListeners();
    } else if (!sparks.any((s) => s.id == p.id)) {
      sparks.insert(0, p);
      notifyListeners();
    }
  }

  void archive(ChatThread t) {
    active.remove(t);
    archived.insert(0, t);
    notifyListeners();
  }

  /// Restores an archived chat into a free slot. Returns false if full.
  bool restore(ChatThread t) {
    if (isFull) return false;
    archived.remove(t);
    active.insert(0, t);
    notifyListeners();
    return true;
  }

  void send(ChatThread t, String text, {bool mine = true}) {
    t.messages.add(ChatMessage(text, mine: mine));
    t.timeLabel = 'Now';
    t.unread = false;
    notifyListeners();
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
    return invite;
  }

  void acceptCoffeeInvite(ChatThread t, CoffeeInvite invite) {
    invite.accepted = true;
    t.messages.add(const ChatMessage('Coffee sounds perfect. I am in!', mine: false));
    t.timeLabel = 'Now';
    notifyListeners();
  }

  void markRead(ChatThread t) {
    if (t.unread) {
      t.unread = false;
      notifyListeners();
    }
  }
}
