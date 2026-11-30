import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable, listEquals, mapEquals, setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/chat_repository.dart';
import '../data/models/secure_room.dart';

/// Chatning shu telefondagi sozlamalari — Telegram'dagidek qadash, ovozsiz qilish, arxiv va
/// xabarni "faqat o'zimda" o'chirish (2026-11-26, egasi). Backendda bular hali yo'q
/// (`TEZKOR_HIMOYA_BACKEND_CHAT_PUSH_2026_11_26.md`, 4–5) — `Prefs` da hisob bo'yicha saqlanadi,
/// boshqa telefonga o'tmaydi. Faqat id'lar; xabar matni yozilmaydi.
@immutable
class ChatLocalState {
  const ChatLocalState({
    this.pinned = const [],
    this.muted = const {},
    this.archived = const {},
    this.hidden = const {},
    this.pinnedMessages = const {},
  });

  /// Qadalgan xonalar, tartib bilan (birinchisi eng tepada), ko'pi bilan [maxPinned].
  final List<String> pinned;

  /// Ovozsiz xonalar: tugash vaqti (`null` — doim).
  final Map<String, DateTime?> muted;
  final Set<String> archived;

  /// "Faqat o'zimda" o'chirilgan xabarlar: xona → xabar id'lari.
  final Map<String, Set<String>> hidden;

  /// Xona tepasida qadalgan xabar (Telegram'dagidek, xonada bittadan): xona → xabar id si.
  final Map<String, String> pinnedMessages;

  static const maxPinned = 5;

  bool isPinned(String roomId) => pinned.contains(roomId);
  bool isArchived(String roomId) => archived.contains(roomId);

  bool isMuted(String roomId, DateTime now) {
    if (!muted.containsKey(roomId)) return false;
    final until = muted[roomId];
    return until == null || until.isAfter(now);
  }

  bool isHidden(String roomId, String messageId) => hidden[roomId]?.contains(messageId) ?? false;

  ChatLocalState copyWith({
    List<String>? pinned,
    Map<String, DateTime?>? muted,
    Set<String>? archived,
    Map<String, Set<String>>? hidden,
    Map<String, String>? pinnedMessages,
  }) => ChatLocalState(
    pinned: pinned ?? this.pinned,
    muted: muted ?? this.muted,
    archived: archived ?? this.archived,
    hidden: hidden ?? this.hidden,
    pinnedMessages: pinnedMessages ?? this.pinnedMessages,
  );

  Map<String, dynamic> toJson() => {
    'v': 1,
    'pinned': pinned,
    'muted': {for (final e in muted.entries) e.key: e.value?.toUtc().toIso8601String()},
    'archived': archived.toList(),
    'hidden': {for (final e in hidden.entries) e.key: e.value.toList()},
    'pinned_messages': pinnedMessages,
  };

