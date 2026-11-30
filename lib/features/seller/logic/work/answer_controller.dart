import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/offers_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/waiting_orders.dart';

/// Yangi buyurtmaga javob (qabul / rad etish) — BITTA amal (2026-11-20):
/// bosh sahifadagi qaror kartasi, Buyurtmalar tabi va buyurtma sahifasi shu
/// yerdan javob beradi, natija hamma joyda bir xil ko'rinadi ([AnswerState]).
///
/// Qoidalar (avvalgi `offersProvider` va `sellerOrderProvider` dagidek, aynan):
/// - yo'l: `POST /orders/{id}/accept`, `POST /orders/{id}/decline`
///   `{reason_code, reason_text?, reason, note?}` (taklif ham, marketplace
///   biriktirishi ham — web `OrderActions`);
/// - `assignment_response_deadline_expired` — [AnswerOutcome.expired]; 409 —
///   [AnswerOutcome.taken] (boshqa ijrochi oldi); 403 — [AnswerOutcome.forbidden]
///   (sababi [AnswerState.errors] da);
/// - [answerErrorCodes] va boshqa xatolar chaqiruvchiga tashlanadi (oyna
///   ichida ko'rsatiladi);
/// - har javobdan keyin (xato bo'lsa ham) kabinet qayta o'qiladi
///   ([refreshWaitingOrders]): "Buyurtmalar" nishoni va javob muddati Live
///   Activity'si darhol yangilanadi.
///
/// Kim javob bera oladi — chaqiruvchi tekshiradi: takliflar `canAnswerOffers`,
/// marketplace biriktirishlari `canAnswerAssignments` (`work_sections.dart`).
///
/// Qaytarib olingan buyurtmalar (2026-11-21, MOBILE §8: call-markaz
/// buyurtmani boshqa advokatga o'tkazdi — `marketplace.assignment_revoked`)
/// ham shu yerda ([AnswerState.revoked]): "Yangi" ro'yxat, bosh sahifadagi
/// karta, Buyurtmalar nishoni, javob muddati oroli, yangi buyurtma oynasi va
/// javob oynalari bitta belgini o'qiydi — kabinet qayta o'qilishini kutmasdan.
/// Belgini hodisa kuzatuvchilari qo'yadi ([AnswerController.revoke]); o'sha
/// buyurtma yana shu advokatga biriktirilsa (`assignment_received`) —
/// olinadi ([AnswerController.clearRevoke]).
final answerProvider = NotifierProvider<AnswerController, AnswerState>(AnswerController.new);

/// Xato bo'lsa ham javob natijasiga aylanmaydigan, matni oynada ko'rsatiladigan
/// kodlar (web `OrderActions`).
const answerErrorCodes = {'assignment_not_accepting', 'assignment_not_declinable', 'decline_reason_required'};

/// Javob natijasi.
enum AnswerOutcome {
  accepted,
  declined,

  /// Boshqa ijrochi oldi (409) — karta navbatdan olinadi.
  taken,

  /// Javob muddati tugadi (`assignment_response_deadline_expired`) — buyurtmani
  /// operator boshqaradi.
  expired,

  /// 403: bu hisob javob bera olmaydi — tugmalar yashiriladi, sababi ko'rinadi.
  forbidden,
}

/// [e] javob natijasiga aylanadimi (muddat tugadi, boshqasi oldi, ruxsat
/// yo'q); null — boshqa xato (chaqiruvchiga tashlanadi). Tartib web
/// `OrderActions` dagidek: muddat → oynadagi kodlar → 409 → 403.
AnswerOutcome? answerOutcomeOf(ApiError e) {
  final code = e.errorCode;
  if (code == 'assignment_response_deadline_expired') return AnswerOutcome.expired;
  if (answerErrorCodes.contains(code)) return null;
  if (e.isConflict) return AnswerOutcome.taken;
  if (e.isForbidden) return AnswerOutcome.forbidden;
  return null;
}

/// Javob natijalari (buyurtma id → natija) va so'rov ketayotganlari.
///
/// Natija javob paytidagi muddat ([deadlines]) bilan saqlanadi: o'sha
/// buyurtma keyin YANA javob kutish holatiga qaytsa (operator qayta
/// yuborgan, 409 dan keyin qayta biriktirilgan — yangi muddat bilan), eski
/// natija unga qo'llanmaydi ([outcomeOf] `deadline` bilan). [answeredAt] —
/// javob vaqti: navbatda javob berilgan karta faqat [answeredGrace] davomida
/// turadi (`buildAnswerQueue`).
class AnswerState {
  const AnswerState({
    this.outcomes = const {},
    this.errors = const {},
    this.busy = const {},
    this.answeredAt = const {},
    this.deadlines = const {},
    this.revoked = const {},
    this.revokedDeadlines = const {},
  });

