import 'dart:async';
import 'dart:io' show Platform;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';
import '../network/api_client.dart';
import '../network/json_read.dart';
import '../network/ws_client.dart';
import '../providers.dart';
import '../session/session_controller.dart';

/// Kirgandan keyin bitta ulanish: `/ws/users/me?token=<access_token>`.
///
/// Hodisalar `{"event": "...", ...}` ko'rinishida keladi: bildirishnomalar
/// (`notification.created`, o'qilmaganlar soni), chat ro'yxati
/// (`secure_chat.message_created`, `secure_chat.read`,
/// `secure_chat.read_only`), qo'ng'iroqlar (`call.incoming`, `call.invited`,
/// `call.*`), hujjat/so'rov holatlari.
///
/// - Har 20 soniyada `{"event":"ping"}` yuboriladi (javob — `pong`; MD 2026-11-26 §9 — onlayn holat
///   45 s da eskiradi, fonda [setForeground] bilan to'xtaydi). Ping'dan
///   keyin 10 soniyada hech qanday kadr kelmasa ulanish yarim uzilgan deb
///   qayta ochiladi ([WsClient.pongTimeout]); 60 soniya jimlik — ikkilamchi
///   tekshiruv ([WsClient.staleAfter]). Backend 2026-11-21 tavsiyasi (MOBILE §7.1).
/// - Qo'ng'iroq holati hodisalari (`call.paused`, `call.extended`,
///   `call.recording_*`) ham shu yerda keladi
///   (MOBILE §7.2) — qo'ng'iroq ekrani ularni `CallEventsBus` dan oladi.
/// - Tarmoq almashsa (Wi-Fi ↔ mobil) yoki internet qaytsa — [networkSettle]
///   dan keyin darhol qayta ulanadi (zinapoya 30 s gacha kutmasin).
/// - Ilova fondan qaytganda tezkor tekshiruv: ping → 5 s ichida kadr kelmasa
///   qayta ulanadi (uzoq fon — `app.dart` o'zi qayta ulaydi).
/// - Qayta ulanganda [reconnected] keladi: ro'yxat va hisoblagichlarni REST
///   orqali yangilang.
/// - Bir hodisa ikki marta kelishi mumkin: entity `id` bo'yicha takrorni tashlang
///   (`message.id`, `notification.id`).
class UserSocket {
  /// [network] — tarmoq holati oqimi ([networkChangesProvider]), [resumes] —
  /// ilova fondan qaytishlari ([appResumesProvider]); berilmasa kuzatilmaydi.
  /// [client] — testlar uchun tayyor [WsClient] (aks holda `/ws/users/me`).
  UserSocket(this._api, {Stream<List<ConnectivityResult>>? network, Stream<void>? resumes, WsClient? client}) {
    _ws = client ?? WsClient(_url, backoff: WsBackoff.ladder, pingInterval: pingEvery);
    _errors = _ws.events.listen(_onFrame);
    _closes = _ws.statusChanges.listen(_onStatus);
    _network = network?.listen(_onNetwork, onError: (Object _) {});
    _resumes = resumes?.listen((_) => _ws.checkAlive(), onError: (Object _) {});
  }

  /// MD 2026-11-26 §9: onlayn holat uchun 20 s (server ulanishni 45 s yangilanmasa eskirgan deydi).
  static const pingEvery = Duration(seconds: 20);

  /// Tarmoq o'zgarishlari tinchigandan keyin shuncha kutib qayta ulanadi
  /// (almashuv paytida bir necha hodisa ketma-ket keladi).
  static const networkSettle = Duration(seconds: 1);

  final ApiClient _api;
  late final WsClient _ws;
  late final StreamSubscription<Map<String, dynamic>> _errors;
  late final StreamSubscription<WsStatus> _closes;

  /// 1008 dan keyin token bir marta yangilanib qayta ulandi (hodisa kelsa — qaytadan mumkin).
  bool _policyRetried = false;
  StreamSubscription<List<ConnectivityResult>>? _network;
  StreamSubscription<void>? _resumes;

  /// Oxirgi ma'lum tarmoq turlari (null — hali hodisa kelmagan).
  Set<ConnectivityResult>? _net;
  Timer? _netSettle;

  /// Barcha hodisalar (`event` maydoni matn bo'lmagan kadrlar tashlanadi).
  Stream<Map<String, dynamic>> get events => _ws.events.where((m) => m['event'] is String);

  /// Nomi [prefix] bilan boshlanadigan hodisalar (masalan `secure_chat.`, `call.`).
  Stream<Map<String, dynamic>> on(String prefix) => events.where((m) => (m['event'] as String).startsWith(prefix));

  Stream<void> get reconnected => _ws.reconnected;
  Stream<WsStatus> get statusChanges => _ws.statusChanges;
  bool get isOpen => _ws.isOpen;

  void start() => unawaited(_ws.connect());

  /// Ilova old fonda — yurak urishi bor; fonda — yo'q (suhbatdoshlarda "onlayn" qolib ketmasin).
  void setForeground(bool foreground) => _ws.setHeartbeat(foreground);
  void stop() => unawaited(_ws.close());

  /// Ilova qayta ochilganda yoki token yangilanganda.
  Future<void> reconnectNow() => _ws.reconnectNow();

