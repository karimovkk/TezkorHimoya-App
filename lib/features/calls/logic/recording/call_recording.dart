import 'dart:async';
import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/features/calls/data/recording_api.dart'
    show RecStartConsentRequired, RecStartFailed, RecStartOk, RecStartResult, RecordingApi;
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_message.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_roles.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_room.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_server_event.dart';

/// Qo'ng'iroqni yozib olish qoidalari (8-band, 2026-11-21). Oddiy klass —
/// `CallController` yaratadi va hodisalarni uzatadi (hook'lar H1–H13);
/// u `CallController` ni bilmaydi.
///
/// **Rozilik va ruxsat** (web `CallRoom.tsx` bilan mos):
/// - Mijoz yozmoqchi → advokat ruxsati (web protokoli `recask` → `recans`,
///   backend `recording-request` / `recording-permission`). Xonada advokat
///   bo'lmasa — yozib bo'lmaydi. 30 s javob bo'lmasa — boshlanmaydi.
/// - Advokat yozmoqchi → xonadagi HAR bir mijozdan rozilik (ilova protokoli
///   `th.recconsent*`). Ilovadagi mijoz so'rovni olganini 3 s ichida
///   bildiradi; bildirmagani — veb-saytdagi mijoz: egasi qarori ("Web kabi
///   yozilsin") bo'yicha undan rozilik kutilmaydi, u faqat "yozib
///   olinmoqda" belgisini ko'radi, advokatga qisqa izoh chiqadi. Ilovadagi
///   mijoz rad etsa — yozilmaydi. Kech rad etsa (u veb-saytdagi deb
///   hisoblangan bo'lsa): yozuv boshlanayotgan bo'lsa — boshlanmaydi, ketayotgan
///   yoki to'xtatilayotgan bo'lsa — o'chiriladi, saqlanib bo'lgan bo'lsa (uning
///   kartasi ochiq turgan [lateAnswerWindow] ichida) — fayli o'chiriladi.
/// - Kimdan rozilik so'raladi: rol `client` yoki rolsiz va o'zini advokat deb
///   e'lon qilmagan HAR KIM ([RecRoles.needsConsent]) — shubhada so'raladi.
/// - Xonada mijoz yo'q — darhol.
/// - Yozuv faqat `{t:'rec', on:true}` hammaga yuborilgandan KEYIN boshlanadi;
///   to'xtatishda avval ovoz to'xtaydi, keyin `on:false` yuboriladi.
/// - Server roziligi (backend 2026-11-21, MOBILE §7.5): advokat yozuvni
///   boshlashdan OLDIN `recording/start` so'raladi. `409
///   recording_consent_required` kelsa — `pending_user_ids` dagi (xonadagi)
///   mijozlar ilovadagi deb hisoblanadi (3 soniyalik "veb-saytdagi" taxmini
///   o'rniga), ulardan rozilik qayta so'raladi ("Mijoz roziligi kutilmoqda");
///   rozilik (ma'lumot kanalida yoki `call.recording_consent_updated`) kelgach
///   `recording/start` qayta so'raladi, [askWindow] da javob bo'lmasa —
///   boshlanmaydi. Ro'yxatdagilar ma'lumot kanalida allaqachon rozi bo'lgan
///   bo'lsa — yozuv telefonda davom etadi: ilova hozircha serverga rozilik
///   yubora olmaydi (`POST …/recording-consent` tanasi hujjatlanmagan,
///   backend savoli 1). Tarmoq, 5xx, 404, 405 va boshqa xatolarda — avvalgidek
///   yozuv telefonda davom etadi. `recording/start` server nusxasini
///   yaratadimi — backend savoli 3 (egasi qarori 6); shungacha tartib shu.
/// - Kim yozayotgani (web'dan bo'lsa ham) hammaga ko'rinadi ([CallRecState.recBy]);
///   yozuv paytida kelgan yangi ishtirokchiga `on:true` alohida yuboriladi.
///   Ma'lumot kanali haqiqat: kimdan `rec` kelgan bo'lsa, uning server
///   hodisasi ([onServerEvent]) va `GET call` holati ([setServerState])
///   e'tiborsiz (eskirgan "boshladi" belgini qaytarmasin).
///
/// **Hayot**: [end] — qo'ng'iroq uzilishidan OLDIN kutiladi (yozuv
/// saqlanadi); [dispose] — yozuvchi o'zi oxirigacha saqlaydi (keepAlive).
class CallRecording {
  CallRecording({
    required this.room,
    required this.api,
    required this.recorder,
    required this.me,
    required this.call,
    required void Function(CallRecState) onChange,
    RecClock? clock,
    void Function(RecHaptic kind)? haptic,
    math.Random? random,
  }) : _emit = onChange,
       _clock = clock ?? const SystemRecClock(),
       _haptic = haptic ?? systemRecHaptic,
       _random = random ?? math.Random.secure() {
    _recorderSub = recorder.events.listen(_onRecorderEvent);
  }

  final RecRoom room;
  final RecordingApi api;
  final MeetingRecorder recorder;
  final RecMe me;
  final RecCall call;
  final void Function(CallRecState) _emit;
  final RecClock _clock;
  final void Function(RecHaptic kind) _haptic;
  final math.Random _random;

  /// Mijoz so'rovi va advokatning rozilik so'rovi (web `REC_ASK_SEC`).
  static const askWindow = Duration(seconds: 30);

  /// Ilovadagi mijoz so'rovni olganini shu vaqtda bildiradi.
  static const seenWindow = Duration(seconds: 3);

  /// Advokatdagi ruxsat kartasi (web: 30 + 5 s).
  static const approverPromptWindow = Duration(seconds: 35);

  /// Mijozdagi rozilik kartasi.
  static const consentPromptWindow = Duration(seconds: 30);

  /// Kech javob (veb-saytdagi deb hisoblangan ilovadagi mijozdan) shu vaqtgacha
  /// qabul qilinadi: so'rovdan keyin karta muddati va tarmoq kechikishi.
  static const lateAnswerWindow = Duration(seconds: 35);

  /// Bir xil server hodisasi shu vaqt ichida qayta ishlanmaydi (web).
  static const dedupeWindow = Duration(seconds: 10);

