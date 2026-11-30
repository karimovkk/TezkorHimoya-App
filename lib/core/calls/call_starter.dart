import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/case_step.dart';

// Mijozning buyurtmadan qo'ng'irog'i (2026-11-23): mijoz o'z buyurtmasi
// bo'yicha advokat bilan video va audio qo'ng'iroq qila oladi.
//
// Yadroda: buyurtma sahifasi (`features/orders`) va chat (`features/chat`)
// ikkalasi ishlatadi, bo'limlar bir-birini import qilmaydi. Qo'ng'iroq
// bo'limining ma'lumot qatlami (`features/calls/data`) ham bu yerdan
// chaqirilmaydi — so'rovlar to'g'ridan-to'g'ri [ApiClient] orqali.
//
// Web manbasi: `lib/services/marketplace.ts` (`normMarketOrder` — qo'ng'iroq
// bayroqlari), `components/marketplace/order/ContactAdvocate.tsx`
// (`callStateOf`, mijozning «Audio qo'ng'iroq» / «Video qo'ng'iroq»),
// `order/OrderActions.tsx` (`startCall(room, kind, title, {participantUserIds:
// [counterpartId]})`, 403 → `markRefused(order, 'call')`).

/// Buyurtma xonasida qo'ng'iroq holati (web `CallState`, `callStateOf`).
enum CallGate {
  /// Qo'ng'iroq qilish mumkin.
  ok,

  /// Buyurtma rasmiylashtirilgach ochiladi.
  notYet,

  /// Hozircha mumkin emas: backend yopgan yoki chat hali ochilmagan.
  unavailable,

  /// Buyurtma yopilgan (yakunlangan yoki bekor qilingan).
  closed,
}

/// Buyurtmaning qo'ng'iroqqa oid bayroqlari (web `normMarketOrder` ning
/// `canCreateCall`, `callsAllowed`, `callTypes` qismi) va undan holat
/// ([gate]).
///
/// Backend bayroqni bermagan bo'lsa (null) — ilova zaxirasi: rasmiylashtirilgan
/// va himoyalangan chat ochiq buyurtmada qo'ng'iroq bor (web bunday buyurtmada
/// «unavailable» deydi; production javobida `can_create_call` keladi — web
/// e2e namunalari, 2026-10-24). Backend baribir rad etsa (403) — tugmalar
/// yashiriladi ([callRefusalsProvider]).
@immutable
class OrderCallFacts {
  const OrderCallFacts({
    required this.roomId,
    required this.status,
    required this.settled,
    this.lawyerUserId = '',
    this.chatOpen = false,
    this.canCreateCall,
    this.callsAllowed,
    this.callTypes = const [],
  });

  /// Buyurtmaning xavfsiz chat xonasi — qo'ng'iroq shu yerda yaratiladi.
  final String roomId;

  /// Buyurtma holati (kichik harfda).
  final String status;

  /// Buyurtma rasmiylashtirilgan (backend `payment_status`).
  final bool settled;

  /// Kimga jiringlaydi: buyurtma mutaxassisi (almashtirilayotganda — '').
  final String lawyerUserId;

  /// Himoyalangan chat ochiq (`can_start_chat`, `contact_unlocked != false`,
  /// xona bor) — qo'ng'iroq bayrog'i kelmaganda zaxira.
  final bool chatOpen;

  /// web `canCreateCall`: `can_create_call` (bo'lmasa `calls_enabled` yoki
  /// `allowed_call_types`) va `contact_unlocked != false`, xona,
  /// `call_create_url`. null — backend aytmagan.
  final bool? canCreateCall;

  /// web `callsAllowed`: `calls_allowed`, `calls_enabled`, turlar yoki
  /// `!calls_disabled`. null — aytmagan (yopilmagan buyurtmada ruxsat).
  final bool? callsAllowed;

  /// Ruxsat etilgan turlar (`allowed_call_types`: `audio`, `video`); bo'sh —
  /// ikkalasi.
  final List<String> callTypes;

