import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/chat_repository.dart';
import '../data/models/secure_room.dart';
import 'chat_access.dart';
import 'chat_local.dart';
import 'chat_rooms_reducer.dart';
import 'chat_urgent_records_controller.dart';

/// Hisobning BARCHA xonalari — bitta umumiy ombor (ro'yxat, xona sarlavhasi,
/// `read_only`). Sessiya davomida tirik turadi.
///
/// - `GET /secure-chats` bir marta o'qiladi, keyin `/ws/users/me` hodisalari
///   bilan yangilanadi: `secure_chat.message_created` (tepaga chiqish,
///   o'qilmagan +1), `secure_chat.read` (men o'qidim), `secure_chat.read_only`.
/// - User socket QAYTA ulanganda ro'yxat qayta o'qiladi (o'tkazib yuborilgan
///   hodisalar uchun).
/// - Har o'zgarishda pastki menyudagi chat belgisi yangilanadi
///   (`badgesProvider.setChats`).
/// - Tasdiqlanmagan advokat uchun (`secure_chat` yopiq) API chaqirilmaydi.
final chatRoomsProvider = AsyncNotifierProvider<ChatRoomsController, List<SecureRoom>>(ChatRoomsController.new);

class ChatRoomsController extends AsyncNotifier<List<SecureRoom>> {
  String _me = '';
  String _openRoom = '';
  final _counted = <String>{};
  Timer? _reloadTimer;
  int _seq = 0;

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  @override
  Future<List<SecureRoom>> build() async {
    final me = ref.watch(sessionProvider.select((s) => s.isSignedIn ? (s.user?.id ?? '') : ''));
    final allowed = ref.watch(chatAllowedProvider);
    if (me != _me) {
      _me = me;
      _openRoom = '';
      _counted.clear();
    }
    _reloadTimer?.cancel();
    listenSelf((_, next) {
      if (next is AsyncData<List<SecureRoom>>) _publishBadge(next.value);
    });
    // Ovozsiz qilingan / yoqilgan chat — sarlavhadagi son darhol yangilanadi.
    ref.listen(chatLocalProvider, (_, _) {
      final rooms = state.value;
      if (rooms != null) _publishBadge(rooms);
    });
    if (me.isEmpty || !allowed) return const [];

    final socket = ref.watch(userSocketProvider);
    final events = socket.on('secure_chat.').listen(_onEvent);
    final resync = socket.reconnected.listen((_) => _scheduleReload(Duration.zero));
    ref.onDispose(() {
      events.cancel();
      resync.cancel();
      _reloadTimer?.cancel();
    });
    _seq++;
    final loaded = sortRooms(await _repo.rooms());
    _syncLocal(loaded);
    return loaded;
  }

  /// Serverdagi shaxsiy sozlamalar (qadash, ovozsiz, arxiv) mahalliy holatga (MD 2026-11-26 §10).
  void _syncLocal(List<SecureRoom> rooms) {
    if (!ref.mounted) return;
    Future.microtask(() {
      if (ref.mounted) ref.read(chatLocalProvider.notifier).applyServer(rooms);
    });
  }

  /// Pull-to-refresh: xato bo'lsa ro'yxat saqlanadi, xato chaqiruvchiga qaytadi.
  /// Tezkor advokat yozuvlari ham birga qayta o'qiladi (web `load()`).
  Future<void> refresh() async {
    if (_me.isEmpty || !ref.read(chatAllowedProvider)) return;
    if (ref.read(chatUrgentRecordsProvider.exists)) unawaited(ref.read(chatUrgentRecordsProvider.notifier).reload());
    final mine = ++_seq;
    final rooms = await _repo.rooms();
    if (!ref.mounted || mine != _seq) return;
    state = AsyncData(sortRooms(rooms));
    _syncLocal(rooms);
  }

  /// Ekrandagi xona: unga kelgan xabarlar o'qilmagan hisoblanmaydi.
  void openRoom(String roomId) {
    _openRoom = roomId;
    final rooms = state.value;
    if (rooms != null) _set(markRoomRead(rooms, roomId));
  }

  /// "O'qilgan deb belgilash" (ro'yxat menyusi): son darhol 0, backendda tarix o'qilganda
  /// (`GET /secure-chats/{id}/messages` — o'qilgan belgisini qo'yadi) belgilanadi. Xato — jim:
  /// keyingi ro'yxat o'qilishida haqiqiy son qaytadi.
  Future<void> markRead(String roomId) async {
    final rooms = state.value;
    if (rooms != null) _set(markRoomRead(rooms, roomId));
    try {
      // MD 2026-11-26 §11: tarixni yuklamasdan.
      await _repo.markRead(roomId);
    } on ApiError catch (e) {
      if (e.status != 404 && e.status != 405) return;
      try {
        await _repo.messages(roomId);
      } on ApiError {
        // Jim.
      }
    }
  }