  Future<Uri?> _url() async {
    var token = await _api.tokens.readAccess();
    if (token == null) return null;
    // Muddati tugayotgan tokenni ulanishdan oldin yangilaymiz.
    final exp = ApiClient.tokenExpiry(token);
    if (exp != null && exp.isBefore(DateTime.now().toUtc().add(const Duration(seconds: 30)))) {
      token = await _api.refreshAccessToken(token) ?? token;
    }
    return Uri.parse('${Env.wsBase}/ws/users/me').replace(queryParameters: {'token': token});
  }

  void _onFrame(Map<String, dynamic> frame) {
    if (frame['event'] == 'error') {
      unawaited(_onError(frame));
      return;
    }
    // Server bizni qabul qildi — keyingi 1008 yana bir marta tokenni yangilashga arziydi.
    _policyRetried = false;
  }

  /// Server 1008 bilan yopdi ([WsClient] o'zi qayta ulanmaydi): token bir
  /// marta yangilanib qayta ulaniladi; yana 1008 bo'lsa — to'xtaydi (ilova
  /// qayta ochilganda yoki qayta kirganda yana ulanadi).
  void _onStatus(WsStatus s) {
    if (s != WsStatus.closed || _ws.lastCloseCode != WsClient.policyViolation || _policyRetried) return;
    _policyRetried = true;
    unawaited(_refreshAndReconnect());
  }

  Future<void> _refreshAndReconnect() async {
    final token = await _api.tokens.readAccess();
    if (token == null) return;
    await _api.refreshAccessToken(token);
    await _ws.reconnectNow();
  }

  Future<void> _onError(Map<String, dynamic> frame) async {
    if (intOf(frame['status_code']) != 401) return;
    final token = await _api.tokens.readAccess();
    if (token == null) return;
    final fresh = await _api.refreshAccessToken(token);
    if (fresh != null) await _ws.reconnectNow();
  }

  /// Birinchi hodisa — boshlang'ich holat (tinglash boshlanganda platforma joriy
  /// holatni yuboradi). Keyin turlar to'plami o'zgarsa va internet bor bo'lsa —
  /// [networkSettle] dan keyin bir marta qayta ulanish. Internet yo'qolsa —
  /// kutiladi (qaytganda ulanadi; o'lik ulanishni qo'riqchi ham topadi).
  void _onNetwork(List<ConnectivityResult> results) {
    final next = results.toSet();
    final prev = _net;
    _net = next;
    if (prev == null || setEquals(prev, next)) return;
    _netSettle?.cancel();
    _netSettle = null;
    if (next.every((r) => r == ConnectivityResult.none)) return;
    _netSettle = Timer(networkSettle, () {
      _netSettle = null;
      unawaited(_ws.reconnectIfActive());
    });
  }

  Future<void> dispose() async {
    _netSettle?.cancel();
    _netSettle = null;
    // Kutilmaydi: tinglash `cancel()` chaqirilishi bilan to'xtaydi; socket
    // taymerlari [WsClient.dispose] ning sinxron qismida darhol to'xtaydi.
    _network?.cancel().ignore();
    _resumes?.cancel().ignore();
    _errors.cancel().ignore();
    _closes.cancel().ignore();
    await _ws.dispose();
  }
}

/// Socket kuzatuvchilari (tarmoq holati, ilova fondan qaytishi) yoqilganmi.
/// Widget testlarida (`FLUTTER_TEST`) o'chiq — platforma kanali yo'q.
final socketWatchEnabledProvider = Provider<bool>((ref) => !Platform.environment.containsKey('FLUTTER_TEST'));

/// Qurilma tarmog'i holati (connectivity_plus: `wifi`, `mobile`, `none`…).
/// O'chiq bo'lsa ([socketWatchEnabledProvider]) — bo'sh oqim.
final networkChangesProvider = Provider<Stream<List<ConnectivityResult>>>((ref) {
  if (!ref.watch(socketWatchEnabledProvider)) return const Stream.empty();
  return Connectivity().onConnectivityChanged;
});

/// Ilova fondan (ekrandan yashiringan holatdan) qaytdi. Bildirishnomalar
/// pardasi yoki tizim oynasi (faqat `inactive`) hisobga olinmaydi.
/// O'chiq bo'lsa ([socketWatchEnabledProvider]) — bo'sh oqim.
final appResumesProvider = Provider<Stream<void>>((ref) {
  if (!ref.watch(socketWatchEnabledProvider)) return const Stream.empty();
  final out = StreamController<void>.broadcast();
  var hidden = false;
  final life = AppLifecycleListener(
    onHide: () => hidden = true,
    onResume: () {
      if (!hidden) return;
      hidden = false;
      if (!out.isClosed) out.add(null);
    },
  );
  ref.onDispose(() {
    life.dispose();
    unawaited(out.close());
  });
  return out.stream;
});

/// Yagona user socket. Kirganda ulanadi, chiqqanda yopiladi.
/// `App` vidjeti uni `ref.watch` qilib tirik ushlab turadi.
final userSocketProvider = Provider<UserSocket>((ref) {
  final socket = UserSocket(
    ref.watch(apiClientProvider),
    network: ref.watch(networkChangesProvider),
    resumes: ref.watch(appResumesProvider),
  );
  ref.onDispose(socket.dispose);
  ref.listen<String?>(sessionProvider.select((s) => s.isSignedIn ? s.user!.id : null), (previous, next) {
    if (next == null) {
      socket.stop();
    } else if (previous != next) {
      unawaited(socket.reconnectNow());
    }
  }, fireImmediately: true);
  return socket;
});
