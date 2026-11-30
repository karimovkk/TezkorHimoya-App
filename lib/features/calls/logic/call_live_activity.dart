import 'dart:async';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';

/// Qo'ng'iroq Live Activity'sining id'si: sessiya, u bo'lmasa LiveKit xonasi.
String callLiveRefId(CallSession session) => session.sessionId.isNotEmpty ? session.sessionId : session.room;

/// Live Activity'ning o'zgarmas qismi. `route` bo'sh: bosilganda ilova
/// qayerda bo'lsa o'sha joyda ochiladi — qo'ng'iroq ekrani o'sha yerda.
/// Ilova yangilashni to'xtatsa (yopilib qoldi) — `staleAt` da "Aloqa uzildi".
LiveHeader callLiveHeader(AppLocalizations l, CallSession session) => LiveHeader(
  kind: LiveKind.call,
  refId: callLiveRefId(session),
  appName: l.commonAppName,
  headline: l.callsTitle,
  staleText: l.callsLost,
);

/// Qo'ng'iroq holati → Live Activity holati (bosqich kalitlari
/// `TezkorActivityAttributes` da). null — ko'rsatilmaydi: qo'ng'iroq tugagan
/// yoki ulanib bo'lmagan, Live Activity yopiladi.
///
/// Sarlavha — suhbatdoshning ismi (bo'lmasa sessiya nomi). Davomiylik
/// ekrandagi kabi ulangan vaqtdan, qayta ulanishda ham to'xtamaydi.
///
/// Vaqti cheklangan uchrashuvda ([clock]) — teskari sanoq (`endsAt`, "qoldi");
/// pauzada sanoq qotadi (`pausedAt`, "to'xtatildi"). Tizim sanoqni o'zi
/// yuritadi — ilova har soniyada yangilamaydi.
LiveContent? callLiveContent(
  AppLocalizations l,
  CallSession session,
  CallViewState s, {
  CallClock clock = CallClock.none,
  DateTime? now,
}) {
  final person = s.peers.map((p) => p.name.trim()).firstWhere((n) => n.isNotEmpty, orElse: () => '');
  final named = session.title.trim();
  final title = person.isNotEmpty ? person : (named.isNotEmpty ? named : l.callsTitle);
  final muted = s.phase == CallPhase.live && !s.micOn;
  // Ekrandagi belgi kabi siyosatdan (`videoAllowed`, `call_type` emas: express
  // qo'ng'irog'i audio sessiya ochadi), yoki kimdir kamerani yoqqan.
  final video = s.videoAllowed || s.camOn || s.peers.any((p) => p.video != null);
  final talking = s.phase == CallPhase.live || s.phase == CallPhase.reconnecting;
  DateTime? endsAt;
  DateTime? pausedAt;
  var timerLabel = '';
  if (talking && clock.timed) {
    if (clock.paused) {
      pausedAt = clock.pausedSince ?? now ?? DateTime.now();
      endsAt = pausedAt.add(Duration(seconds: clock.frozenLeft));
      timerLabel = l.callRoomLivePaused;
    } else if (clock.endsAt != null) {
      endsAt = clock.endsAt;
      timerLabel = l.callRoomLiveLeft;
    }
  }
  LiveContent content(String phase, String subtitle, {DateTime? startedAt}) => LiveContent(
    phase: phase,
    title: title,
    subtitle: subtitle,
    person: person,
    startedAt: startedAt,
    endsAt: endsAt,
    pausedAt: pausedAt,
    timerLabel: timerLabel,
    muted: muted,
    video: video,
  );
  final live = pausedAt != null
      ? l.callRoomPausedShort
      : (muted ? l.callsMicOff : (video ? l.callsLiveVideo : l.callsLiveAudio));
  return switch (s.phase) {
    CallPhase.connecting => content('connecting', l.callsConnecting),
    CallPhase.waiting => content('ringing', session.isCaller ? l.callsRinging : l.callsWaitingOthers),
    CallPhase.live => content('live', live, startedAt: s.startedAt),
    CallPhase.reconnecting => content('reconnecting', l.callsReconnecting, startedAt: s.startedAt),
    CallPhase.ended || CallPhase.failed => null,
  };
}

