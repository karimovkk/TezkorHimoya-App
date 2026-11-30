import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'json_read.dart';

/// Qayta ulanish strategiyasi.
enum WsBackoff {
  /// `/ws/users/me`: 1s, 2s, 5s, 10s, keyin har safar 30s (+0–0.5s).
  ladder,

  /// Chat va qo'ng'iroq socketlari: 2^n soniya (30s gacha), "equal jitter".
  exponential,
}

enum WsStatus { idle, connecting, open, closed }

/// WebSocket kanalini ochuvchi (standart — [WebSocketChannel.connect];
/// testlarda soxta kanal beriladi).
typedef WsConnector = WebSocketChannel Function(Uri uri);

/// WebSocket mijozi: avtomatik qayta ulanish, ping, JSON hodisalar.
///
/// Qoidalar:
/// - Token URL query'da (`?token=`); har ulanishda [urlBuilder] yangi URL beradi.
/// - Qayta ulanganda [reconnected] keladi — o'tkazib yuborilganini REST orqali
///   qayta yuklang. [close] dan keyingi birinchi ulanish (masalan qayta kirish)
///   "qayta" hisoblanmaydi.
/// - Bir hodisa ikki marta kelishi mumkin: entity `id` bo'yicha takrorni tashlang.
/// - Ulanish [connectTimeout] ichida ochilmasa — tashlanadi va qayta urinadi.
/// - Tiriklik (backend 2026-11-21, MOBILE §7.1): har [pingInterval] da
///   `{"event":"ping"}` yuboriladi (hamma socket — `/ws/users/me`, chat
///   xonasi, qo'ng'iroq signali — [keepAliveEvery] = 25 s). Server `pong`
///   qaytarishi bir marta ko'rilgach, har ping'dan keyin [pongTimeout] (10 s)
///   ichida hech qanday kadr kelmasa ulanish "yarim uzilgan" deb uziladi va
///   darhol qayta ulanadi: mobil tarmoqda NAT yoki radio jim uzilganda TCP
///   xatosi daqiqalab kelmaydi, shu orada hodisalar yo'qoladi. [staleAfter]
///   (oxirgi kadrdan 60 s) — ikkilamchi qo'riqchi. Server `pong` qaytarmasa
///   ikkalasi ham ishlamaydi (har daqiqada qayta ulanib, REST'ni ko'mib
///   yubormaslik uchun).
/// - Server ulanishni 1008 (siyosat buzilishi: token yo'q yoki qatnashchi
///   emas) bilan yopsa — avtomatik qayta ulanmaydi (rad etilgan so'rov aylanib
///   qolmasin). Token yangilangach [reconnectNow] odatdagidek ishlaydi.
class WsClient {
  WsClient(
    this.urlBuilder, {
    this.backoff = WsBackoff.exponential,
    this.pingInterval,
    Duration? pongTimeout,
    this.connectTimeout = defaultConnectTimeout,
    WsConnector? connector,
  }) : pongTimeout = pongTimeout ?? (pingInterval == null ? null : defaultPongTimeout),
       _connector = connector ?? WebSocketChannel.connect;

  /// Har ulanishda yangi URL (yangi token bilan). null — hozircha ulanmaymiz.
  final Future<Uri?> Function() urlBuilder;
  final WsBackoff backoff;

  /// `{"event":"ping"}` yuborish oralig'i (javob `pong` hodisa sifatida
  /// berilmaydi, lekin ulanish tirikligini bildiradi).
  final Duration? pingInterval;

  /// Har ping'dan keyin shu vaqtda hech qanday kadr kelmasa — qayta ulanish
  /// (faqat server `pong` qaytarishi ko'rilgan bo'lsa). Ping bor bo'lsa
  /// standarti [defaultPongTimeout]; ping yo'q — null.
  final Duration? pongTimeout;

  /// Ulanish (TCP + TLS + WebSocket qo'l berishi) shu vaqtda ochilmasa — tashlanadi.
  final Duration connectTimeout;
  final WsConnector _connector;

  static const defaultConnectTimeout = Duration(seconds: 12);

  /// Backend tavsiyasi (MOBILE §7.1): har 25 s da ping.
  static const keepAliveEvery = Duration(seconds: 25);

  /// Backend tavsiyasi (MOBILE §7.1): 10 s ichida pong kelmasa — qayta ulanish.
  static const defaultPongTimeout = Duration(seconds: 10);

