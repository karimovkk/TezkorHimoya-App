import 'dart:async';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';

/// Qo'ng'iroq signal socketi: `/ws/secure-chats/{room}/calls/{call}?token=`.
///
/// Web: `callSocketUrl` (`lib/services/backend.ts`) va `CallRoom.tsx`:
/// - LiveKit xonasiga ulangach (va har qayta ulanishda) `call.join`;
/// - tugatishda `call.end` (chaqiruvchi) yoki `call.leave`;
/// - kadrlar `type` yoki `event` maydoni bilan keladi; `error` 401 — token
///   yangilanib qayta ulanadi; `*auto_ended*` / `call.end` — qo'ng'iroq tugadi.
/// - Qayta ulanish eksponensial.
///
/// Backend 2026-11-21 (MOBILE §7.1, §7.2):
/// - socket token bilan ochiladi (xona socketi bilan bir xil). Token yo'q
///   yoki men qatnashchi emasman — server `{"event":"error","status_code":403}`
///   yuboradi va 1008 bilan yopadi ([WsClient] 1008 dan keyin o'zi qayta
///   ulanmaydi). Birinchi 403 da token bir marta yangilanadi va qayta
///   ulaniladi; ikkinchisida socket butunlay yopiladi va `call.join` /
///   `call.leave` yuborilmaydi. Hodisalar baribir `/ws/users/me` orqali keladi.
/// - har 25 s da `ping`, 10 s ichida kadr kelmasa — qayta ulanish;
/// - pauza, uzaytirish va yozib olish hodisalari endi shu
///   socketda ham keladi (`{event, room_id, call_id, call, ...}`).
class CallSignalSocket {
  /// [connector] — testlar uchun soxta kanal (standart — haqiqiy WebSocket).
  CallSignalSocket(this._api, {required this.roomId, required this.callId, WsConnector? connector}) {
    _ws = WsClient(_url, backoff: WsBackoff.exponential, pingInterval: WsClient.keepAliveEvery, connector: connector);
    _frames = _ws.events.listen((m) => unawaited(_onFrame(m)));
    _status = _ws.statusChanges.listen((s) {
      if (s == WsStatus.open && joined && !_forbidden) send('call.join');
    });
  }

  final ApiClient _api;
  final String roomId;
  final String callId;
  late final WsClient _ws;
  late final StreamSubscription<Map<String, dynamic>> _frames;
  late final StreamSubscription<WsStatus> _status;
  final _types = StreamController<String>.broadcast();
  final _payloads = StreamController<Map<String, dynamic>>.broadcast();

  /// 403: token bir marta yangilandi (shu ulanishlar zanjirida).
  bool _authRetried = false;

  /// Ikkinchi 403: socket yopildi, hech narsa yuborilmaydi.
  bool _forbidden = false;

  /// LiveKit xonasiga ulandik: socket qayta ochilganda `call.join` yuboriladi.
  bool joined = false;

  /// Kiruvchi kadr turlari.
  Stream<String> get types => _types.stream;

  /// Har xatosiz kadr butunligicha: `{...kadr, 'event': turi}` (yozib olish
  /// hodisalari mazmuni bilan kerak — [types] faqat turini beradi).
  Stream<Map<String, dynamic>> get frames => _payloads.stream;

  void connect() {
    if (_forbidden) return;
    unawaited(_ws.connect());
  }

  /// `{event, payload: {}}`. Socket ochiq bo'lmasa (yoki server rad etgan
  /// bo'lsa) false.
  bool send(String event) => !_forbidden && _ws.send({'event': event, 'payload': <String, dynamic>{}});

  Future<Uri?> _url() async {
    var token = await _api.tokens.readAccess();
    if (token == null) return null;
    final exp = ApiClient.tokenExpiry(token);
    if (exp != null && exp.isBefore(DateTime.now().toUtc().add(const Duration(seconds: 30)))) {
      token = await _api.refreshAccessToken(token) ?? token;
    }
    final path = '/ws/secure-chats/${Uri.encodeComponent(roomId)}/calls/${Uri.encodeComponent(callId)}';
    return Uri.parse('${Env.wsBase}$path').replace(queryParameters: {'token': token});
  }

  Future<void> _onFrame(Map<String, dynamic> m) async {
    final type = str(pick(m, const ['type', 'event'])).trim();
    if (type == 'error') {
      final code = intOf(m['status_code']);
      if (code == 401) {
        final token = await _api.tokens.readAccess();
        if (token == null) return;
        final fresh = await _api.refreshAccessToken(token);
        if (fresh != null) await _ws.reconnectNow();
      } else if (code == 403) {
        await _onForbidden();
      }
      return;
    }
    if (type.isEmpty) return;
    // Server bizni qabul qildi: keyingi 403 yana bir marta tokenni yangilashga arziydi.
    _authRetried = false;
    if (!_types.isClosed) _types.add(type);
    if (!_payloads.isClosed) _payloads.add({...m, 'event': type});
  }

  /// 403 (token yo'q yoki eskirgan, yoki men qatnashchi emasman): birinchisida
  /// token yangilanib bir marta qayta ulaniladi, ikkinchisida — socket yopiladi.
  Future<void> _onForbidden() async {
    if (_forbidden) return;
    if (_authRetried) {
      _forbidden = true;
      await _ws.close();
      return;
    }
    _authRetried = true;
    final token = await _api.tokens.readAccess();
    if (token == null || _forbidden) return;
    await _api.refreshAccessToken(token);
    if (!_forbidden) await _ws.reconnectNow();
  }

  Future<void> dispose() async {
    await _frames.cancel();
    await _status.cancel();
    await _ws.dispose();
    await _types.close();
    await _payloads.close();
  }
}