  static const audioKind = 'audio';
  static const videoKind = 'video';
  static const _kinds = [audioKind, videoKind];

  /// Rasmiylashtirilgan deb hisoblanadigan holatlar.
  static const _settledStatuses = {'paid', 'succeeded', 'success', 'completed', 'confirmed'};

  static final _roomRe = RegExp(r'/secure-chats/([^/?#]+)');

  /// Buyurtma yopilgan: yakunlangan yoki to'xtatilgan holat.
  bool get closed {
    final s = status.trim().toLowerCase();
    return caseDoneStatuses.contains(s) || caseStoppedStatuses.contains(s);
  }

  /// web `callStateOf`: yopilgan → [CallGate.closed]; qo'ng'iroq yaratish
  /// mumkin va ruxsat → [CallGate.ok]; rasmiylashtirilmagan → [CallGate.notYet];
  /// qolgani → [CallGate.unavailable].
  CallGate get gate {
    if (closed) return CallGate.closed;
    final create = canCreateCall ?? (settled && chatOpen);
    if (create && (callsAllowed ?? true) && roomId.trim().isNotEmpty) return CallGate.ok;
    return settled ? CallGate.unavailable : CallGate.notYet;
  }

  /// Shu turdagi qo'ng'iroq mumkinmi: holat `ok` va tur ruxsat etilgan.
  bool allows({required bool video}) =>
      gate == CallGate.ok && (callTypes.isEmpty || callTypes.contains(video ? videoKind : audioKind));

  /// Buyurtma javobidan (`GET /marketplace/me/orders/{id}` yoki ro'yxat
  /// qatori) — web `normMarketOrder` qoidalari bilan.
  factory OrderCallFacts.fromOrderJson(Map<String, dynamic> d) {
    final details = dict(d['details']);
    final lawyer = dict(d['lawyer']);
    final settlement = dict(d['payment']);
    final chatState = dict(d['chat'] ?? d['chat_state'] ?? details['chat_state']);
    final roomRaw = str(d['secure_chat_room_id'] ?? details['secure_chat_room_id']).trim();
    final roomId = roomRaw.isNotEmpty ? roomRaw : (_roomRe.firstMatch(str(d['chat_url']))?.group(1) ?? '');
    final settledStatus = str(d['payment_status'] ?? settlement['status']).trim().toLowerCase();
    final hideSeller = (d['waiting_replacement_acceptance'] ?? details['waiting_replacement_acceptance']) == true;
    final unlocked = d['contact_unlocked'] != false;

    final callsDisabled = _firstBool([chatState['calls_disabled'], d['calls_disabled']]);
    final kinds = _kindsOf([
      d['allowed_call_types'],
      d['calls_allowed'],
      details['allowed_call_types'],
      details['calls_allowed'],
      chatState['allowed_call_types'],
      chatState['calls_allowed'],
    ]);
    final callsEnabled = _firstBool([d['calls_enabled'], details['calls_enabled'], chatState['calls_enabled']]);
    final callsFlag = _firstBool([
      d['calls_allowed'],
      details['calls_allowed'],
      chatState['calls_allowed'],
      callsEnabled,
      kinds?.isNotEmpty,
      callsDisabled == null ? null : !callsDisabled,
    ]);

    final create = d['can_create_call'] is bool
        ? d['can_create_call'] as bool
        : (callsEnabled != null || kinds != null ? (callsEnabled == true || (kinds?.isNotEmpty ?? false)) : null);
    final createUrl = _urlGate(d, 'call_create_url');
    final bool? canCreate = create == null
        ? (createUrl ? null : false)
        : create && unlocked && roomId.isNotEmpty && createUrl;

    return OrderCallFacts(
      roomId: roomId,
      status: str(d['status']).trim().toLowerCase(),
      settled: settledStatus == 'paid' || _settledStatuses.contains(str(settlement['status']).trim().toLowerCase()),
      lawyerUserId: hideSeller ? '' : str(d['lawyer_user_id'] ?? lawyer['id']).trim(),
      chatOpen: d['can_start_chat'] == true && unlocked && roomId.isNotEmpty && _urlGate(d, 'chat_url'),
      canCreateCall: canCreate,
      callsAllowed: callsFlag,
      callTypes: kinds ?? const [],
    );
  }