  /// [end] yozuv saqlanishini ko'pi bilan shuncha kutadi.
  static const endStopLimit = Duration(seconds: 3);

  /// `recording/start` javobi shuncha kutiladi; kechiksa — yozuv telefonda
  /// boshlanadi (avvalgidek, "best-effort").
  static const serverStartWait = Duration(seconds: 5);

  /// Mijozning server roziligi (`recording-consent`) shuncha kutiladi, keyin
  /// javob baribir ma'lumot kanalida ketadi.
  static const consentPostWait = Duration(seconds: 5);

  /// Ulangandan keyin shu vaqtda kelgan `rec on` — "bu uchrashuv yozib olinmoqda".
  static const newcomerWindow = Duration(seconds: 10);

  /// Yozuv paytida ovoz manbalari shu oraliqda ham tekshiriladi (hodisa
  /// yo'qolsa ham).
  static const sourcesEvery = Duration(seconds: 2);

  CallRecState _state = CallRecState.initial;
  CallRecState get state => _state;

  final _roles = RecRoles();
  final _dedupe = <String, DateTime>{};
  StreamSubscription<RecorderEvent>? _recorderSub;
  Timer? _ticker;
  Timer? _seenTimer;
  Timer? _sourcesTimer;
  DateTime? _mineDeadline;
  DateTime? _joinedAt;
  bool _paused = false;
  bool _ended = false;
  bool _disposed = false;
  int _noticeSeq = 0;
  Future<void>? _beginning;
  Future<void>? _stopping;
  Future<void>? _ending;

  /// Mening yozuvim (yozuvchidagi id va fayl yo'li).
  String? _activeId;
  String? _activePath;

  /// Yozuv qaysi rozilik so'rovidan boshlangan va kimlar (identity → ism) —
  /// kech javoblar uchun; so'rov yuborilgan payt — [lateAnswerWindow].
  String? _consentId;
  DateTime? _consentAskedAt;
  Map<String, String> _consented = {};
  Map<String, String> _notified = {};

  /// Yozuv boshlanayotganda yoki to'xtatilayotganda kelgan kech rad etish (ism).
  String? _refusedLate;

  /// Shu rozilik so'rovidagi saqlangan yozuv — kech rad etish kelsa o'chiriladi.
  MeetingRecording? _savedForConsent;

  /// Ma'lumot kanalida `rec` yuborganlar — ular uchun kanal haqiqat.
  final _dcSeen = <String>{};

  /// Server rozilik talab qilgandan keyingi kutish (`RecConsenting.id`).
  String? _serverRoundId;

  /// `call.recording_consent_updated` dan keyingi `recording/start` so'rovi ketmoqda.
  Future<void>? _serverRetry;

  /// Server mening yozuvimni "boshlandi" deb belgiladi (`recording/start` 200):
  /// to'xtaganda `recording/stop` ham yuboriladi ([_serverStop]).
  bool _serverOn = false;

  // ── Kirishlar ──────────────────────────────────────────────────────

  /// Ulanganda: advokat o'zini e'lon qiladi (`{t:'role'}`).
  void announce() {
    if (_disposed) return;
    _joinedAt = _clock.now();
    if (me.isSeller && room.connected) unawaited(_tryPublish(RoleAnnounce(at: _ms())));
    _refresh();
  }

  /// LiveKit ma'lumot paketi (HAR biri, mavzu filtrisiz).
  void onData(String? fromIdentity, List<int> data) {
    if (_disposed) return;
    final from = fromIdentity?.trim() ?? '';
    if (from.isEmpty || _isMe(from)) return;
    final m = RecMessage.decode(data);
    if (m == null) return;
    switch (m) {
      case RecOn():
        _onRecOn(from, m.on);
      case RoleAnnounce():
        if (_roles.announced.add(from)) _refresh();
      case RecAsk():
        if (me.isSeller) _addApproverAsk(from, _nameOf(from), m.mode);
      case RecAnswer():
        _onRecAnswer(from, m);
      case ConsentAsk():
        _onConsentAsk(from, m);
      case ConsentSeen():
        _onConsentSeen(from, m);
      case ConsentAnswer():
        _onConsentAnswer(from, m);
      case ConsentCancel():
        _dropPrompts((p) => p is ConsentRequest && p.id == m.id);
    }
  }

  void onJoined(String identity) {
    if (_disposed || identity.isEmpty) return;
    if (me.isSeller) unawaited(_tryPublish(RoleAnnounce(at: _ms()), to: [identity]));
    if (_state.isRecording) unawaited(_tryPublish(RecOn(on: true, at: _ms()), to: [identity]));
    _refresh();
  }

  void onLeft(String identity) {
    if (_disposed || identity.isEmpty) return;
    _roles.announced.remove(identity);
    _dropPrompts((p) => p.identity == identity);
    if (_state.recBy.containsKey(identity)) _set(recBy: Map.of(_state.recBy)..remove(identity));
    _consented.remove(identity);
    _notified.remove(identity);
    _dcSeen.remove(identity);
    final m = _state.mine;
    if (m is RecConsenting) {
      final involved =
          m.waitingFor.containsKey(identity) || m.consented.containsKey(identity) || m.notified.containsKey(identity);
      if (involved) {
        final next = RecConsenting(
          id: m.id,
          waitingFor: Map.of(m.waitingFor)..remove(identity),
          left: m.left,
          seen: {...m.seen}..remove(identity),
          consented: Map.of(m.consented)..remove(identity),
          notified: Map.of(m.notified)..remove(identity),
        );
        _set(mine: next);
        if (next.waitingFor.isEmpty) {
          if (next.consented.isEmpty && next.notified.isEmpty) {
            unawaited(_tryPublish(ConsentCancel(id: m.id, at: _ms())));
            _idle();
          } else {
            _beginFromConsent(next);
          }
        }
      }
    }
    _refresh();
  }

  /// Treklar, mikrofon, qayta ulanish — har o'zgarishda.
  void onRoomChanged() {
    if (_disposed) return;
    _refresh();
    if (_state.isRecording) recorder.setSources(room.audioSources());
  }