  static ChatLocalState fromJson(Object? raw) {
    if (raw is! Map) return const ChatLocalState();
    List<String> strings(Object? v) => v is List ? v.whereType<String>().where((s) => s.isNotEmpty).toList() : const [];
    final muted = <String, DateTime?>{};
    final m = raw['muted'];
    if (m is Map) {
      for (final e in m.entries) {
        if (e.key is! String) continue;
        final v = e.value;
        muted[e.key as String] = v is String ? DateTime.tryParse(v)?.toLocal() : null;
      }
    }
    final hidden = <String, Set<String>>{};
    final h = raw['hidden'];
    if (h is Map) {
      for (final e in h.entries) {
        if (e.key is String) hidden[e.key as String] = strings(e.value).toSet();
      }
    }
    final pm = raw['pinned_messages'];
    return ChatLocalState(
      pinned: strings(raw['pinned']).take(maxPinned).toList(),
      muted: muted,
      archived: strings(raw['archived']).toSet(),
      hidden: hidden,
      pinnedMessages: {
        if (pm is Map)
          for (final e in pm.entries)
            if (e.key is String && e.value is String && (e.value as String).isNotEmpty)
              e.key as String: e.value as String,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ChatLocalState &&
      listEquals(other.pinned, pinned) &&
      mapEquals(other.muted, muted) &&
      setEquals(other.archived, archived) &&
      mapEquals(other.pinnedMessages, pinnedMessages) &&
      _hiddenEquals(other.hidden, hidden);

  static bool _hiddenEquals(Map<String, Set<String>> a, Map<String, Set<String>> b) =>
      a.length == b.length && a.entries.every((e) => setEquals(b[e.key], e.value));

  @override
  int get hashCode => Object.hash(Object.hashAll(pinned), muted.length, archived.length, hidden.length);
}

/// Ovozsiz qilish muddati.
enum ChatMuteFor { hour, eightHours, day, forever }

/// Qadash natijasi: [full] — allaqachon [ChatLocalState.maxPinned] ta qadalgan.
enum ChatPinResult { pinned, unpinned, full }

final chatLocalProvider = NotifierProvider<ChatLocalController, ChatLocalState>(ChatLocalController.new);

class ChatLocalController extends Notifier<ChatLocalState> {
  String _user = '';

  /// Testlarda vaqtni almashtirish uchun.
  DateTime Function() clock = DateTime.now;

  @override
  ChatLocalState build() {
    _user = ref.watch(sessionProvider.select((s) => s.isSignedIn ? (s.user?.id ?? '') : ''));
    if (_user.isEmpty) return const ChatLocalState();
    try {
      final raw = ref.read(prefsProvider).chatLocal(_user);
      if (raw == null || raw.isEmpty) return const ChatLocalState();
      return ChatLocalState.fromJson(jsonDecode(raw));
    } catch (_) {
      // Buzilgan yozuv yoki xotira yo'q (testlar) — bo'sh holat.
      return const ChatLocalState();
    }
  }

  /// Server qo'llaydimi (404/405 — eski backend: faqat telefonda).
  bool _serverOff = false;

  /// "Doim" ovozsiz — uzoq kelajak sanasi (MD §10).
  static final forever = DateTime.utc(2099, 1, 1);

  /// Serverga faqat o'zgargan maydonlar; xato jim (holat telefonda qoladi).
  void _push(String roomId, Map<String, dynamic> body) {
    if (_serverOff) return;
    unawaited(() async {
      try {
        await ref.read(chatRepositoryProvider).setMeSettings(roomId, body);
      } on ApiError catch (e) {
        if (e.status == 404 || e.status == 405) _serverOff = true;
      } catch (_) {}
    }());
  }

  /// Xonalar ro'yxati keldi: serverda shaxsiy sozlamalar bo'lsa — ular asosiy (boshqa qurilmalar bilan bir xil).
  void applyServer(List<SecureRoom> rooms) {
    final known = rooms.where((r) => r.me != null).toList();
    if (known.isEmpty) return;
    final now = clock();
    final pinned = known.where((r) => r.me!.pinned && !r.me!.archived).toList()
      ..sort((a, b) => a.me!.pinOrder.compareTo(b.me!.pinOrder));
    final muted = <String, DateTime?>{
      for (final r in known)
        if (r.me!.mutedUntil case final until? when until.isAfter(now)) r.id: until.year >= 2090 ? null : until,
    };
    _save(
      state.copyWith(
        pinned: [for (final r in pinned) r.id].take(ChatLocalState.maxPinned).toList(),
        muted: muted,
        archived: {
          for (final r in known)
            if (r.me!.archived) r.id,
        },
      ),
      local: true,
    );
  }

  void _save(ChatLocalState next, {bool local = false}) {
    if (next == state) return;
    state = next;
    if (_user.isEmpty) return;
    try {
      unawaited(ref.read(prefsProvider).setChatLocal(_user, jsonEncode(next.toJson())));
    } catch (_) {
      // Xotira yo'q (testlar) — holat faqat shu sessiyada.
    }
  }

  ChatPinResult togglePin(String roomId) {
    if (state.isPinned(roomId)) {
      _save(state.copyWith(pinned: [...state.pinned]..remove(roomId)));
      _push(roomId, {'pinned': false});
      return ChatPinResult.unpinned;
    }
    if (state.pinned.length >= ChatLocalState.maxPinned) return ChatPinResult.full;
    // Qadalgan chat arxivdan chiqadi (Telegram kabi).
    final wasArchived = state.isArchived(roomId);
    _save(state.copyWith(pinned: [roomId, ...state.pinned], archived: {...state.archived}..remove(roomId)));
    _pushPinOrder(
      extra: {
        roomId: {'pinned': true, if (wasArchived) 'archived': false},
      },
    );
    return ChatPinResult.pinned;
  }

  /// Qadalganlar tartibi serverga (eng tepadagisi — 0).
  void _pushPinOrder({Map<String, Map<String, dynamic>> extra = const {}}) {
    for (final (i, id) in state.pinned.indexed) {
      _push(id, {...?extra[id], 'pinned': true, 'pin_order': i});
    }
  }

  /// Qadalganlar tartibi (bosib turib surish).
  void reorderPinned(int from, int to) {
    final list = [...state.pinned];
    if (from < 0 || from >= list.length) return;
    final item = list.removeAt(from);
    list.insert(to.clamp(0, list.length), item);
    _save(state.copyWith(pinned: list));
    _pushPinOrder();
  }

  void mute(String roomId, ChatMuteFor period) {
    final now = clock();
    final until = switch (period) {
      ChatMuteFor.hour => now.add(const Duration(hours: 1)),
      ChatMuteFor.eightHours => now.add(const Duration(hours: 8)),
      ChatMuteFor.day => now.add(const Duration(days: 1)),
      ChatMuteFor.forever => null,
    };
    _save(state.copyWith(muted: {...state.muted, roomId: until}));
    _push(roomId, {'muted_until': (until ?? forever).toUtc().toIso8601String()});
  }

  void unmute(String roomId) {
    _save(state.copyWith(muted: {...state.muted}..remove(roomId)));
    _push(roomId, {'muted_until': null});
  }

  void setArchived(String roomId, bool value) {
    final archived = {...state.archived};
    value ? archived.add(roomId) : archived.remove(roomId);
    // Arxivlangan chat qadalgan bo'lib qolmaydi.
    final wasPinned = state.isPinned(roomId);
    _save(state.copyWith(archived: archived, pinned: value ? ([...state.pinned]..remove(roomId)) : null));
    _push(roomId, {'archived': value, if (value && wasPinned) 'pinned': false});
  }

  /// Arxivdagi ovozsiz bo'lmagan xonaga yangi xabar keldi — Telegram kabi arxivdan chiqadi.
  void unarchiveOnMessage(String roomId) {
    if (!state.isArchived(roomId) || state.isMuted(roomId, clock())) return;
    // Server o'zi ham chiqaradi (MD §10) — faqat mahalliy holat.
    _save(state.copyWith(archived: {...state.archived}..remove(roomId)));
  }

  void hideMessages(String roomId, Iterable<String> messageIds) {
    final ids = messageIds.where((id) => id.isNotEmpty).toSet();
    if (ids.isEmpty) return;
    _save(
      state.copyWith(
        hidden: {
          ...state.hidden,
          roomId: {...?state.hidden[roomId], ...ids},
        },
      ),
    );
  }

  /// Xabarni xona tepasiga qadash (oldingisi almashadi) yoki olish ([messageId] bo'sh).
  void pinMessage(String roomId, String messageId) {
    final map = {...state.pinnedMessages};
    messageId.isEmpty ? map.remove(roomId) : map[roomId] = messageId;
    _save(state.copyWith(pinnedMessages: map));
  }

  /// Chat o'chirildi — uning hamma mahalliy yozuvlari ham.
  void forget(String roomId) => _save(
    state.copyWith(
      pinned: [...state.pinned]..remove(roomId),
      muted: {...state.muted}..remove(roomId),
      archived: {...state.archived}..remove(roomId),
      hidden: {...state.hidden}..remove(roomId),
      pinnedMessages: {...state.pinnedMessages}..remove(roomId),
    ),
  );
}

/// Ruxsat etilgan reaksiyalar (`GET /secure-chat-config`, MD 2026-11-26 §13); o'qilmasa — bo'sh (reaksiya yo'q).
final chatReactionsProvider = FutureProvider<List<String>>((ref) async {
  try {
    return await ref.read(chatRepositoryProvider).allowedReactions();
  } catch (_) {
    return const [];
  }
});