  final Map<String, AnswerOutcome> outcomes;

  /// Natijaga aylangan xato (muddat, 409, 403) — 403 sababi va eski UI uchun.
  final Map<String, ApiError> errors;

  /// So'rovi ketayotgan buyurtmalar (tugmalar aylanadi, qayta bosilmaydi).
  final Set<String> busy;

  /// Javob vaqti (UTC).
  final Map<String, DateTime> answeredAt;

  /// Javob paytidagi javob muddati (null — muddatsiz yoki noma'lum).
  final Map<String, DateTime?> deadlines;

  /// Shu advokatdan qaytarib olingan buyurtmalar (`assignment_revoked`):
  /// id → qaytarib olingan vaqt (backend `revoked_at`, bo'lmasa hodisa
  /// kelgan payt; UTC).
  final Map<String, DateTime> revoked;

  /// Qaytarib olingan paytdagi javob muddati (null — noma'lum): buyurtma
  /// keyin yangi muddat bilan qaytsa (qayta biriktirildi, hodisasi
  /// o'tkazib yuborilgan bo'lsa ham) — eski belgi qo'llanmaydi ([isRevoked]).
  final Map<String, DateTime?> revokedDeadlines;

  /// [id] qaytarib olinganmi. [deadline] — ma'lumotdagi hozirgi javob
  /// muddati: qaytarib olingandagi muddat ham, u ham ma'lum va ular
  /// [sameDeadline] dan ko'proq farq qilsa — bu yangi biriktirish (belgi
  /// eskirgan).
  bool isRevoked(String id, {DateTime? deadline}) {
    if (!revoked.containsKey(id)) return false;
    final was = revokedDeadlines[id];
    return deadline == null || was == null || was.difference(deadline).abs() < sameDeadline;
  }

  /// [id] natijasi; [deadline] — ma'lumotdagi hozirgi javob muddati: javob
  /// boshqa muddatga berilgan bo'lsa (buyurtma qaytadan javob kutyapti) — null.
  AnswerOutcome? outcomeOf(String id, {DateTime? deadline}) => isStale(id, deadline) ? null : outcomes[id];

  /// Natija eskirganmi: javob berilgan muddat ham, hozirgisi ham ma'lum va ular
  /// [sameDeadline] dan ko'proq farq qiladi (qayta biriktirishda muddat yangi;
  /// o'sha biriktirishning qayta o'qilgan vaqti esa soniya ulushigacha farq
  /// qilishi mumkin — u eskirgan hisoblanmaydi).
  bool isStale(String id, DateTime? deadline) {
    final was = deadlines[id];
    return deadline != null && was != null && was.difference(deadline).abs() >= sameDeadline;
  }

  /// Shu oraliqdagi ikki muddat — bitta biriktirish.
  static const sameDeadline = Duration(minutes: 1);

  /// 403 sababi (javob berib bo'lmaydi), bo'lmasa null.
  ApiError? forbiddenOf(String id, {DateTime? deadline}) =>
      outcomeOf(id, deadline: deadline) == AnswerOutcome.forbidden ? errors[id] : null;

  bool isBusy(String id) => busy.contains(id);

  AnswerState copyWith({
    Map<String, AnswerOutcome>? outcomes,
    Map<String, ApiError>? errors,
    Set<String>? busy,
    Map<String, DateTime>? answeredAt,
    Map<String, DateTime?>? deadlines,
    Map<String, DateTime>? revoked,
    Map<String, DateTime?>? revokedDeadlines,
  }) => AnswerState(
    outcomes: outcomes ?? this.outcomes,
    errors: errors ?? this.errors,
    busy: busy ?? this.busy,
    answeredAt: answeredAt ?? this.answeredAt,
    deadlines: deadlines ?? this.deadlines,
    revoked: revoked ?? this.revoked,
    revokedDeadlines: revokedDeadlines ?? this.revokedDeadlines,
  );
}

/// Javob berilgan karta navbatda (bosh sahifa, "Yangi") shuncha turadi —
/// natijasi ko'rinsin, keyin ketadi (Live Activity'dagi "Javob berildi" kabi).
const answeredGrace = Duration(seconds: 30);

class AnswerController extends Notifier<AnswerState> {
  /// Ketayotgan so'rovlar: bitta buyurtmaga ikki joydan (bosh sahifa va
  /// Buyurtmalar) bir vaqtda bosilsa — bitta so'rov, bitta natija.
  final _inFlight = <String, Future<AnswerOutcome>>{};

  /// Hisob almashganda oshadi: oldingi hisobning kech kelgan javobi yangisiga yozilmaydi.
  int _gen = 0;