  void closeRoom(String roomId) {
    if (_openRoom == roomId) _openRoom = '';
  }

  /// Chat o'chirildi (`DELETE /secure-chats/{id}`): ro'yxatdan darhol olinadi.
  void dropRoom(String roomId) {
    final rooms = state.value;
    if (rooms != null) _set(withoutRoom(rooms, roomId));
  }

  /// Avtomatik o'chirish muddati saqlandi — ro'yxat qatori ham yangilanadi.
  void setAutoDelete(String roomId, int hours) {
    final rooms = state.value;
    if (rooms != null) _set(setRoomAutoDelete(rooms, roomId, hours));
  }

  /// Xona socketida eshitilgan (yoki o'zim yuborgan) xabar ro'yxatga ham tushadi.
  void noteRoomMessage(String roomId, Map<String, dynamic> message) {
    final rooms = state.value;
    if (rooms == null) return;
    final r = applyRoomMessage(
      rooms: rooms,
      roomId: roomId,
      message: message,
      me: _me,
      openRoom: _openRoom,
      counted: _counted,
    );
    if (r == null) return;
    _set(r.rooms);
    if (r.unknownRoom) _scheduleReload(const Duration(milliseconds: 600));
  }

  void _onEvent(Map<String, dynamic> e) {
    final event = e['event'];
    if (event is! String) return;
    final rooms = state.value;
    if (rooms == null) {
      // Birinchi o'qish xato bilan tugagan: yangi xabar — qayta o'qish signali.
      // 2026-11-18 dan mijozda "Xabarlar" pastki menyuda emas — sarlavhadagi son
      // chatlar ro'yxati ochilmasa ham tiklansin.
      if (event == 'secure_chat.message_created' && state.hasError && !state.isLoading) {
        _scheduleReload(const Duration(milliseconds: 600));
      }
      return;
    }
    final data = dict(e['data']);
    final ev = secureChatEventOf(e);
    final roomId = ev.roomId;
    if (roomId.isEmpty) return;
    switch (event) {
      case 'secure_chat.read':
        // Boshqa qurilmada yoki shu qurilmaning tarix so'rovida o'qildi.
        final userId = str(e['user_id'] ?? data['user_id']);
        if (userId.isEmpty || userId == _me) _set(markRoomRead(rooms, roomId));
      case 'secure_chat.read_only':
        _set(markRoomReadOnly(rooms, roomId));
      case 'secure_chat.settings_changed':
        // Boshqa qurilmada qadash/ovozsiz/arxiv o'zgardi — ro'yxat qayta o'qiladi.
        _scheduleReload(const Duration(milliseconds: 300));
      case 'secure_chat.message_created':
        // Ochiq xona ekrani ham shu hodisani o'zi tinglaydi (xona socketi
        // uzilganda suhbatdosh xabari ekranga tushsin) — `ChatRoomController`.
        final msg = ev.message;
        final room = ev.room;
        if (msg == null && room == null) return;
        final r = applyRoomMessage(
          rooms: rooms,
          roomId: roomId,
          message: msg ?? const {},
          room: room,
          me: _me,
          openRoom: _openRoom,
          counted: _counted,
        );
        if (r == null) return;
        _set(r.rooms);
        if (r.unknownRoom) _scheduleReload(const Duration(milliseconds: 600));
        // Arxivdagi (ovozsiz bo'lmagan) chatga suhbatdosh yozdi — Telegram kabi arxivdan chiqadi.
        final m = dict(msg);
        final sender = str(
          pickDefined(m, const ['sender_user_id', 'sender_id', 'senderId']) ?? dict(m['sender'])['id'],
        );
        if (sender.isNotEmpty && sender != _me) ref.read(chatLocalProvider.notifier).unarchiveOnMessage(roomId);
    }
  }

  void _set(List<SecureRoom> rooms) {
    if (!ref.mounted || identical(rooms, state.value)) return;
    state = AsyncData(rooms);
  }

  void _scheduleReload(Duration delay) {
    _reloadTimer?.cancel();
    _reloadTimer = Timer(delay, () async {
      try {
        await refresh();
      } on ApiError {
        // Ro'yxat ekranda qoladi; keyingi hodisada yana urinadi.
      }
    });
  }

  void _publishBadge(List<SecureRoom> rooms) {
    if (!ref.mounted) return;
    // Ovozsiz chatlar umumiy songa qo'shilmaydi (Telegram kabi — ro'yxatda kulrang son).
    final local = ref.read(chatLocalProvider);
    final now = DateTime.now();
    ref
        .read(badgesProvider.notifier)
        .setChats(
          totalUnread([
            for (final r in rooms)
              if (!local.isMuted(r.id, now)) r,
          ]),
        );
  }
}