  /// Siyosat buzilishi (RFC 6455): server rad etdi — avtomatik qayta ulanilmaydi.
  static const policyViolation = 1008;

  /// [checkAlive]: ping'ga shu vaqtda hech qanday kadr kelmasa — qayta ulanish.
  static const aliveTimeout = Duration(seconds: 5);

  /// Oxirgi kadrdan keyin shuncha jimlik — ulanish o'lik (2 × ping + 10 s;
  /// 25 s ping uchun 60 s). Ping o'chiq bo'lsa null (qo'riqchi yo'q).
  Duration? get staleAfter {
    final every = pingInterval;
    return every == null ? null : every * 2 + const Duration(seconds: 10);
  }

  final _events = StreamController<Map<String, dynamic>>.broadcast();
  final _reconnected = StreamController<void>.broadcast();
  final _statusCtrl = StreamController<WsStatus>.broadcast();

  Stream<Map<String, dynamic>> get events => _events.stream;
  Stream<void> get reconnected => _reconnected.stream;
  Stream<WsStatus> get statusChanges => _statusCtrl.stream;

  WsStatus _status = WsStatus.idle;
  WsStatus get status => _status;
  bool get isOpen => _status == WsStatus.open;

  /// Server oxirgi ulanishni qaysi kod bilan yopdi (null — noma'lum, ulanish
  /// ochiq yoki [close] bilan o'zimiz yopdik).
  int? get lastCloseCode => _lastCloseCode;

  WebSocketChannel? _ch;

  /// Ochilayotgan (hali `ready` bo'lmagan) kanal — bekor qilinsa darhol yopiladi.
  WebSocketChannel? _pending;
  StreamSubscription<dynamic>? _sub;
  Timer? _retry;
  Timer? _ping;

  /// Oxirgi kadrdan beri [staleAfter] o'tdi — ulanish o'lik.
  Timer? _watchdog;

  /// Ping'ga ([checkAlive] yoki davriy) javob kutilmoqda.
  Timer? _probe;

  /// Oxirgi yopilishdagi kod (masalan 1008); null — hali yopilmagan yoki kodsiz.
  int? _lastCloseCode;
  int _attempt = 0;

  /// Ulanish (yoki ulanish urinishi) raqami: yangi urinishda va bekor qilinganda
  /// oshadi — eski urinish va taymerlar o'zini tanib, hech narsaga tegmaydi.
  int _gen = 0;
  bool _stopped = true;
  bool _connecting = false;
  bool _everConnected = false;

  /// Server ping'ga `pong` qaytarishi ko'rilgan — qo'riqchi ishonchli.
  bool _pongSeen = false;

  /// Yurak urishi to'xtatilgan (ilova fonda — MD 2026-11-26 §9): ping ham, jimlik qo'riqchisi ham yo'q,
  /// ulanish ochiq qoladi.
  bool _quiet = false;
  bool get quiet => _quiet;

  /// [on] false — davriy ping va qo'riqchi to'xtaydi (server 45 s da "onlayn"ni o'chiradi); true —
  /// darhol ping va odatdagi ritm.
  void setHeartbeat(bool on) {
    if (on == !_quiet) return;
    _quiet = !on;
    if (_quiet) {
      _stopPing();
      _stopWatch();
      return;
    }
    if (!isOpen) return;
    _startPing();
    _armWatchdog();
    _pingNow();
  }

  bool _disposed = false;
  final _rnd = Random();

