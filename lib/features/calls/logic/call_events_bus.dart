import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_room_socket.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';

/// Hodisa qaysi socketdan keldi.
enum CallEventSource {
  /// `/ws/users/me`.
  user,

  /// Qo'ng'iroq signal socketi (`/ws/secure-chats/{room}/calls/{call}`):
  /// boshqaruvchi kadrni butunligicha bersa ([CallEventsBus.addSignal]) —
  /// [CallEvent.payload] o'sha kadr, faqat turini bersa — bo'sh.
  signal,

  /// Xona socketi (`/ws/secure-chats/{room}`, qo'ng'iroq paytida).
  room,
}

/// Shu qo'ng'iroqqa tegishli `call.*` hodisasi.
@immutable
class CallEvent {
  const CallEvent({
    required this.name,
    required this.source,
    this.callId = '',
    this.roomId = '',
    this.payload = const {},
  });

  /// `call.paused`, `call.recording_requested` …
  final String name;
  final CallEventSource source;
  final String callId;
  final String roomId;

  /// Kadrning o'zi (`{event, room_id, call_id, call, ...}`; signal
  /// socketidan faqat turi berilgan bo'lsa — bo'sh).
  final Map<String, dynamic> payload;

  bool get hasPayload => payload.isNotEmpty;

  /// Holat darhol qayta o'qiladi (15 s kutilmaydi).
  bool get isImmediate => CallEventsBus.isImmediate(name);

  @override
  String toString() => 'CallEvent($name, ${source.name})';
}

