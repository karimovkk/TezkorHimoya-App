import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import '../data/chat_repository.dart';
import '../data/models/chat_order_lock.dart';
import '../data/models/chat_order_signal.dart';

/// Buyurtma xonasi: buyurtma va xona id'si.
typedef ChatOrderRoom = ({String orderId, String roomId});

/// Buyurtma xonasining qulfi (Tezkor advokat xonasi uchun o'qilmaydi).
///
/// - Xona ochilganda o'qiladi; xato — null (unda xona 409 bilan yakunlanadi,
///   web ham shunday).
/// - Jonli (web `lock.ts`, `/ws/users/me`): buyurtma yakunlandi —
///   chat darhol faqat o'qish uchun va qo'ng'iroqsiz, shunday qoladi;
///   qabul qilindi yoki yangilandi — qulf [ChatOrderLockController.settle]
///   dan keyin qayta o'qiladi (o'qib bo'lmasa avvalgisi qoladi).
final chatOrderLockProvider = AsyncNotifierProvider.autoDispose
    .family<ChatOrderLockController, ChatOrderLock?, ChatOrderRoom>(ChatOrderLockController.new);

class ChatOrderLockController extends AsyncNotifier<ChatOrderLock?> {
  ChatOrderLockController(this.room);

  final ChatOrderRoom room;

  /// Hodisadan keyin backend buyurtmani yangilab ulgurishi uchun (web `lock.ts` kutishi).
  static const settle = Duration(milliseconds: 400);

  static const completedLock = ChatOrderLock(chatReadOnly: true, callsAllowed: false, callGate: CallGate.closed);

  // Yakun hodisasi kelgan: keyingi o'qishlar buni bekor qilmaydi.
  bool _completed = false;

  @override
  Future<ChatOrderLock?> build() async {
    final repo = ref.watch(chatRepositoryProvider);
    Timer? later;
    final sub = ref.watch(userSocketProvider).events.listen((e) {
      final signal = ChatOrderSignal.tryParse(e);
      if (signal == null || !signal.concerns(room.orderId, room.roomId)) return;
      if (signal.completed) {
        later?.cancel();
        _completed = true;
        state = const AsyncData(completedLock);
      } else if (!_completed) {
        later?.cancel();
        later = Timer(settle, ref.invalidateSelf);
      }
    });
    ref.onDispose(() {
      later?.cancel();
      unawaited(sub.cancel());
    });
    if (_completed) return completedLock;
    // Qayta o'qishda (hodisadan keyin) — hozirgi qulf.
    final previous = state.value;
    try {
      final lock = await repo.orderLock(room.orderId);
      return _completed ? completedLock : lock;
    } on ApiError {
      return _completed ? completedLock : previous;
    }
  }
}