  @override
  AnswerState build() {
    // Boshqa hisobga (chiqib, boshqasi kirsa) eski natijalar o'tmasin.
    ref.watch(sessionProvider.select((s) => s.user?.id));
    _gen++;
    _inFlight.clear();
    return const AnswerState();
  }

  /// Qabul qilish. Natija qaytadi; [answerErrorCodes] va boshqa xatolar tashlanadi.
  /// [deadline] — kartadagi javob muddati (natija shu muddatga bog'lanadi).
  Future<AnswerOutcome> accept(String orderId, {DateTime? deadline}) =>
      _answer(orderId, AnswerOutcome.accepted, deadline, (repo) => repo.accept(orderId));

  /// Rad etish: sabab kodi (`DeclineReasons`) va izoh (`other` uchun majburiy —
  /// oyna tekshiradi).
  Future<AnswerOutcome> decline(String orderId, {required String reasonCode, String note = '', DateTime? deadline}) =>
      _answer(
        orderId,
        AnswerOutcome.declined,
        deadline,
        (repo) => repo.decline(orderId, reasonCode: reasonCode, note: note),
      );

  /// Natijaga aylangan xato (eski buyurtma kartasi xatoni o'zi talqin qiladi).
  ApiError? errorOf(String orderId) => state.errors[orderId];

  /// Buyurtma shu advokatdan qaytarib olindi (`assignment_revoked`). [at] —
  /// backend `revoked_at` (bo'lmasa hozir); [deadline] — o'sha paytdagi javob
  /// muddati (ma'lum bo'lsa). Takror chaqiruv belgini o'zgartirmaydi.
  void revoke(String orderId, {DateTime? at, DateTime? deadline}) {
    final id = orderId.trim();
    if (id.isEmpty || !ref.mounted || state.revoked.containsKey(id)) return;
    state = state.copyWith(
      revoked: {...state.revoked, id: (at ?? DateTime.now()).toUtc()},
      revokedDeadlines: {...state.revokedDeadlines, id: deadline?.toUtc()},
    );
  }

  /// Buyurtma yana shu advokatga biriktirildi (`assignment_received`) —
  /// belgi olinadi.
  void clearRevoke(String orderId) {
    final id = orderId.trim();
    if (!ref.mounted || !state.revoked.containsKey(id)) return;
    state = state.copyWith(
      revoked: {...state.revoked}..remove(id),
      revokedDeadlines: {...state.revokedDeadlines}..remove(id),
    );
  }

  /// [AnswerState.isRevoked] joriy holat uchun.
  bool isRevoked(String orderId, {DateTime? deadline}) => state.isRevoked(orderId, deadline: deadline);

  Future<AnswerOutcome> _answer(
    String id,
    AnswerOutcome ok,
    DateTime? deadline,
    Future<void> Function(OffersRepository repo) call,
  ) {
    final running = _inFlight[id];
    if (running != null) return running;
    final future = _send(id, ok, deadline, call);
    _inFlight[id] = future;
    return future.whenComplete(() {
      if (identical(_inFlight[id], future)) _inFlight.remove(id);
    });
  }

  Future<AnswerOutcome> _send(
    String id,
    AnswerOutcome ok,
    DateTime? deadline,
    Future<void> Function(OffersRepository repo) call,
  ) async {
    final gen = _gen;
    _setBusy(id, true, gen);
    try {
      await call(ref.read(offersRepositoryProvider));
      _mark(id, ok, gen, deadline: deadline);
      return ok;
    } on ApiError catch (e) {
      final outcome = answerOutcomeOf(e);
      if (outcome == null) rethrow;
      _mark(id, outcome, gen, error: e, deadline: deadline);
      return outcome;
    } finally {
      _setBusy(id, false, gen);
      // Kabinetdagi yangi buyurtmalar ("Buyurtmalar" nishoni) va javob muddati Live Activity'si.
      refreshWaitingOrders(ref);
    }
  }

  void _setBusy(String id, bool on, int gen) {
    if (!ref.mounted || gen != _gen) return;
    final busy = {...state.busy};
    on ? busy.add(id) : busy.remove(id);
    state = state.copyWith(busy: busy);
  }

  void _mark(String id, AnswerOutcome outcome, int gen, {ApiError? error, DateTime? deadline}) {
    if (!ref.mounted || gen != _gen) return;
    final errors = {...state.errors};
    error == null ? errors.remove(id) : errors[id] = error;
    state = state.copyWith(
      outcomes: {...state.outcomes, id: outcome},
      errors: errors,
      answeredAt: {...state.answeredAt, id: DateTime.now().toUtc()},
      deadlines: {...state.deadlines, id: deadline},
    );
  }
}