  /// `call.recording_*` kadri (signal socketi yoki `/ws/users/me`).
  void onServerEvent(Map<String, dynamic> frame) {
    if (_disposed) return;
    if (!RecServerEvent.belongsTo(frame, roomId: call.roomId, callId: call.callId)) return;
    final e = RecServerEvent.parse(frame);
    switch (e) {
      case null:
        return;
      case RecRequested():
        if (!me.isSeller || _isMe(e.userId) || !_fresh('req:${e.userId}')) return;
        _addApproverAsk(e.userId, e.name.isNotEmpty ? e.name : _nameOf(e.userId), e.mode);
      case RecPermissionUpdated():
        if (e.requesterId.isNotEmpty && !_isMe(e.requesterId)) {
          _dropPrompts((p) => p is ApproverAsk && p.identity == e.requesterId);
          return;
        }
        if (_state.mine is! RecRequesting) return;
        final who = e.allowedById.isNotEmpty ? _nameOf(e.allowedById) : '';
        _resolveRequest(allowed: e.allowed, name: who, id: e.allowedById);
      case RecStarted():
        // Ma'lumot kanali ustun: undan `rec on/off` kelgan bo'lsa, kechikkan
        // server hodisasi to'xtatilgan yozuvni qaytadan "boshladi" demasin.
        if (_isMe(e.userId) || _dcSeen.contains(e.userId) || !_fresh('started:${e.userId}')) return;
        if (_state.recBy.containsKey(e.userId)) return;
        final name = _nameOf(e.userId);
        _set(recBy: {..._state.recBy, e.userId: name});
        _notice(_recentlyJoined ? RecNoticeKind.newcomer : RecNoticeKind.startedBy, name);
      case RecConsentUpdated():
        _onServerConsent();
      case RecStopped():
        _onServerStopped(e.userId);
    }
  }

  /// `call.recording_consent_updated`: server roziligini kutayotgan bo'lsam —
  /// `recording/start` qayta so'raladi (bir vaqtda bitta).
  void _onServerConsent() {
    final m = _state.mine;
    if (!me.isSeller || m is! RecConsenting || m.id != _serverRoundId || _serverRetry != null) return;
    _serverRetry = _retryServer(m.id).whenComplete(() => _serverRetry = null);
  }

  Future<void> _retryServer(String id) async {
    final r = await _serverStart();
    final m = _state.mine;
    if (_disposed || _ended || m is! RecConsenting || m.id != id) return;
    switch (r) {
      case RecStartOk():
        // Hamma rozilik berdi (server bo'yicha): kutilganlar ham rozilar ro'yxatiga.
        final next = _consentingWith(m, waitingFor: const {}, consented: {...m.consented, ...m.waitingFor});
        _set(mine: next);
        _beginFromConsent(next, serverChecked: true);
      case RecStartConsentRequired(:final pendingUserIds):
        final still = {
          for (final e in m.waitingFor.entries)
            if (pendingUserIds.contains(e.key)) e.key: e.value,
        };
        if (still.length == m.waitingFor.length) return;
        final moved = {
          for (final e in m.waitingFor.entries)
            if (!still.containsKey(e.key)) e.key: e.value,
        };
        final next = _consentingWith(m, waitingFor: still, consented: {...m.consented, ...moved});
        _set(mine: next);
        if (still.isEmpty) _beginFromConsent(next);
      case RecStartFailed():
        // Kutish davom etadi (ma'lumot kanali javobi yoki muddat).
        return;
    }
  }

  RecConsenting _consentingWith(
    RecConsenting m, {
    required Map<String, String> waitingFor,
    required Map<String, String> consented,
  }) => RecConsenting(
    id: m.id,
    waitingFor: waitingFor,
    left: m.left,
    seen: {...m.seen, ...consented.keys},
    consented: consented,
    notified: Map.of(m.notified)..removeWhere((k, _) => consented.containsKey(k)),
  );

  /// `call.recording_stopped`: kimning yozuvi to'xtagani aytilsa — o'sha
  /// belgi olib tashlanadi (ma'lumot kanalidan kelgan bo'lsa — kanal ustun);
  /// aytilmasa — faqat server belgisidan ko'ringan yozuvlar.
  void _onServerStopped(String uid) {
    final gone = uid.isNotEmpty
        ? [if (!_isMe(uid) && !_dcSeen.contains(uid) && _state.recBy.containsKey(uid)) uid]
        : [
            for (final k in _state.recBy.keys)
              if (!_dcSeen.contains(k)) k,
          ];
    if (gone.isEmpty) return;
    final names = [for (final k in gone) (_state.recBy[k] ?? '').trim().isNotEmpty ? _state.recBy[k]! : _nameOf(k)];
    for (final k in gone) {
      // Keyin yana boshlasa — 10 s ichida bo'lsa ham ko'rinsin.
      _dedupe.remove('started:$k');
    }
    _set(recBy: Map.of(_state.recBy)..removeWhere((k, _) => gone.contains(k)));
    _notice(RecNoticeKind.stoppedBy, names.where((n) => n.isNotEmpty).join(', '));
  }

  /// `recording/start` ([serverStartWait] bilan chegaralangan).
  Future<RecStartResult> _serverStart() async {
    final r = await api
        .start(call.roomId, call.callId)
        .timeout(serverStartWait, onTimeout: () => const RecStartFailed());
    if (r is RecStartOk) _serverOn = true;
    return r;
  }

  /// Yozuvni boshlagan odam uni serverda ham to'xtatadi (`POST
  /// …/recording/stop`, backend 2026-11-23: `local_audio` yozuvini boshlagan
  /// odam ham to'xtata oladi) — boshqalardagi "yozilmoqda" belgisi o'chadi.
  /// Faqat server "boshlandi" degan bo'lsa, bir marta; xato yutiladi.
  void _serverStop() {
    if (!_serverOn) return;
    _serverOn = false;
    unawaited(api.stop(call.roomId, call.callId));
  }

  /// Qo'ng'iroq tashkilotchisi (`GET call` ro'yxatidan).
  void setHost(String? hostUserId) {
    if (_disposed || _roles.hostId == hostUserId) return;
    _roles.hostId = hostUserId;
    _refresh();
  }