  /// web `urlGate`: kalit yo'q — ochiq; kalit bor-u, qiymati bo'sh — yopiq.
  static bool _urlGate(Map<String, dynamic> d, String key) => !d.containsKey(key) || str(d[key]).trim().isNotEmpty;

  /// Birinchi haqiqiy bayroq (`firstBool`): faqat `true`/`false`.
  static bool? _firstBool(List<Object?> values) {
    for (final v in values) {
      if (v is bool) return v;
    }
    return null;
  }

  /// Birinchi ro'yxatdagi ruxsat etilgan turlar (`callKindsOf`).
  static List<String>? _kindsOf(List<Object?> values) {
    for (final v in values) {
      if (v is! List) continue;
      final kinds = v.map((x) => str(x).trim().toLowerCase()).toList();
      return _kinds.where(kinds.contains).toList();
    }
    return null;
  }
}

/// Qo'ng'iroqni boshlab bo'lmagani turi — UI matni va tugmalar uchun.
enum CallStartFailure {
  /// Backend bu xonada qo'ng'iroqni rad etdi (402 — imkoniyat yo'q, 403 —
  /// ruxsat yo'q): qayta urinish foyda bermaydi — tugmalar sessiya oxirigacha
  /// yashiriladi (web faqat 403 da `markRefused(order, 'call')`).
  refused,

  /// Hozir boshlab bo'lmadi (404, 405, 422 — xona yoki tur topilmadi,
  /// so'rov qabul qilinmadi): xabar beriladi, tugmalar qoladi — keyin
  /// boshqa tur yoki qayta urinish mumkin.
  unavailable,

  /// Internet yo'q.
  offline,

  /// Foydalanuvchi bekor qildi — hech narsa ko'rsatilmaydi.
  aborted,

  /// Boshqa xato (5xx, kutilmagan javob) — qayta urinsa bo'ladi.
  failed;

  static const _refusedStatuses = {402, 403};
  static const _unavailableStatuses = {404, 405, 422};

  static CallStartFailure of(Object error) {
    if (error is ApiError) {
      if (error.isAborted) return aborted;
      if (error.isNetwork) return offline;
      if (_refusedStatuses.contains(error.status)) return refused;
      if (_unavailableStatuses.contains(error.status)) return unavailable;
    }
    return failed;
  }
}

/// Javobda ishlatsa bo'ladigan qo'ng'iroq yo'q (ID siz) — [CallStartFailure.failed].
class CallStartException implements Exception {
  const CallStartException();

  @override
  String toString() => 'CallStartException';
}

