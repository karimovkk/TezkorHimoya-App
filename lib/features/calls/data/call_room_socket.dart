import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

/// Qo'ng'iroq paytidagi xona socketi: `/ws/secure-chats/{room}?token=` — faqat
/// `call.*` kadrlari (xabarlar chatniki).
///
/// Avval `call.paused` va `call.resumed` faqat xona socketida kelardi.
/// Backend 2026-11-21 dan (MOBILE §7.2) pauza, uzaytirish va yozib olish
/// hodisalari qo'ng'iroq signal socketida va har
/// qatnashchining `/ws/users/me` socketida ham keladi — qo'ng'iroq ekraniga
/// xona socketi endi kerak emas. Uni ochish 2-to'lqinda qo'ng'iroq
/// boshqaruvchisidan olib tashlanadi; shundan keyin bu fayl o'chirilishi mumkin.
///
/// - Kadr: `{event: 'call.*', room_id?, call_id?, …}` — o'zicha uzatiladi.
/// - `{event: 'error', status_code: 401}` — token yangilanib qayta ulanadi.
/// - Har 25 s da `ping`, 10 s ichida kadr kelmasa — qayta ulanish (MOBILE §7.1).
/// - Qayta ulanish — eksponensial (chat xonasi socketi kabi). Token hech
///   qayerga yozilmaydi va log qilinmaydi.
abstract class CallRoomSocket {
  /// `call.*` kadrlari.
  Stream<Map<String, dynamic>> get events;

  void connect();

  Future<void> dispose();
}

/// Xona socketlarini yasaydi ([callRoomSocketsProvider]).
abstract class CallRoomSockets {
  /// [roomId] xonasi socketi; null — ochilmaydi (o'chiq).
  CallRoomSocket? open(String roomId);
}

/// Haqiqiy socket ([WsClient] orqali).
class LiveCallRoomSocket implements CallRoomSocket {
  /// [connector] — testlar uchun soxta kanal (standart — haqiqiy WebSocket).
  LiveCallRoomSocket(this._api, this.roomId, {WsConnector? connector}) {
    _ws = WsClient(_url, backoff: WsBackoff.exponential, pingInterval: WsClient.keepAliveEvery, connector: connector);
    _frames = _ws.events.listen((m) => unawaited(_onFrame(m)));
  }

  final ApiClient _api;
  final String roomId;
  late final WsClient _ws;
  late final StreamSubscription<Map<String, dynamic>> _frames;
  final _events = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  void connect() => unawaited(_ws.connect());

  Future<Uri?> _url() async {
    var token = await _api.tokens.readAccess();
    if (token == null) return null;
    final exp = ApiClient.tokenExpiry(token);
    if (exp != null && exp.isBefore(DateTime.now().toUtc().add(const Duration(seconds: 30)))) {
      token = await _api.refreshAccessToken(token) ?? token;
    }
    return Uri.parse('${Env.wsBase}/ws/secure-chats/${Uri.encodeComponent(roomId)}')
        .replace(queryParameters: {'token': token});
  }

  Future<void> _onFrame(Map<String, dynamic> m) async {
    final name = str(pick(m, const ['event', 'type'])).trim();
    if (name == 'error') {
      if (intOf(m['status_code']) != 401) return;
      final token = await _api.tokens.readAccess();
      if (token == null) return;
      if (await _api.refreshAccessToken(token) != null) await _ws.reconnectNow();
      return;
    }
    if (!name.startsWith('call.') || _events.isClosed) return;
    _events.add({...m, 'event': name});
  }

  @override
  Future<void> dispose() async {
    await _frames.cancel();
    await _ws.dispose();
    await _events.close();
  }
}

class _LiveRoomSockets implements CallRoomSockets {
  _LiveRoomSockets(this._api);

  /// null — o'chiq (testlar).
  final ApiClient Function()? _api;

  @override
  CallRoomSocket? open(String roomId) {
    final api = _api;
    return api != null && roomId.isNotEmpty ? LiveCallRoomSocket(api(), roomId) : null;
  }
}

/// Qo'ng'iroq xonasi socketlari. Widget testlarida (`FLUTTER_TEST`) socket
/// ochilmaydi — testlar soxtasini beradi. HTTP mijozi faqat socket ochilganda
/// olinadi.
final callRoomSocketsProvider = Provider<CallRoomSockets>((ref) {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return _LiveRoomSockets(null);
  return _LiveRoomSockets(() => ref.read(apiClientProvider));
});