  /// `GET call` dagi server holati (`recording_started_by_user_id`, B
  /// bosqichida `_loadMeta` dan): kech kirganimda web'dan boshlangan yozuvni
  /// ham ko'rsatish uchun (web yangi kelganga `rec on` ni qayta yubormaydi).
  /// Faqat xonadagi odam uchun va undan ma'lumot kanalida `rec` kelmagan
  /// bo'lsa. Diqqat: backendda "to'xtadi" hodisasi yo'q — server yozuvi
  /// to'xtatilgan yozuvni ham "boshladi" deb qolishi mumkin.
  void setServerState({String startedByUserId = ''}) {
    final uid = startedByUserId.trim();
    if (_disposed || uid.isEmpty || _isMe(uid) || _dcSeen.contains(uid) || _state.recBy.containsKey(uid)) return;
    if (!room.peers.any((p) => p.identity == uid)) return;
    _fresh('started:$uid');
    final name = _nameOf(uid);
    _set(recBy: {..._state.recBy, uid: name});
    _notice(RecNoticeKind.newcomer, name);
  }

  /// Uchrashuv to'xtatilgan (pauza): yangi yozuv boshlanmaydi (ketayotgani — jimlik bilan davom etadi).
  void setPaused(bool paused) {
    if (_disposed || _paused == paused) return;
    _paused = paused;
    _refresh();
  }

  // ── Niyatlar ───────────────────────────────────────────────────────

  /// Boshlash oynasidagi tugma.
  Future<void> start() async {
    if (_ended || _disposed || !_state.isIdle || !room.connected || _paused) return;
    // Yangi so'rov — oldingi yozuvning kech javoblari endi kutilmaydi.
    _resetConsent();
    if (me.isSeller) {
      final clients = {
        for (final p in room.peers)
          if (_roles.needsConsent(p)) p.identity: p.name,
      };
      if (clients.isEmpty) {
        await (_beginning = _begin(consentBy: const [], notified: const []));
        return;
      }
      final id = _newConsentId();
      _consentAskedAt = _clock.now();
      _mineDeadline = _clock.now().add(askWindow);
      _set(
        mine: RecConsenting(id: id, waitingFor: clients, left: askWindow.inSeconds),
      );
      _ensureTicker();
      final sent = await _tryPublish(ConsentAsk(id: id, at: _ms()));
      final m = _state.mine;
      if (m is! RecConsenting || m.id != id) return;
      if (!sent) {
        _idle();
        _notice(RecNoticeKind.notifyFailed);
        return;
      }
      _seenTimer?.cancel();
      _seenTimer = Timer(seenWindow, () => _onSeenWindow(id));
      return;
    }
    final approvers = room.peers.where(_roles.isApprover).toList();
    if (approvers.isEmpty) {
      _notice(RecNoticeKind.needApprover);
      return;
    }
    _mineDeadline = _clock.now().add(askWindow);
    _set(mine: RecRequesting(left: askWindow.inSeconds));
    _ensureTicker();
    final results = await Future.wait([api.request(call.roomId, call.callId), _tryPublish(RecAsk(at: _ms()))]);
    if (results.any((ok) => ok)) return;
    if (_state.mine is RecRequesting) {
      _idle();
      _notice(RecNoticeKind.failed);
    }
  }

  /// To'xtatish oynasidagi tugma.
  Future<void> stop() async {
    if (_disposed || _state.mine is! RecRecording) return;
    await (_stopping = _stopRecording());
  }

  /// Kutishni bekor qilish (mening so'rovim).
  void cancel() {
    if (_disposed) return;
    final m = _state.mine;
    if (m is RecConsenting) {
      unawaited(_tryPublish(ConsentCancel(id: m.id, at: _ms())));
      _idle();
    } else if (m is RecRequesting) {
      // Web kabi: bekor qilish faqat shu yerda (endpoint yo'q).
      _idle();
    }
  }

  /// Advokat: mijozning ruxsat so'roviga javob.
  Future<void> answerApprover(String identity, bool allowed) async {
    if (_disposed) return;
    final has = _state.prompts.any((p) => p is ApproverAsk && p.identity == identity);
    if (!has) return;
    _dropPrompts((p) => p is ApproverAsk && p.identity == identity);
    // Avval ma'lumot kanali (bir qadamda yetadi), keyin backend yozuvi.
    await _tryPublish(RecAnswer(to: identity, allowed: allowed, at: _ms()));
    unawaited(api.permission(call.roomId, call.callId, allowed: allowed));
  }

  /// Mijoz: advokatning rozilik so'roviga javob.
  Future<void> answerConsent(String id, bool allowed) async {
    if (_disposed) return;
    ConsentRequest? req;
    for (final p in _state.prompts) {
      if (p is ConsentRequest && p.id == id) req = p;
    }
    if (req == null) return;
    _dropPrompts((p) => p is ConsentRequest && p.id == id);
    // Server roziligi (MOBILE §7.5): avval `POST …/recording-consent` (rad
    // etilsa ham), keyin ma'lumot kanali — advokatning `recording/start` i
    // shunda 409 olmaydi. Kalit o'chiq (backend savoli 1, egasi qarori 7).
    if (RecordingApi.consentEnabled) {
      await api
          .consent(call.roomId, call.callId, allowed: allowed)
          .timeout(consentPostWait, onTimeout: () => false)
          .catchError((Object _) => false);
      if (_disposed) return;
    }
    await _tryPublish(
      ConsentAnswer(id: id, to: req.identity, allowed: allowed, at: _ms()),
      to: [req.identity],
    );
  }

  /// "Saqlandi" kartasini yopish.
  void dismissDone() {
    if (_disposed || _state.done == null) return;
    _set(clearDone: true);
  }

  // ── Hayot ──────────────────────────────────────────────────────────

  /// Qo'ng'iroq tugamoqda — xona uzilishidan OLDIN kutiladi: kutishlar
  /// bekor, yozuv to'xtatilib saqlanadi (ko'pi bilan [endStopLimit]).
  Future<void> end() => _ending ??= _end();

  Future<void> _end() async {
    if (_disposed) return;
    _ended = true;
    _ticker?.cancel();
    _ticker = null;
    _seenTimer?.cancel();
    final m = _state.mine;
    if (m is RecConsenting) {
      unawaited(_tryPublish(ConsentCancel(id: m.id, at: _ms())));
      _idle();
    } else if (m is RecRequesting) {
      _idle();
    }
    if (_state.prompts.isNotEmpty) _set(prompts: const []);
    try {
      final beginning = _beginning;
      if (beginning != null) await beginning.timeout(endStopLimit, onTimeout: () {});
      if (_state.isRecording) {
        await (_stopping = _stopRecording()).timeout(endStopLimit, onTimeout: () {});
      } else {
        await _stopping?.timeout(endStopLimit, onTimeout: () {});
      }
    } catch (_) {
      // Yozuvchi o'zi saqlaydi.
    }
    _sourcesTimer?.cancel();
    _refresh();
  }