/// Xonada qo'ng'iroq boshlaydi: `POST /secure-chats/{room}/calls` →
/// [CallSession] (ekranni `openCall` ochadi, `active_call.dart`).
///
/// Chat qo'ng'irog'i (`ChatRoomController.startCall`) bilan bir xil tartib:
/// 1. Xonada jonli qo'ng'iroq bo'lsa (`GET …/calls`) — yangisi yaratilmaydi
///    (backend baribir o'shani qaytarardi, hech kim jiringlamasdi): boshqa
///    odam boshlagani — unga qo'shiladi (join-token); o'zim boshlagan,
///    [staleAfter] dan eski va ichida hech kim yo'q ("osilib qolgan") —
///    avval tugatiladi (`POST …/end`).
/// 2. Yangisi — [invite] (`participant_user_ids`) bilan: backend jiringlashni
///    faqat taklif qilinganlarga yuboradi. Ro'yxatni rad etgan backend
///    (400/422) — ro'yxatsiz yana bir marta.
/// 3. Javobda LiveKit ma'lumoti bo'lmasa — bir marta join-token; u ham
///    olinmasa `canJoin == false` qaytadi (qo'ng'iroq yaratilgan — ekran
///    ochiladi va o'zi qayta urinadi, chaqiruvchi "Tugatish" bilan yopadi).
///
/// Xatolar ([ApiError]) chaqiruvchiga — [CallStartFailure.of] bilan
/// tasniflanadi. Fondagi o'qishlar (ro'yxat, join-token, tugatish) 403 da
/// sessiyaga hodisa yubormaydi ([ApiClient.withSilentForbidden]); yaratish —
/// odatdagidek.
class CallStarter {
  CallStarter(this._api, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final ApiClient _api;
  final DateTime Function() _clock;

  /// O'zim boshlagan, ichida mendan boshqa hech kim yo'q jonli qo'ng'iroq
  /// shuncha vaqtdan keyin "osilib qolgan" (chat bilan bir xil qoida).
  static const staleAfter = Duration(minutes: 2);

  static const _live = {'active', 'ringing'};
  static const _over = {'ended', 'cancelled', 'expired', 'completed', 'missed'};
  static const _inCall = {'host', 'joined'};

  static String _e(String s) => Uri.encodeComponent(s);
  static String _calls(String room) => '/secure-chats/${_e(room)}/calls';
  static String _call(String room, String id) => '${_calls(room)}/${_e(id)}';

  /// Backendga yoziladigan qo'ng'iroq nomi (web `OrderActions`): xizmat nomi,
  /// bo'lmasa ish raqami, u ham bo'lmasa — "Tezkor Himoya".
  static String orderCallTitle({required String serviceTitle, required String workId}) {
    final service = serviceTitle.trim();
    if (service.isNotEmpty) return service;
    final work = workId.trim();
    return work.isNotEmpty ? work : 'Tezkor Himoya';
  }

  /// [roomId] xonasida qo'ng'iroq. [title] — backenddagi qo'ng'iroq nomi;
  /// [peerName] — ekrandagi nom (suhbatdosh); [me] — mening ID'm (o'z
  /// qo'ng'irog'imni tanish uchun).
  Future<CallSession> start({
    required String roomId,
    required bool video,
    required String title,
    required String peerName,
    List<String> invite = const [],
    String me = '',
  }) async {
    final room = roomId.trim();
    if (room.isEmpty) throw ArgumentError.value(roomId, 'roomId', 'xona kerak');
    final self = me.trim();
    final now = _clock().toUtc();
    for (final c in await _liveCalls(room)) {
      if (c.staleOwnFor(self, now)) {
        await _end(room, c.id);
        continue;
      }
      final joined = await _join(room, c, peerName: peerName, isCaller: self.isNotEmpty && c.callerUserId == self);
      if (joined != null) return joined;
    }
    return _create(room, video: video, title: title, peerName: peerName, invite: invite, me: self);
  }

  /// Xonadagi jonli qo'ng'iroqlar, yangisi oldin. O'qib bo'lmasa (403, 404 …)
  /// — bo'sh (yaratish o'zi javob beradi); internet yo'q — xato yuqoriga.
  Future<List<_RoomCall>> _liveCalls(String room) async {
    try {
      final body = await ApiClient.withSilentForbidden(() => _api.get(_calls(room)));
      final now = _clock().toUtc();
      final calls =
          mapList(
              listFrom(body, const ['calls', 'items', 'data']),
              _RoomCall.fromJson,
            ).where((c) => c.id.isNotEmpty && c.live).toList()
            ..sort((a, b) => (b.startedAt ?? now).compareTo(a.startedAt ?? now));
      return calls;
    } on ApiError catch (e) {
      if (e.status == 0) rethrow;
      return const [];
    }
  }

  /// Osilib qolgan o'z qo'ng'irog'imni tugatish. Internet yo'q — yuqoriga
  /// (qo'ng'iroq boshlanmaydi); boshqa javoblar (409 — allaqachon tugagan,
  /// 403, 404) — yangisi baribir so'raladi.
  Future<void> _end(String room, String callId) async {
    try {
      await ApiClient.withSilentForbidden(
        () => _api.post('${_call(room, callId)}/end', body: const <String, dynamic>{}),
      );
    } on ApiError catch (e) {
      if (e.status == 0) rethrow;
    }
  }

  /// Mavjud jonli qo'ng'iroqqa qo'shilish (join-token). Qo'shilib bo'lmasa
  /// (tugagan, 403) — null: yangisi yaratiladi.
  Future<CallSession?> _join(String room, _RoomCall c, {required String peerName, required bool isCaller}) async {
    try {
      final creds = dict(await ApiClient.withSilentForbidden(() => _api.get('${_call(room, c.id)}/join-token')));
      final s = _session(
        {...c.raw, ...creds},
        room: room,
        id: c.id,
        type: c.callType,
        peerName: peerName,
        isCaller: isCaller,
      );
      return s.canJoin ? s : null;
    } on ApiError catch (e) {
      if (e.status == 0) rethrow;
      return null;
    }
  }

  Future<CallSession> _create(
    String room, {
    required bool video,
    required String title,
    required String peerName,
    required List<String> invite,
    required String me,
  }) async {
    // Kimga jiringlaydi: bo'sh, takror va o'zim tashlanadi.
    final ids = <String>[];
    for (final raw in invite) {
      final id = raw.trim();
      if (id.isNotEmpty && id != me && !ids.contains(id)) ids.add(id);
    }
    final type = video ? OrderCallFacts.videoKind : OrderCallFacts.audioKind;
    final name = title.trim().isNotEmpty ? title.trim() : 'Tezkor Himoya';
    Future<dynamic> post(List<String> people) => _api.post(
      _calls(room),
      body: {'call_type': type, 'title': name, if (people.isNotEmpty) 'participant_user_ids': people},
    );
    Map<String, dynamic> body;
    try {
      body = _callJson(await post(ids));
    } on ApiError catch (e) {
      // Taklif ro'yxatini rad etgan backend — qo'ng'iroq baribir boshlansin
      // (suhbatdosh chatda ko'radi), chat qo'ng'irog'idagidek.
      if (ids.isEmpty || (e.status != 400 && e.status != 422)) rethrow;
      body = _callJson(await post(const []));
    }
    final id = str(pick(body, const ['id', 'call_id', 'session_id', 'call_session_id'])).trim();
    if (id.isEmpty) throw const CallStartException();
    final roomOf = str(body['room_id']).trim();
    final callRoom = roomOf.isNotEmpty ? roomOf : room;
    final kind = str(body['call_type']).trim().toLowerCase();
    final caller = str(pick(body, const ['caller_user_id', 'created_by_user_id', 'host_user_id'])).trim();
    // Backend shu xonadagi boshqa odamning jonli qo'ng'irog'ini qaytargan
    // bo'lsa — men qatnashchiman (tugatish faqat o'zimni chiqaradi).
    final isCaller = caller.isEmpty || me.isEmpty || caller == me;
    final callType = kind == OrderCallFacts.audioKind || kind == OrderCallFacts.videoKind ? kind : type;
    var s = _session(body, room: callRoom, id: id, type: callType, peerName: peerName, isCaller: isCaller);
    if (!s.canJoin) {
      try {
        final creds = dict(await ApiClient.withSilentForbidden(() => _api.get('${_call(callRoom, id)}/join-token')));
        s = _session(
          {...body, ...creds},
          room: callRoom,
          id: id,
          type: callType,
          peerName: peerName,
          isCaller: isCaller,
        );
      } on ApiError {
        // Qo'ng'iroq yaratildi — ekran ochiladi va yangi join-token bilan o'zi qayta urinadi.
      }
    }
    return s;
  }

  /// CallSessionOut: tekis (web `normCall`), zaxira — `call` ichida.
  static Map<String, dynamic> _callJson(Object? body) {
    final d = dict(body);
    final call = d['call'];
    return str(d['id']).trim().isEmpty && call is Map ? {...d, ...dict(call)} : d;
  }

  /// Javob (qo'ng'iroq qatori + join-token) → [CallSession]. Web tartibi:
  /// `livekit_*` avval, keyin qisqa nom; faqat matn qiymatlar olinadi.
  static CallSession _session(
    Map<String, dynamic> j, {
    required String room,
    required String id,
    required String type,
    required String peerName,
    required bool isCaller,
  }) {
    String? text(List<String> keys) {
      for (final k in keys) {
        final v = j[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
      return null;
    }

    return CallSession.fromJson(
      {
        ...j,
        'url': text(const ['livekit_url', 'url']),
        'token': text(const ['livekit_token', 'token']),
        'room': text(const ['livekit_room', 'room']),
        'id': id,
        'room_id': room,
        'call_type': type,
      },
      title: peerName,
      isCaller: isCaller,
    );
  }
}

/// Xonadagi qo'ng'iroq (`GET /secure-chats/{room}/calls` qatori) — faqat
/// boshlash uchun kerakli maydonlar.
class _RoomCall {
  const _RoomCall({
    required this.id,
    required this.callerUserId,
    required this.callType,
    required this.status,
    required this.startedAt,
    required this.endedAt,
    required this.inCall,
    required this.raw,
  });

  final String id;
  final String callerUserId;
  final String callType;
  final String status;
  final DateTime? startedAt;
  final DateTime? endedAt;

  /// Hozir qo'ng'iroq ichidagilar (`host`, `joined`).
  final Set<String> inCall;
  final Map<String, dynamic> raw;

  bool get live => CallStarter._live.contains(status) && endedAt == null && !CallStarter._over.contains(status);

  /// O'zim boshlagan, [CallStarter.staleAfter] dan eski va ichida mendan
  /// boshqa hech kim yo'q jonli qo'ng'iroq.
  bool staleOwnFor(String me, DateTime now) {
    final at = startedAt;
    if (me.isEmpty || callerUserId != me || !live || at == null) return false;
    return now.difference(at) > CallStarter.staleAfter && !inCall.any((u) => u != me);
  }

  factory _RoomCall.fromJson(Map<String, dynamic> d) {
    final inCall = <String>{};
    for (final p in listOf(d['participants'])) {
      final m = dict(p);
      final user = str(pick(m, const ['user_id']) ?? pick(dict(m['user']), const ['id']) ?? m['id']).trim();
      if (user.isNotEmpty && CallStarter._inCall.contains(str(m['status']).trim().toLowerCase())) inCall.add(user);
    }
    final kind = str(d['call_type']).trim().toLowerCase();
    return _RoomCall(
      id: str(d['id']).trim(),
      callerUserId: str(d['caller_user_id']).trim(),
      callType: kind == OrderCallFacts.videoKind ? OrderCallFacts.videoKind : OrderCallFacts.audioKind,
      status: str(d['status']).trim().toLowerCase(),
      startedAt: dateOf(d['started_at']),
      endedAt: dateOf(d['ended_at']),
      inCall: inCall,
      raw: d,
    );
  }
}

/// Qo'ng'iroq boshlovchi (yagona [ApiClient] bilan).
final callStarterProvider = Provider<CallStarter>((ref) => CallStarter(ref.watch(apiClientProvider)));

/// Backend qo'ng'iroqni rad etgan xonalar (402/403, [CallStartFailure.refused]):
/// sessiya davomida shu xonada qo'ng'iroq tugmalari ko'rsatilmaydi — buyurtma
/// sahifasida ham, chatda ham (web `markRefused(order, 'call')`). Hisob
/// almashsa (chiqish, boshqa hisob) — tozalanadi.
final callRefusalsProvider = NotifierProvider<CallRefusals, Set<String>>(CallRefusals.new);

class CallRefusals extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    return const <String>{};
  }

  /// [roomId] da qo'ng'iroq rad etildi.
  void refuse(String roomId) {
    final id = roomId.trim();
    if (id.isEmpty || state.contains(id)) return;
    state = {...state, id};
  }
}
