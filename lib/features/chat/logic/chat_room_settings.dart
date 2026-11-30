import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';

import '../data/chat_repository.dart';
import 'chat_room_info_provider.dart';
import 'chat_rooms_controller.dart';

/// Avtomatik o'chirish muddatlari, soat (web `TTL_OPTS`): o'chiq, 24 soat, 7 kun, 30 kun.
const chatAutoDeleteOptions = [0, 24, 168, 720];

/// Sarlavhadagi "⋮" oynasining holati: avtomatik o'chirish muddati va
/// backend rad etgan (403) amallar — ular ekrandan olinadi (web `refused`).
class ChatRoomSettings {
  const ChatRoomSettings({this.autoDeleteHours, this.ttlRefused = false, this.deleteRefused = false});

  /// Joriy muddat (soat); null — xona javobida yo'q (ekranda "O'chiq", web kabi).
  final int? autoDeleteHours;
  final bool ttlRefused;
  final bool deleteRefused;

  int get hours => autoDeleteHours ?? 0;

  /// Ikkala amal ham rad etilgan — "⋮" chizilmaydi.
  bool get menuHidden => ttlRefused && deleteRefused;
}

/// Amal natijasi: saqlandi, xato (qaytarildi), 403 — amal bu hisobga yopiq (band yashirildi).
enum ChatSettingResult { saved, failed, refused }

/// Xona sozlamalari (web `SecureChat.applyTtl` / `removeChat`):
/// - muddat darhol ko'rinadi (optimistik), saqlanmasa qaytadi; 403 — band yashiriladi;
/// - joriy qiymat xona javobidan (`auto_delete_hours`): ro'yxat qatorida bo'lmasa,
///   "⋮" ochilganda bir marta `GET /secure-chats/{id}` ([loadCurrent]);
/// - chatni o'chirish — `DELETE /secure-chats/{id}`; 403 — band yashiriladi.
final chatRoomSettingsProvider = NotifierProvider.autoDispose
    .family<ChatRoomSettingsController, ChatRoomSettings, String>(ChatRoomSettingsController.new);

class ChatRoomSettingsController extends Notifier<ChatRoomSettings> {
  ChatRoomSettingsController(this.roomId);

  final String roomId;

  /// Saqlangan (yoki saqlanayotgan) muddat — ro'yxat qatori yetib kelguncha.
  int? _override;
  bool _ttlRefused = false;
  bool _deleteRefused = false;
  bool _detailTried = false;
  int _seq = 0;

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  /// Xona javobidagi muddat (ro'yxat qatori yoki tafsilot).
  int? _row;

  @override
  ChatRoomSettings build() {
    _row = ref.watch(chatRoomInfoProvider(roomId).select((r) => r?.autoDeleteHours));
    return _snap();
  }

  ChatRoomSettings _snap() =>
      ChatRoomSettings(autoDeleteHours: _override ?? _row, ttlRefused: _ttlRefused, deleteRefused: _deleteRefused);

  /// Ro'yxat qatorida muddat bo'lmasa — xona tafsilotidan bir marta o'qiladi
  /// (3 soniyadan ko'p kutilmaydi; xato — "O'chiq" deb qoladi).
  Future<void> loadCurrent() async {
    if (state.autoDeleteHours != null || _detailTried) return;
    _detailTried = true;
    try {
      final room = await _repo.room(roomId).timeout(const Duration(seconds: 3));
      final hours = room?.autoDeleteHours;
      if (hours == null || !ref.mounted || _override != null) return;
      _override = hours;
      state = _snap();
    } catch (_) {
      // Tafsilot shart emas.
    }
  }

  /// Muddatni o'zgartiradi: darhol ko'rinadi, saqlanmasa qaytadi.
  Future<ChatSettingResult> setAutoDelete(int hours) async {
    final seq = ++_seq;
    final prev = state.autoDeleteHours;
    _override = hours;
    state = _snap();
    try {
      await _repo.setAutoDelete(roomId, hours);
      if (ref.mounted) ref.read(chatRoomsProvider.notifier).setAutoDelete(roomId, hours);
      return ChatSettingResult.saved;
    } catch (e) {
      final refused = e is ApiError && e.isForbidden;
      if (ref.mounted && seq == _seq) {
        _override = prev;
        if (refused) _ttlRefused = true;
        state = _snap();
      }
      return refused ? ChatSettingResult.refused : ChatSettingResult.failed;
    }
  }

  /// Chatni o'chiradi (arxivga). Ro'yxatdan olib tashlashni ekran o'zi qiladi
  /// (sahifa yopilgandan keyin — sarlavha "yo'q xona" holatiga o'tib qolmasin).
  Future<ChatSettingResult> deleteRoom() async {
    try {
      await _repo.deleteRoom(roomId);
      return ChatSettingResult.saved;
    } catch (e) {
      final refused = e is ApiError && e.isForbidden;
      if (refused && ref.mounted) {
        _deleteRefused = true;
        state = _snap();
      }
      return refused ? ChatSettingResult.refused : ChatSettingResult.failed;
    }
  }
}