/// Qo'ng'iroq ekranining Live Activity'si (iOS: Dynamic Island va ekran
/// qulfi; boshqa platformalarda xizmat jim).
///
/// Ekran holatni [sync] ga provider tinglovchisidan beradi: ilova fonda
/// bo'lganda kadr (`build`) yo'q, Live Activity esa aynan shunda kerak.
/// Bir lahzadagi bir nechta o'zgarish bitta yangilanishga yig'iladi, bir xil
/// holat qayta yuborilmaydi, so'rovlar ketma-ket ketadi (yopish ochishdan
/// oldin o'tib ketmasin).
///
/// Vaqti cheklangan uchrashuvning qolgan vaqti — [setClock] (qolgan vaqt
/// moduli beradi; [of] orqali topadi).
///
/// Yurak urishi: ochiq Live Activity har [heartbeat] da `staleAt` ni
/// [staleAfter] oldinga suradi. Ilova yopilib qolsa (yangilanish to'xtasa),
/// tizim `staleAt` da uni eskirgan deb belgilaydi va "Aloqa uzildi"
/// ([LiveHeader.staleText]) chiqadi — qotib qolgan "jonli" qo'ng'iroq
/// ko'rinmaydi.
///
/// Tugagan yoki ulanib bo'lmagan qo'ng'iroqda va [dispose] da darhol
/// yopiladi; "Qayta urinish"da yana ochiladi.
class CallLiveActivity {
  CallLiveActivity(this._service, this.session, {DateTime Function()? now}) : _now = now ?? DateTime.now {
    _bySession[session] = this;
  }

  /// Bir nechta Live Activity bo'lsa, qo'ng'iroq orolda birinchi turadi.
  static const relevance = 100.0;

  /// Yurak urishi oralig'i.
  static const heartbeat = Duration(seconds: 60);

  /// Ilova yangilamay qo'ysa, shuncha vaqtdan keyin "Aloqa uzildi".
  static const staleAfter = Duration(seconds: 150);

  /// Sessiya obyekti → uning Live Activity'si (zaif havola — xotirada qolmaydi).
  static final _bySession = Expando<CallLiveActivity>('callLiveActivity');

  /// [session] qo'ng'iroqining Live Activity'si (yo'q yoki yopilgan — null).
  static CallLiveActivity? of(CallSession session) => _bySession[session];

  final LiveActivityService _service;
  final CallSession session;
  final DateTime Function() _now;

  LiveHeader? _header;
  AppLocalizations? _l;
  CallViewState? _state;
  CallClock _clock = CallClock.none;

  /// Ko'rsatilishi kerak bo'lgan holat (null — yopiq bo'lsin).
  LiveContent? _want;

  /// Oxirgi yuborilgan holat (null — yopiq).
  LiveContent? _sent;

  /// Live Activity ochilgan: keyingilari faqat yangilanadi — foydalanuvchi
  /// uni ekran qulfidan surib yopgan bo'lsa, qayta ochilmaydi.
  bool _open = false;
  bool _scheduled = false;
  bool _busy = false;
  bool _disposed = false;
  Timer? _beat;
  bool _beatDue = false;

  String get refId => callLiveRefId(session);

  /// Joriy qolgan vaqt (testlar uchun).
  CallClock get clock => _clock;

  /// Qo'ng'iroqning yangi holati (matnlar joriy tilda).
  void sync(AppLocalizations l, CallViewState s) {
    if (_disposed) return;
    _l = l;
    _state = s;
    _header = callLiveHeader(l, session);
    _recompute();
  }

  /// Vaqti cheklangan uchrashuvning qolgan vaqti (pauza, uzaytirish).
  void setClock(CallClock clock) {
    if (_disposed || clock == _clock) return;
    _clock = clock;
    _recompute();
  }

  /// Ekran yopildi: Live Activity darhol yo'qoladi, keyingi [sync] lar
  /// e'tiborsiz qoldiriladi.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (identical(_bySession[session], this)) _bySession[session] = null;
    _stopBeat();
    _want = null;
    _schedule();
  }

  void _recompute() {
    final l = _l;
    final s = _state;
    if (l == null || s == null) return;
    _want = callLiveContent(l, session, s, clock: _clock, now: _now());
    _schedule();
  }

  void _schedule() {
    if (_scheduled || _busy) return;
    _scheduled = true;
    scheduleMicrotask(() => unawaited(_flush()));
  }

  DateTime _staleAt() => _now().add(staleAfter);

  void _startBeat() {
    _beat ??= Timer.periodic(heartbeat, (_) {
      if (_disposed || !_open) return;
      _beatDue = true;
      _schedule();
    });
  }

  void _stopBeat() {
    _beat?.cancel();
    _beat = null;
    _beatDue = false;
  }

  Future<void> _flush() async {
    _scheduled = false;
    _busy = true;
    try {
      // Kutish paytida kelgan holatlardan faqat oxirgisi yuboriladi.
      while (_want != _sent || (_beatDue && _open && _want != null)) {
        final want = _want;
        _beatDue = false;
        _sent = want;
        if (want == null) {
          _stopBeat();
          _open = false;
          await _service.end(LiveKind.call, refId, dismissAfter: Duration.zero);
        } else if (_open) {
          await _service.update(LiveKind.call, refId, want, staleAt: _staleAt(), relevance: relevance);
          // Foydalanuvchi surib yopgan — yurak urishi ham to'xtaydi.
          if (_service.errorOf(LiveKind.call, refId) == LiveError.gone) _stopBeat();
        } else {
          _open = await _service.show(_header!, want, staleAt: _staleAt(), relevance: relevance);
          if (_open && !_disposed) _startBeat();
        }
      }
    } finally {
      _busy = false;
    }
  }
}