/// Bitta qo'ng'iroqning `call.*` hodisalari — uch manbadan, takrorsiz:
/// - `/ws/users/me` (shu xona yoki shu `call_id`);
/// - signal socketi (qo'ng'iroq boshqaruvchisi [addSignal] bilan uzatadi —
///   kadr mazmuni bilan yoki faqat turi);
/// - xona socketi ([attach] dan [detach] gacha — qo'ng'iroq paytida).
///
/// Backend 2026-11-21 dan (MOBILE §7.2) pauza, davom, uzaytirish va yozib
/// olish (`call.recording_*`) hodisalari signal socketida va har qatnashchining
/// `/ws/users/me` socketida ham keladi: `{event, room_id, call_id, call, ...}`.
/// Xona socketi endi shart emas — uni ochish 2-to'lqinda qo'ng'iroq
/// boshqaruvchisidan olib tashlanadi ([attach] mos kelish uchun qoladi).
///
/// Boshqa qo'ng'iroqniki (`call_id` boshqa) tashlanadi. Bir xil hodisa
/// (nomi, `call_id` va mazmuni bir xil) [dedupeWindow] ichida ikkinchi
/// manbadan kelsa — tashlanadi (web: `CallRoom.tsx` "deduped against
/// SecureChat's copy"). Signal kadri mazmuni bilan berilsa, `/ws/users/me`
/// dagi nusxasi bilan ham bitta deb taniladi.
///
/// [isImmediate] hodisalar (pauza, davom, uzaytirish, yozib olish) holatni darhol yangilashi kerak — boshqaruvchi shunday qiladi.
class CallEventsBus {
  CallEventsBus({
    required this.roomId,
    required this.callId,
    Stream<Map<String, dynamic>>? user,
    this._rooms,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _userSub = user?.listen(_onUser, onError: (Object _) {});
  }

  final String roomId;
  final String callId;
  final CallRoomSockets? _rooms;
  final DateTime Function() _clock;

  /// Bir xil hodisa shuncha vaqt ichida qayta kelsa — takror.
  static const dedupeWindow = Duration(seconds: 2);

  static final _immediate = RegExp(r'^call\.(paused|resumed|extended|recording_)');

  /// Holatni darhol yangilaydigan hodisa.
  static bool isImmediate(String name) => _immediate.hasMatch(name);

  /// Kalitni tashkil etmaydigan "konvert" maydonlari.
  static const _envelope = {'event', 'type', 'room_id', 'call_id', 'ts', 'timestamp', 'sent_at', 'server_time'};

  final _out = StreamController<CallEvent>.broadcast();
  final _seen = <String, DateTime>{};
  StreamSubscription<Map<String, dynamic>>? _userSub;
  CallRoomSocket? _room;
  StreamSubscription<Map<String, dynamic>>? _roomSub;
  bool _disposed = false;

  Stream<CallEvent> get events => _out.stream;

  /// Xona socketi ochiqmi.
  bool get attached => _room != null;

  /// Xona socketini ochadi (qo'ng'iroq ulandi).
  void attach() {
    if (_disposed || _room != null || roomId.isEmpty) return;
    final socket = _rooms?.open(roomId);
    if (socket == null) return;
    _room = socket;
    _roomSub = socket.events.listen(_onRoom, onError: (Object _) {});
    socket.connect();
  }

  /// Xona socketi yopiladi (qo'ng'iroq tugadi).
  void detach() {
    final socket = _room;
    final sub = _roomSub;
    _room = null;
    _roomSub = null;
    if (sub != null) unawaited(sub.cancel());
    if (socket != null) unawaited(socket.dispose());
  }

  /// Signal socketidagi kadr (faqat `call.*` uzatiladi). [payload] — kadrning
  /// o'zi (`{event, room_id, call_id, call, ...}`); berilmasa — faqat turi.
  /// Kadrda boshqa qo'ng'iroq id'si bo'lsa — tashlanadi.
  void addSignal(String type, [Map<String, dynamic>? payload]) {
    final name = type.trim();
    if (!name.startsWith('call.')) return;
    final body = payload ?? const <String, dynamic>{};
    final id = body.isEmpty ? '' : RingRules.eventCallId(body);
    if (id.isNotEmpty && id != callId) return;
    _emit(CallEvent(name: name, source: CallEventSource.signal, callId: callId, roomId: roomId, payload: body));
  }

  void _onUser(Map<String, dynamic> e) {
    final name = str(e['event']).trim();
    if (!name.startsWith('call.')) return;
    final room = str(pick(e, const ['room_id']) ?? pick(dict(e['call']), const ['room_id'])).trim();
    final id = RingRules.eventCallId(e);
    if (room.isEmpty && id.isEmpty) return;
    if (room.isNotEmpty && room != roomId) return;
    if (id.isNotEmpty && id != callId) return;
    _emit(CallEvent(name: name, source: CallEventSource.user, callId: callId, roomId: roomId, payload: e));
  }

  void _onRoom(Map<String, dynamic> e) {
    final name = str(e['event']).trim();
    if (!name.startsWith('call.')) return;
    final id = RingRules.eventCallId(e);
    // Xonadagi boshqa qo'ng'iroq.
    if (id.isNotEmpty && id != callId) return;
    _emit(CallEvent(name: name, source: CallEventSource.room, callId: callId, roomId: roomId, payload: e));
  }

  void _emit(CallEvent e) {
    if (_disposed || _out.isClosed) return;
    final now = _clock();
    _seen.removeWhere((_, at) => now.difference(at) > dedupeWindow);
    final key = '${e.name}|${e.callId}|${_canon(_body(e.payload))}';
    if (_seen.containsKey(key)) return;
    _seen[key] = now;
    _out.add(e);
  }

  static Map<String, dynamic> _body(Map<String, dynamic> payload) => {
    for (final entry in payload.entries)
      if (!_envelope.contains(entry.key)) entry.key: entry.value,
  };

  /// Kalitlari tartiblangan JSON (bir xil mazmun — bir xil matn).
  static String _canon(Object? v) {
    if (v is Map) {
      final keys = v.keys.map((k) => '$k').toList()..sort();
      return '{${keys.map((k) => '${jsonEncode(k)}:${_canon(v[k])}').join(',')}}';
    }
    if (v is List) return '[${v.map(_canon).join(',')}]';
    if (v == null || v is num || v is bool || v is String) return jsonEncode(v);
    return jsonEncode('$v');
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    detach();
    await _userSub?.cancel();
    _userSub = null;
    await _out.close();
  }
}

/// Qo'ng'iroq hodisalari ([CallEventsBus.events]). Argument — o'sha
/// [CallSession] obyekti. Qo'ng'iroq boshqaruvchisi uni qo'ng'iroq davomida
/// tirik ushlaydi va signal kadrlarini uzatadi (xona socketini 1-to'lqinda
/// hali ochadi); modullar (masalan, ichki chat) shu hodisalarni
/// tinglaydi (boshqaruvchini yaratmaydi).
final callEventsProvider = Provider.autoDispose.family<CallEventsBus, CallSession>((ref, session) {
  final bus = CallEventsBus(
    roomId: session.roomId ?? '',
    callId: session.sessionId,
    user: ref.read(userSocketProvider).events,
    rooms: ref.read(callRoomSocketsProvider),
  );
  ref.onDispose(() => unawaited(bus.dispose()));
  return bus;
});