  /// Controller yopilmoqda. Yozuv hali ketayotgan bo'lsa — yozuvchi uni
  /// oxirigacha saqlaydi (u keepAlive). To'xtatish keyingi microtask'da:
  /// `dispose` provider yopilishi ichidan chaqiriladi, u yerda boshqa
  /// provider (yozuvchi) holatini o'zgartirib bo'lmaydi (Riverpod) — sinxron
  /// chaqirilsa yozuv saqlanmay qolardi.
  void dispose() {
    if (_disposed) return;
    _ended = true;
    _ticker?.cancel();
    _seenTimer?.cancel();
    _sourcesTimer?.cancel();
    unawaited(_recorderSub?.cancel());
    final id = _activeId;
    if (id != null && recorder.activeId == id) {
      final r = recorder;
      scheduleMicrotask(() {
        if (r.activeId == id) unawaited(r.stop());
      });
    }
    _disposed = true;
  }

  // ── Ichki ─────────────────────────────────────────────────────────

  bool _isMe(String identity) => identity == me.userId || (identity.isNotEmpty && identity == room.myIdentity);

  /// Hozirgina ulandim: `rec on` — "bu uchrashuv yozib olinmoqda" (ulanish
  /// e'lonidan oldin kelgan xabar ham — demak, men endi kirdim).
  bool get _recentlyJoined {
    final at = _joinedAt;
    return at == null || _clock.now().difference(at) < newcomerWindow;
  }

  String _nameOf(String identity) {
    for (final p in room.peers) {
      if (p.identity == identity) return p.name.trim();
    }
    return '';
  }

  RecPeer _peerOf(String identity) {
    for (final p in room.peers) {
      if (p.identity == identity) return p;
    }
    return RecPeer(identity: identity);
  }

  int _ms() => _clock.now().millisecondsSinceEpoch;