  /// Ulanadi (allaqachon ulangan yoki ulanayotgan bo'lsa hech narsa qilmaydi).
  Future<void> connect() async {
    if (_disposed) return;
    _stopped = false;
    if (_connecting || isOpen) return;
    _connecting = true;
    final gen = ++_gen;
    _setStatus(WsStatus.connecting);
    WebSocketChannel? ch;
    try {
      final uri = await urlBuilder();
      // Shu orada reconnectNow/close bu urinishni bekor qilgan.
      if (gen != _gen) return;
      if (uri == null || _stopped) {
        _connecting = false;
        _setStatus(WsStatus.closed);
        return;
      }
      ch = _connector(uri);
      _pending = ch;
      await ch.ready.timeout(connectTimeout);
      if (identical(_pending, ch)) _pending = null;
      if (gen != _gen || _stopped || _disposed) {
        _closeQuietly(ch);
        if (gen == _gen) {
          _connecting = false;
          _setStatus(WsStatus.closed);
        }
        return;
      }
      _ch = ch;
      _connecting = false;
      _attempt = 0;
      _lastCloseCode = null;
      _setStatus(WsStatus.open);
      _sub = ch.stream.listen(
        _onData,
        onDone: () => _onClosed(gen),
        onError: (_) => _onClosed(gen),
        cancelOnError: true,
      );
      _startPing();
      _armWatchdog();
      if (_everConnected && !_reconnected.isClosed) _reconnected.add(null);
      _everConnected = true;
    } catch (_) {
      if (ch != null) {
        if (identical(_pending, ch)) _pending = null;
        _closeQuietly(ch);
      }
      if (gen != _gen) return;
      _connecting = false;
      _setStatus(WsStatus.closed);
      _scheduleReconnect();
    }
  }

  /// Darhol qayta ulanish: ilova qayta ochilganda, internet qaytganda yoki
  /// token yangilanganda. Ochilayotgan (qotib qolgan bo'lishi mumkin) urinish
  /// bekor qilinib, yangisi boshlanadi.
  Future<void> reconnectNow() async {
    if (_disposed) return;
    _retry?.cancel();
    _attempt = 0;
    _abortPending();
    _drop();
    await connect();
  }

  /// Tarmoq almashdi (Wi-Fi ↔ mobil) yoki qaytdi: ishlab turgan socket darhol
  /// qayta ulanadi ([reconnectNow]). [close] qilingan socketga tegmaydi.
  Future<void> reconnectIfActive() async {
    if (_disposed || _stopped) return;
    await reconnectNow();
  }

  /// Tezkor tiriklik tekshiruvi (ilova fondan qaytganda): ping yuboriladi,
  /// [timeout] ichida hech qanday kadr kelmasa — qayta ulanadi. Socket ochiq
  /// emas, ping o'chiq yoki server hali `pong` qaytarmagan bo'lsa — hech narsa.
  void checkAlive({Duration timeout = aliveTimeout}) {
    if (_disposed || _stopped || !isOpen || pingInterval == null || !_pongSeen) return;
    if (_probe != null) return;
    final gen = _gen;
    if (!send({'event': 'ping'})) return;
    _probe = Timer(timeout, () {
      _probe = null;
      _stale(gen);
    });
  }

