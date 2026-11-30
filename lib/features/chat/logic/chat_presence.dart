import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

import '../data/chat_repository.dart';
import '../data/models/peer_presence.dart';
import 'chat_access.dart';
import 'chat_room_info_provider.dart';

/// Ochiq xona ishtirokchilarining onlayn holati (MD 2026-11-26 §9): user_id → holat.
///
/// Boshi — xona qatoridagi ishtirokchilar; ustidan `presence.changed` (user socket) va har
/// [PeerPresence.refreshEvery] da xona tafsiloti (`GET /secure-chats/{id}`) — eski "onlayn" belgisi
/// abadiy qolmasin. Backend bermagan odam ro'yxatda yo'q (ko'rsatilmaydi).
final chatPresenceProvider = NotifierProvider.autoDispose.family<ChatPresence, Map<String, PeerPresence>, String>(
  ChatPresence.new,
);

class ChatPresence extends Notifier<Map<String, PeerPresence>> {
  ChatPresence(this.roomId);

  final String roomId;
  final _live = <String, PeerPresence>{};

  @override
  Map<String, PeerPresence> build() {
    final room = ref.watch(chatRoomInfoProvider(roomId));
    final socket = ref.watch(userSocketProvider);
    final sub = socket.on('presence.changed').listen(_onEvent);
    final timer = Timer.periodic(PeerPresence.refreshEvery, (_) => unawaited(_refresh()));
    ref.onDispose(() {
      unawaited(sub.cancel());
      timer.cancel();
    });
    final out = <String, PeerPresence>{};
    for (final p in room?.participants ?? const []) {
      final pr = p.presence;
      if (pr != null && p.userId.isNotEmpty) out[p.userId] = pr;
    }
    // Hodisadan kelgani yangiroq bo'lsa — u qoladi.
    _live.forEach((id, pr) {
      final base = out[id];
      if (base == null || !pr.receivedAt.isBefore(base.receivedAt)) out[id] = pr;
    });
    return Map.unmodifiable(out);
  }

  void _onEvent(Map<String, dynamic> e) {
    final data = {...dict(e['data']), ...e};
    final id = str(data['user_id']).trim();
    if (id.isEmpty || !ref.mounted) return;
    final pr = PeerPresence.tryParse(data);
    if (pr == null) return;
    // Faqat shu xona ishtirokchisi (boshqa xonaning odami bu yerda ko'rsatilmaydi).
    final room = ref.read(chatRoomInfoProvider(roomId));
    if (room == null || !room.participants.any((p) => p.userId == id)) return;
    _live[id] = pr;
    state = Map.unmodifiable({...state, id: pr});
  }

  Future<void> _refresh() async {
    if (!ref.mounted || !ref.read(chatAllowedProvider)) return;
    try {
      final room = await ref.read(chatRepositoryProvider).room(roomId);
      if (!ref.mounted || room == null) return;
      final next = <String, PeerPresence>{};
      for (final p in room.participants) {
        final pr = p.presence;
        if (pr != null && p.userId.isNotEmpty) next[p.userId] = pr;
      }
      _live
        ..clear()
        ..addAll(next);
      state = Map.unmodifiable(next);
    } catch (_) {
      // O'qilmadi: sarlavha qayta chiziladi — eskirgan "onlayn" o'zi yo'qoladi.
      if (ref.mounted) state = Map.unmodifiable({...state});
    }
  }
}

/// Sarlavha uchun matn: "onlayn", "oxirgi marta 14:05", "oxirgi marta kecha 14:05",
/// "oxirgi marta 21.11.2026", "yaqinda bo'lgan" …; noma'lum — ''.
String chatPresenceText(AppLocalizations l, PeerPresence? p, {required DateTime now}) {
  if (p == null) return '';
  if (p.onlineAt(now)) return l.chatPresenceOnline;
  final at = p.lastSeenAt?.toLocal();
  if (at != null) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final diff = today.difference(day).inDays;
    if (diff <= 0) return l.chatPresenceSeenAt(formatTime(at));
    if (diff == 1) return l.chatPresenceSeenYesterday(formatTime(at));
    return l.chatPresenceSeenAt(formatDate(at));
  }
  return switch (p.category) {
    'recently' => l.chatPresenceRecently,
    'this_week' => l.chatPresenceThisWeek,
    'long_ago' => l.chatPresenceLongAgo,
    _ => '',
  };
}