  String _newConsentId() => List.generate(4, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  bool _fresh(String key) {
    final now = _clock.now();
    _dedupe.removeWhere((_, at) => now.difference(at) > dedupeWindow);
    if (_dedupe.containsKey(key)) return false;
    _dedupe[key] = now;
    return true;
  }

  Future<bool> _tryPublish(RecMessage m, {List<String>? to}) async {
    try {
      await room.publish(m, to: to);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _set({
    RecMine? mine,
    List<RecPrompt>? prompts,
    Map<String, String>? recBy,
    RecDone? done,
    bool clearDone = false,
    RecNotice? notice,
    RecAudience? audience,
    bool? canStart,
  }) {
    if (_disposed) return;
    _state = _state.copyWith(
      mine: mine,
      prompts: prompts,
      recBy: recBy,
      done: done,
      clearDone: clearDone,
      notice: notice,
      audience: audience,
      canStart: canStart,
    );
    _emit(_state);
  }

  void _notice(RecNoticeKind kind, [String name = '']) => _set(
    notice: RecNotice(kind, name: name, seq: ++_noticeSeq),
  );

  void _idle() {
    _serverStop();
    _mineDeadline = null;
    _seenTimer?.cancel();
    _serverRoundId = null;
    _set(mine: const RecIdle());
    _refresh();
  }

  /// Boshlash oynasi turi va tugma holati.
  void _refresh() {
    if (_disposed) return;
    final RecAudience audience;
    if (me.isSeller) {
      audience = room.peers.any(_roles.needsConsent) ? RecAudience.sellerWithClients : RecAudience.sellerAlone;
    } else {
      audience = room.peers.any(_roles.isApprover) ? RecAudience.client : RecAudience.clientNoApprover;
    }
    final canStart = room.connected && !_paused && !_ended;
    if (audience == _state.audience && canStart == _state.canStart) return;
    _set(audience: audience, canStart: canStart);
  }

  void _ensureTicker() => _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());

  int _leftOf(DateTime deadline) {
    final ms = deadline.difference(_clock.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  void _tick() {
    if (_disposed) return;
    final m = _state.mine;
    final deadline = _mineDeadline;
    if (deadline != null && (m is RecRequesting || m is RecConsenting)) {
      final left = _leftOf(deadline);
      if (left <= 0) {
        if (m is RecConsenting) unawaited(_tryPublish(ConsentCancel(id: m.id, at: _ms())));
        _idle();
        _notice(RecNoticeKind.noAnswer);
      } else if (m is RecRequesting && m.left != left) {
        _set(mine: RecRequesting(left: left));
      } else if (m is RecConsenting && m.left != left) {
        _set(
          mine: RecConsenting(
            id: m.id,
            waitingFor: m.waitingFor,
            left: left,
            seen: m.seen,
            consented: m.consented,
            notified: m.notified,
          ),
        );
      }
    }
    if (_state.prompts.isNotEmpty) {
      var changed = false;
      final next = <RecPrompt>[];
      for (final p in _state.prompts) {
        final left = _leftOf(p.expiresAt);
        if (left <= 0) {
          changed = true;
          continue;
        }
        if (left != p.left) changed = true;
        next.add(left == p.left ? p : p.withLeft(left));
      }
      if (changed) _set(prompts: next);
    }
    if (!_state.waiting && _state.prompts.isEmpty) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _dropPrompts(bool Function(RecPrompt p) test) {
    final next = _state.prompts.where((p) => !test(p)).toList();
    if (next.length != _state.prompts.length) _set(prompts: next);
  }

  void _addApproverAsk(String identity, String name, String mode) {
    if (_ended || _state.prompts.any((p) => p is ApproverAsk && p.identity == identity)) return;
    final expires = _clock.now().add(approverPromptWindow);
    _set(
      prompts: [
        ..._state.prompts,
        ApproverAsk(
          identity: identity,
          name: name,
          mode: mode,
          expiresAt: expires,
          left: approverPromptWindow.inSeconds,
        ),
      ],
    );
    _haptic(RecHaptic.heavy);
    _ensureTicker();
  }

  void _onRecOn(String from, bool on) {
    _dcSeen.add(from);
    final was = _state.recBy.containsKey(from);
    if (on) {
      final name = _nameOf(from);
      // Ruxsat so'ragan mijoz yozishni boshladi — kartasi kerak emas.
      final prompts = _state.prompts.where((p) => !(p is ApproverAsk && p.identity == from)).toList();
      _set(recBy: was ? null : {..._state.recBy, from: name}, prompts: prompts);
      if (!was) _notice(_recentlyJoined ? RecNoticeKind.newcomer : RecNoticeKind.startedBy, name);
      return;
    }
    // To'xtatdi: undan kelgan rozilik so'rovi ham ma'nosiz.
    final prompts = _state.prompts.where((p) => !(p is ConsentRequest && p.identity == from)).toList();
    if (!was) {
      if (prompts.length != _state.prompts.length) _set(prompts: prompts);
      return;
    }
    final name = _state.recBy[from] ?? '';
    _set(recBy: Map.of(_state.recBy)..remove(from), prompts: prompts);
    _notice(RecNoticeKind.stoppedBy, name.isNotEmpty ? name : _nameOf(from));
  }

  void _onRecAnswer(String from, RecAnswer a) {
    if (a.to.isNotEmpty && !_isMe(a.to)) {
      // Boshqa advokat javob berdi — karta yopiladi.
      _dropPrompts((p) => p is ApproverAsk && p.identity == a.to);
      return;
    }
    if (_state.mine is! RecRequesting || !_roles.isApprover(_peerOf(from))) return;
    _resolveRequest(allowed: a.allowed, name: _nameOf(from), id: from);
  }

  void _resolveRequest({required bool allowed, required String name, String id = ''}) {
    if (_state.mine is! RecRequesting) return;
    _mineDeadline = null;
    if (!allowed) {
      _idle();
      _notice(RecNoticeKind.deniedBy, name);
      return;
    }
    _beginning = _begin(
      consentBy: [if (name.isNotEmpty || id.isNotEmpty) name],
      consentIds: [if (name.isNotEmpty || id.isNotEmpty) id],
      notified: const [],
      started: (RecNoticeKind.allowedBy, name),
    );
  }

  void _onConsentAsk(String from, ConsentAsk a) {
    if (me.isSeller || _ended || !_roles.isApprover(_peerOf(from))) return;
    // Darhol "oldim" — advokat meni veb-saytdagi mijoz deb hisoblamasin.
    unawaited(
      _tryPublish(
        ConsentSeen(id: a.id, to: from, at: _ms()),
        to: [from],
      ),
    );
    if (_state.prompts.any((p) => p is ConsentRequest && p.id == a.id)) return;
    final expires = _clock.now().add(consentPromptWindow);
    _set(
      prompts: [
        ..._state.prompts,
        ConsentRequest(
          id: a.id,
          identity: from,
          name: _nameOf(from),
          expiresAt: expires,
          left: consentPromptWindow.inSeconds,
        ),
      ],
    );
    _haptic(RecHaptic.heavy);
    _ensureTicker();
  }

  void _onConsentSeen(String from, ConsentSeen s) {
    if (s.to.isNotEmpty && !_isMe(s.to)) return;
    final m = _state.mine;
    if (m is! RecConsenting || m.id != s.id) return;
    final isTarget = m.waitingFor.containsKey(from) || m.notified.containsKey(from);
    if (!isTarget || m.seen.contains(from)) return;
    // Kech kelgan "oldim": u ilovadagi mijoz ekan — yana javobi kutiladi.
    final waiting = Map.of(m.waitingFor);
    final notified = Map.of(m.notified);
    final name = notified.remove(from);
    if (name != null) waiting[from] = name;
    _set(
      mine: RecConsenting(
        id: m.id,
        waitingFor: waiting,
        left: m.left,
        seen: {...m.seen, from},
        consented: m.consented,
        notified: notified,
      ),
    );
  }

  void _onSeenWindow(String id) {
    final m = _state.mine;
    if (m is! RecConsenting || m.id != id || _disposed) return;
    final unseen = [
      for (final k in m.waitingFor.keys)
        if (!m.seen.contains(k)) k,
    ];
    if (unseen.isEmpty) return;
    final waiting = Map.of(m.waitingFor)..removeWhere((k, _) => unseen.contains(k));
    final notified = {...m.notified, for (final k in unseen) k: m.waitingFor[k]!};
    final next = RecConsenting(
      id: m.id,
      waitingFor: waiting,
      left: m.left,
      seen: m.seen,
      consented: m.consented,
      notified: notified,
    );
    _set(mine: next);
    _notice(RecNoticeKind.webClient);
    if (waiting.isEmpty) _beginFromConsent(next);
  }

  void _onConsentAnswer(String from, ConsentAnswer a) {
    if (a.to.isNotEmpty && !_isMe(a.to)) return;
    final m = _state.mine;
    if (m is RecConsenting && m.id == a.id) {
      if (!m.waitingFor.containsKey(from) && !m.notified.containsKey(from)) return;
      final name = m.waitingFor[from] ?? m.notified[from] ?? _nameOf(from);
      if (!a.allowed) {
        unawaited(_tryPublish(ConsentCancel(id: m.id, at: _ms())));
        _idle();
        _notice(RecNoticeKind.consentRefused, name);
        return;
      }
      final next = RecConsenting(
        id: m.id,
        waitingFor: Map.of(m.waitingFor)..remove(from),
        left: m.left,
        seen: {...m.seen, from},
        consented: {...m.consented, from: name},
        notified: Map.of(m.notified)..remove(from),
      );
      _set(mine: next);
      if (next.waitingFor.isEmpty) _beginFromConsent(next);
      return;
    }
    // Kech javob: veb-saytdagi deb hisoblangan, aslida ilovadagi mijoz.
    if (_consentId != a.id || !_notified.containsKey(from) || !_lateWindowOpen) return;
    final name = _notified.remove(from)!;
    if (a.allowed) {
      _consented[from] = name;
      _pushConsent();
      return;
    }
    _refuseLate(name);
  }

  bool get _lateWindowOpen {
    final at = _consentAskedAt;
    return at != null && _clock.now().isBefore(at.add(lateAnswerWindow));
  }

  /// Kech rozilik yozuvchiga (yozuv ketayotgan bo'lsa — yon faylga tushadi).
  void _pushConsent() => recorder.updateConsent(
    consentBy: _consented.values.toList(),
    notified: _notified.values.toList(),
    consentIds: _consented.keys.toList(),
    notifiedIds: _notified.keys.toList(),
  );

  /// Ilovadagi mijoz kech rad etdi — yozuv qaysi holatda bo'lsa ham saqlanmaydi.
  void _refuseLate(String name) {
    switch (_state.mine) {
      case RecRecording():
        unawaited(_discardRefused(name));
      case RecStarting():
        // [_begin] boshlashdan oldin va keyin tekshiradi.
        _refusedLate ??= name;
      case RecStopping():
        // Ketayotgan to'xtatish o'chirishga aylanadi; [_stopRecording] natijani tekshiradi.
        _refusedLate ??= name;
        unawaited(recorder.stop(discard: true).then<void>((_) {}, onError: (Object _) {}));
      default:
        final saved = _savedForConsent;
        if (saved != null) unawaited(_deleteRefused(saved, name));
    }
  }

  /// [serverChecked] — `recording/start` allaqachon muvaffaqiyatli (qayta so'ralmaydi).
  void _beginFromConsent(RecConsenting m, {bool serverChecked = false}) {
    _mineDeadline = null;
    _seenTimer?.cancel();
    _consentId = m.id;
    _consented = Map.of(m.consented);
    _notified = Map.of(m.notified);
    final names = m.consented.values.where((n) => n.isNotEmpty).join(', ');
    _beginning = _begin(
      consentBy: m.consented.values.toList(),
      notified: m.notified.values.toList(),
      consentIds: m.consented.keys.toList(),
      notifiedIds: m.notified.keys.toList(),
      started: m.consented.isEmpty ? null : (RecNoticeKind.consentGiven, names),
      serverChecked: serverChecked,
    );
  }

  /// 0) backend belgisi (`recording/start`; 409 — rozilik kutiladi);
  /// 1) "yozib olinmoqda" hammaga; 2) fayl ochiladi; 3) ovoz manbalari.
  /// Xabar yuborilmasa — yozuv boshlanmaydi. [serverChecked] — backend
  /// allaqachon "boshlandi" dedi.
  Future<void> _begin({
    required List<String> consentBy,
    required List<String> notified,
    List<String> consentIds = const [],
    List<String> notifiedIds = const [],
    (RecNoticeKind, String)? started,
    bool serverChecked = false,
  }) async {
    if (_ended || _disposed) return;
    _set(mine: const RecStarting());
    if (!serverChecked) {
      final server = await _serverStart();
      if (_ended || _disposed) {
        _resetConsent();
        _idle();
        return;
      }
      if (server is RecStartConsentRequired && me.isSeller) {
        final consented = {
          for (var i = 0; i < consentIds.length && i < consentBy.length; i++) consentIds[i]: consentBy[i],
        };
        final waiting = {
          for (final id in server.pendingUserIds)
            if (!_isMe(id) && !consented.containsKey(id) && room.peers.any((p) => p.identity == id)) id: _nameOf(id),
        };
        if (waiting.isNotEmpty) {
          final notifiedMap = {
            for (var i = 0; i < notifiedIds.length && i < notified.length; i++) notifiedIds[i]: notified[i],
          };
          _askServerConsent(waiting, consented: consented, notified: notifiedMap);
          return;
        }
        // Ro'yxatdagilar ma'lumot kanalida rozi bo'lgan (yoki xonada yo'q):
        // ilova hozircha serverga rozilik yubora olmaydi (backend savoli 1) —
        // yozuv telefonda davom etadi.
      }
    }
    if (_refusedLate != null) {
      // Server javobini kutayotganda ilovadagi mijoz kech rad etdi — "rec on" hali yuborilmagan.
      final name = _refusedLate!;
      _resetConsent();
      _idle();
      _notice(RecNoticeKind.consentRefused, name);
      return;
    }
    if (!await _tryPublish(RecOn(on: true, at: _ms()))) {
      _resetConsent();
      _idle();
      _notice(RecNoticeKind.notifyFailed);
      return;
    }
    if (_ended || _disposed) {
      unawaited(_tryPublish(RecOn(on: false, at: _ms())));
      _resetConsent();
      _idle();
      return;
    }
    if (_abortRefused()) return;
    final RecordingDraft draft;
    try {
      await recorder.idle.timeout(endStopLimit, onTimeout: () {});
      if (_abortRefused()) return;
      draft = await recorder.start(
        userId: me.userId,
        title: call.title,
        roomId: call.roomId.isEmpty ? null : call.roomId,
        callId: call.callId.isEmpty ? null : call.callId,
        role: me.isSeller ? RecorderRole.seller : RecorderRole.client,
        consentBy: consentBy,
        notified: notified,
        consentIds: consentIds,
        notifiedIds: notifiedIds,
      );
    } catch (_) {
      unawaited(_tryPublish(RecOn(on: false, at: _ms())));
      _resetConsent();
      _idle();
      _notice(RecNoticeKind.failed);
      return;
    }
    _activeId = draft.id;
    _activePath = draft.audio.path;
    _set(mine: RecRecording(startedAt: _clock.now()));
    // Boshlanayotganda kelgan kech javoblar: rad — yozuv darhol o'chiriladi;
    // rozilik — yon faylga. (Server belgisi rozilik tekshiruvi uchun avvalroq
    // qo'yilgan: uni olib tashlash yo'li hujjatlanmagan.)
    final late = _refusedLate;
    if (late != null) {
      _refusedLate = null;
      await _discardRefused(late);
      return;
    }
    if (_consentId != null) _pushConsent();
    recorder.setSources(room.audioSources());
    _sourcesTimer?.cancel();
    _sourcesTimer = Timer.periodic(sourcesEvery, (_) {
      if (_state.isRecording) recorder.setSources(room.audioSources());
    });
    _haptic(RecHaptic.medium);
    if (started != null) _notice(started.$1, started.$2);
    if (_ended) await (_stopping = _stopRecording());
  }

  /// Server (409) [waiting] dagilarning roziligini talab qildi: ular ilovadagi
  /// mijozlar — rozilik ularga qayta so'raladi (yangi so'rov, faqat ularga),
  /// 3 soniyalik "veb-saytdagi" taxmini qo'llanmaydi. Rozilik kelgach (ma'lumot
  /// kanalida yoki `call.recording_consent_updated`) `recording/start` qayta
  /// so'raladi; [askWindow] da javob bo'lmasa — boshlanmaydi.
  void _askServerConsent(
    Map<String, String> waiting, {
    required Map<String, String> consented,
    required Map<String, String> notified,
  }) {
    final id = _newConsentId();
    _serverRoundId = id;
    _seenTimer?.cancel();
    _consentAskedAt = _clock.now();
    _mineDeadline = _clock.now().add(askWindow);
    _set(
      mine: RecConsenting(
        id: id,
        waitingFor: waiting,
        left: askWindow.inSeconds,
        seen: {...consented.keys},
        consented: consented,
        notified: Map.of(notified)..removeWhere((k, _) => waiting.containsKey(k)),
      ),
    );
    _ensureTicker();
    unawaited(
      _tryPublish(
        ConsentAsk(id: id, at: _ms()),
        to: waiting.keys.toList(),
      ),
    );
  }

  /// "rec on" yuborilgach, lekin yozuvchi hali ochilmagan paytda kelgan kech
  /// rad etish: yozuv boshlanmaydi, "rec off" yuboriladi.
  bool _abortRefused() {
    final name = _refusedLate;
    if (name == null) return false;
    _refusedLate = null;
    unawaited(_tryPublish(RecOn(on: false, at: _ms())));
    _resetConsent();
    _idle();
    _notice(RecNoticeKind.consentRefused, name);
    return true;
  }

  void _resetConsent() {
    _consentId = null;
    _consentAskedAt = null;
    _consented = {};
    _notified = {};
    _refusedLate = null;
    _savedForConsent = null;
  }

  /// Avval ovoz to'xtaydi va fayl saqlanadi, keyin `on:false` (ulangan bo'lsa).
  Future<void> _stopRecording() async {
    if (_state.mine is! RecRecording) return;
    _set(mine: const RecStopping());
    _sourcesTimer?.cancel();
    MeetingRecording? rec;
    try {
      rec = await recorder.stop();
    } catch (_) {
      rec = null;
    }
    final path = _activePath;
    _activeId = null;
    final late = _refusedLate;
    if (late != null) {
      // To'xtatish paytida ilovadagi mijoz rad etdi: yozuv saqlanmaydi.
      _refusedLate = null;
      if (rec != null) await recorder.deleteSaved(me.userId, rec.id);
      _savedForConsent = null;
      _set(mine: const RecIdle());
      _serverStop();
      _notice(RecNoticeKind.refusedStopped, late);
      _haptic(RecHaptic.medium);
      _refresh();
      if (room.connected) await _tryPublish(RecOn(on: false, at: _ms()));
      return;
    }
    // Rozilik ma'lumoti [lateAnswerWindow] gacha qoladi: kech rad etish kelsa — o'chiriladi.
    _savedForConsent = _consentId == null ? null : rec;
    if (rec != null) {
      _set(
        mine: const RecIdle(),
        done: RecDone(recording: rec, path: path),
      );
    } else {
      _set(mine: const RecIdle());
      _notice(RecNoticeKind.tooShort);
    }
    _serverStop();
    _haptic(RecHaptic.medium);
    _refresh();
    if (room.connected) await _tryPublish(RecOn(on: false, at: _ms()));
  }

  /// Ilovadagi mijoz kech rad etdi: yozuv to'xtatilib, O'CHIRILADI.
  Future<void> _discardRefused(String name) async {
    if (_state.mine is! RecRecording) return;
    _set(mine: const RecStopping());
    _sourcesTimer?.cancel();
    MeetingRecording? kept;
    try {
      kept = await recorder.stop(discard: true);
    } catch (_) {}
    // Yozuvchi baribir saqlagan bo'lsa (poyga) — o'chiriladi.
    if (kept != null) await recorder.deleteSaved(me.userId, kept.id);
    _activeId = null;
    _resetConsent();
    _set(mine: const RecIdle());
    _serverStop();
    _notice(RecNoticeKind.refusedStopped, name);
    _refresh();
    if (room.connected) await _tryPublish(RecOn(on: false, at: _ms()));
  }

  /// Ilovadagi mijoz yozuv saqlangach (o'z kartasi muddatida) rad etdi:
  /// saqlangan fayl o'chiriladi, "Saqlandi" kartasi yopiladi.
  Future<void> _deleteRefused(MeetingRecording saved, String name) async {
    _savedForConsent = null;
    final ok = await recorder.deleteSaved(me.userId, saved.id);
    if (_disposed) return;
    if (ok && _state.done?.recording.id == saved.id) _set(clearDone: true);
    _notice(ok ? RecNoticeKind.refusedDeleted : RecNoticeKind.refusedDeleteFailed, name);
  }

  /// Yozuvchi o'zi to'xtadi (4 soat, xotira, ovoz yo'q, yozish xatosi).
  void _onRecorderEvent(RecorderEvent e) {
    if (_disposed || e.id != _activeId || _state.mine is! RecRecording) return;
    final (MeetingRecording?, RecNoticeKind)? auto = switch (e) {
      RecorderLimit(:final recording) => (recording, RecNoticeKind.limit),
      RecorderDiskFull(:final recording) => (recording, RecNoticeKind.diskFull),
      RecorderNoAudio() => (null, RecNoticeKind.noAudio),
      RecorderFailed(:final recording) => (recording, RecNoticeKind.failed),
      _ => null,
    };
    if (auto == null) return;
    final path = _activePath;
    _activeId = null;
    _sourcesTimer?.cancel();
    final rec = auto.$1;
    // Rozilik ma'lumoti [lateAnswerWindow] gacha qoladi (kech rad etish — o'chiriladi).
    _savedForConsent = _consentId == null ? null : rec;
    _set(
      mine: const RecIdle(),
      done: rec == null ? null : RecDone(recording: rec, path: path),
    );
    _serverStop();
    _notice(auto.$2);
    _refresh();
    if (room.connected) unawaited(_tryPublish(RecOn(on: false, at: _ms())));
  }
}