  /// Xabar yuboradi. Socket ochiq bo'lmasa false (REST zaxira yo'liga o'ting).
  bool send(Map<String, dynamic> message) {
    final ch = _ch;
    if (ch == null || !isOpen) return false;
    try {
      ch.sink.add(jsonEncode(message));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// To'xtatadi (qayta ulanmaydi). Keyin yana [connect] qilish mumkin — u
  /// birinchi ulanish hisoblanadi ([reconnected] kelmaydi).
  Future<void> close() async {
    _stopped = true;
    _everConnected = false;
    _lastCloseCode = null;
    _retry?.cancel();
    _abortPending();
    _drop();
    _setStatus(WsStatus.closed);
  }

  Future<void> dispose() async {
    _disposed = true;
    await close();
    await _events.close();
    await _reconnected.close();
    await _statusCtrl.close();
  }

  void _onData(dynamic raw) {
    Map<String, dynamic>? map;
    if (raw is String) {
      try {
        final m = jsonDecode(raw);
        if (m is Map) map = dict(m);
      } catch (_) {
        // JSON bo'lmagan xabar — e'tiborsiz (lekin ulanish tirik).
      }
    }
    final pong = map != null && map['event'] == 'pong';
    if (pong) _pongSeen = true;
    // Har qanday kadr (pong ham) — ulanish tirik.
    _probe?.cancel();
    _probe = null;
    _armWatchdog();
    if (map == null || pong) return;
    if (!_events.isClosed) _events.add(map);
  }

  void _onClosed(int gen) {
    if (gen != _gen) return;
    _lastCloseCode = _closeCodeOf(_ch);
    _stopPing();
    _stopWatch();
    _sub?.cancel().ignore();
    _sub = null;
    _ch = null;
    // 1008 — server rad etdi (token yoki ruxsat): o'zi qayta ulanmaydi.
    // [reconnectNow] (token yangilangach) baribir ulaydi.
    if (_lastCloseCode == policyViolation) _stopped = true;
    _setStatus(WsStatus.closed);
    if (!_stopped) _scheduleReconnect();
  }

  /// Ochilayotgan urinishni bekor qiladi: u tugaganda o'z kanalini yopadi va
  /// holatga tegmaydi.
  void _abortPending() {
    if (!_connecting) return;
    _gen++;
    _connecting = false;
    final pending = _pending;
    _pending = null;
    if (pending != null) _closeQuietly(pending);
  }

  /// Joriy kanalni tashlaydi. Kutilmaydi: tinglash `cancel()` chaqirilishi bilan
  /// to'xtaydi, o'lik ulanishni yopish esa yangi ulanishni ushlab turmasin.
  void _drop() {
    _stopPing();
    _stopWatch();
    final sub = _sub;
    final ch = _ch;
    _sub = null;
    _ch = null;
    // Kanal yo'q — holat ham "yopiq". Aks holda reconnectNow() dagi connect()
    // isOpen ni ko'rib qaytib ketadi va socket o'lik holda "ochiq" qoladi.
    if (_status == WsStatus.open) _setStatus(WsStatus.closed);
    sub?.cancel().ignore();
    if (ch != null) _closeQuietly(ch);
  }

  /// Javob yo'q (yarim uzilgan ulanish) — uzib, darhol qayta ulanamiz.
  void _stale(int gen) {
    if (gen != _gen || !isOpen || _stopped || _disposed) return;
    unawaited(reconnectNow());
  }

  void _scheduleReconnect() {
    if (_stopped || _disposed || (_retry?.isActive ?? false)) return;
    final delay = _delay(_attempt++);
    _retry = Timer(delay, connect);
  }

  Duration _delay(int attempt) {
    switch (backoff) {
      case WsBackoff.ladder:
        const ladder = [1, 2, 5, 10, 30];
        final sec = ladder[min(attempt, ladder.length - 1)];
        return Duration(milliseconds: sec * 1000 + _rnd.nextInt(500));
      case WsBackoff.exponential:
        final exp = min(30000, 1000 * pow(2, min(attempt, 16)).toInt());
        return Duration(milliseconds: (exp / 2 + _rnd.nextDouble() * exp / 2).round());
    }
  }

  void _startPing() {
    _stopPing();
    final every = pingInterval;
    if (every == null || _quiet) return;
    _ping = Timer.periodic(every, (_) => _pingNow());
  }

  /// Davriy ping: [pongTimeout] ichida kadr kelmasa — qayta ulanish (server
  /// `pong` qaytarishi ko'rilgan bo'lsa; [checkAlive] tekshiruvi ketayotgan
  /// bo'lsa — o'sha kutadi).
  void _pingNow() {
    if (!send({'event': 'ping'})) return;
    final wait = pongTimeout;
    if (wait == null || !_pongSeen || _probe != null) return;
    final gen = _gen;
    _probe = Timer(wait, () {
      _probe = null;
      _stale(gen);
    });
  }

  void _stopPing() {
    _ping?.cancel();
    _ping = null;
  }

  /// Qo'riqchini qaytadan boshlaydi: oxirgi kadrdan [staleAfter] keyin ulanish
  /// o'lik deb uziladi (har kadr uni yangilaydi).
  void _armWatchdog() {
    _watchdog?.cancel();
    _watchdog = null;
    final after = staleAfter;
    if (after == null || !_pongSeen || !isOpen || _quiet) return;
    final gen = _gen;
    _watchdog = Timer(after, () {
      _watchdog = null;
      _stale(gen);
    });
  }

  void _stopWatch() {
    _watchdog?.cancel();
    _watchdog = null;
    _probe?.cancel();
    _probe = null;
  }

  /// Yopilish kodi (kanal bermasa yoki o'qib bo'lmasa — null).
  static int? _closeCodeOf(WebSocketChannel? ch) {
    try {
      return ch?.closeCode;
    } catch (_) {
      return null;
    }
  }

  static void _closeQuietly(WebSocketChannel ch) {
    try {
      ch.sink.close().ignore();
    } catch (_) {}
  }

  void _setStatus(WsStatus s) {
    if (_status == s) return;
    _status = s;
    if (!_statusCtrl.isClosed) _statusCtrl.add(s);
  }
}
