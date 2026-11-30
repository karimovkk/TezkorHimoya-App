import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_content.dart';

/// Tezkor advokat so'rovlarining Live Activity'si (iOS: Dynamic Island va
/// ekran qulfi). Holat — kuzatilayotgan so'rov id'lari. Ilova bo'yi tirik
/// turadi (autoDispose emas).
///
/// - [track] — so'rov yaratilganda va tafsilot sahifasida: faol so'rov
///   ko'rsatiladi (yo'q bo'lsa ochiladi), yakuniysi yopiladi.
/// - `/ws/users/me` dagi `urgent_advokat.*` hodisalari (~300 ms dan keyin)
///   va socket qayta ulanganda kuzatilayotgan so'rovlar qayta olinadi va
///   yangilanadi; yakunlangani yopiladi: bajarildi — baholash oynasi
///   (`rating.deadline_at`) tugaguncha, oyna noma'lum bo'lsa 10 daqiqa;
///   bekor qilindi — 2 daqiqa ekran qulfida qoladi.
/// - Belgilangan uchrashuv: vaqti kelganda (`staleAt`) ilova yangilamasa ham
///   "Uchrashuv vaqti keldi" va "Kirish" tugmasi. iOS 26+: uchrashuv
///   [scheduleBeyond] dan uzoq bo'lsa, orol uchrashuvdan [scheduleLead] oldin
///   tizimning o'zi ochadi (alert bilan, push'siz); iOS 26 dan pastda —
///   darhol sanoq.
/// - Tugma yoki til o'zgarsa orol qayta yaratiladi (sarlavha qismi
///   yangilanmaydi) — faqat ilova ekranda; fonda — mavjud orol yangilanadi,
///   qayta yaratish ilova qaytganda.
/// - [resume] — ilova qayta ochilganda ochiq Live Activity'larni davom
///   ettiradi (faqat mijoz uchun).
/// - Alert faqat holat oldinga siljiganda ([urgentLiveAlert]).
///
/// Chiqishda Live Activity'larni ilova o'zi yopadi (`endAll`); bu yerda
/// foydalanuvchi almashsa faqat kuzatuv to'xtaydi.
final urgentLiveActivityProvider = NotifierProvider<UrgentLiveActivity, Set<String>>(UrgentLiveActivity.new);

class UrgentLiveActivity extends Notifier<Set<String>> {
  UrgentLiveActivity({DateTime Function()? now, bool Function()? foreground})
    : _now = now ?? DateTime.now,
      _foreground = foreground ?? _appVisible;

  static const debounce = Duration(milliseconds: 300);

  /// Bir nechta Live Activity bo'lsa: qo'ng'iroqdan (100) keyin.
  static const relevance = 80.0;

  /// Yakuniy holat ekran qulfida qancha turadi (bajarilganda — baholash
  /// oynasi noma'lum yoki yopiq bo'lsa).
  static const doneDismiss = Duration(minutes: 10);
  static const cancelledDismiss = Duration(minutes: 2);

  /// Baholash oynasigacha turish chegaralari (iOS ekran qulfida ko'pi bilan
  /// 4 soat ushlaydi).
  static const minRateDismiss = Duration(minutes: 1);
  static const maxRateDismiss = Duration(hours: 4);

  /// iOS 26+: orol uchrashuvdan shuncha oldin o'zi ochiladi.
  static const scheduleLead = Duration(minutes: 10);

  /// Uchrashuv shundan uzoq bo'lsa — rejalashtiriladi; yaqinroq — darhol sanoq.
  static const scheduleBeyond = Duration(hours: 1);

  final DateTime Function() _now;
  final bool Function() _foreground;

  /// Oxirgi ko'rsatilgan holat (alert uchun).
  final _phases = <String, String>{};

  /// Yaratish javobidan ma'lum bo'lgan express/YTH so'rovlar.
  final _onDuty = <String>{};

  /// Shu sessiyada yopilganlar: ikki marta yopilmaydi va eski (faol)
  /// ma'lumot bilan qayta ochilmaydi.
  final _ended = <String>{};

  /// Oxirgi ma'lum yozuvlar (til almashganda orolni qayta yaratish uchun).
  final _requests = <String, UrgentRequest>{};

  /// Ochiq orolning sarlavha imzosi (til va tugma); yo'q — noma'lum (ilova
  /// oldin ochib qoldirgan orol).
  final _sigs = <String, String>{};

  /// iOS 26+ rejalashtirilgan orollar: id → uchrashuv vaqti.
  final _planned = <String, DateTime>{};

  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;
  Timer? _debounce;
  Future<void>? _refreshing;
  bool _again = false;

  LiveActivityService get _live => ref.read(liveActivityProvider);
  AppLocalizations get _l => lookupAppLocalizations(ref.read(localeProvider));
  String get _lang => ref.read(localeProvider).toLanguageTag();

  static String? _clientOf(SessionState s) => s.isSignedIn && s.isClient ? s.user!.id : null;

  @override
  Set<String> build() {
    _phases.clear();
    _onDuty.clear();
    _ended.clear();
    _requests.clear();
    _sigs.clear();
    _planned.clear();
    ref.listen(sessionProvider.select(_clientOf), (previous, next) {
      if (previous != next) _reset();
    });
    // Til almashdi: sarlavha qismi yangilanmaydi — orollar qayta yaratiladi.
    ref.listen(localeProvider, (previous, next) {
      // Birinchi qiymat (til endi yuklandi) — almashish emas.
      if (previous != null && previous != next) unawaited(_relocalize());
    }, weak: true);
    ref.onDispose(_unlisten);
    return const {};
  }

  /// So'rov Live Activity'da kuzatilyaptimi.
  bool isTracked(String id) => state.contains(id);

  /// Faol so'rovni ko'rsatadi (yo'q bo'lsa ochadi — ilova ekranda bo'lishi
  /// shart), yakuniysini yopadi. [onDuty] — express/YTH (yaratish javobidagi
  /// `immediate_call`): navbatda turganda "navbatchi advokat kutilmoqda".
  Future<void> track(UrgentRequest r, {bool onDuty = false}) async {
    if (r.id.isEmpty) return;
    if (onDuty) _onDuty.add(r.id);
    await _apply(r, create: true);
  }

  /// Ilova qayta ochilganda (yoki kirgandan keyin): ochiq (va rejalashtirilgan)
  /// `urgent` Live Activity'larni oladi, so'rovlarni qayta so'rab yangilaydi
  /// yoki yopadi va kuzatishni davom ettiradi. Mijoz bo'lmasa hech narsa
  /// qilmaydi.
  Future<void> resume() async {
    if (!_signedInClient) return;
    final active = await _live.active();
    if (!ref.mounted || !_signedInClient) return;
    final ids = {
      for (final a in active)
        if (a.kind == LiveKind.urgent && !_ended.contains(a.refId)) a.refId,
    };
    // Ekran qulfidan surib yopilganlari (yoki tizim tugatgani) kuzatilmaydi.
    for (final id in state.where((id) => !ids.contains(id)).toList()) {
      _unwatch(id);
    }
    if (ids.isEmpty) return;
    state = Set.unmodifiable({...state, ...ids});
    _listen();
    await refresh();
  }

  /// Kuzatilayotgan so'rovlarni qayta so'raydi va Live Activity'ni yangilaydi.
  /// Bir vaqtda bitta; davomida chaqirilsa — tugagach yana bir marta.
  Future<void> refresh() async {
    final running = _refreshing;
    if (running != null) {
      _again = true;
      await running;
      return;
    }
    final done = Completer<void>();
    _refreshing = done.future;
    try {
      do {
        _again = false;
        await _refreshOnce();
      } while (_again && ref.mounted);
    } finally {
      _refreshing = null;
      done.complete();
    }
  }

  bool get _signedInClient {
    final s = ref.read(sessionProvider);
    return s.isSignedIn && s.isClient;
  }

  Future<void> _refreshOnce() async {
    final ids = state.toList();
    if (ids.isEmpty) return;
    final live = _live;
    final got = await _fetch(ids);
    for (final id in ids) {
      if (!ref.mounted) return;
      if (!state.contains(id)) continue;
      final r = got.found[id];
      if (r != null) {
        await _apply(r, create: false);
      } else if (got.gone.contains(id)) {
        // So'rov bu mijozga endi ko'rinmaydi — darhol yopiladi.
        _ended.add(id);
        await live.end(LiveKind.urgent, id);
        if (ref.mounted) _unwatch(id);
      }
    }
  }

  /// `/me` ro'yxati (to'liq yozuvlar), unda yo'qlari — `GET /{id}`.
  /// Ikkalasida ham yo'q (403/404/410) bo'lsa — [gone]. Tarmoq xatosida
  /// yozuv o'tkazib yuboriladi (keyingi hodisada qayta urinadi).
  Future<({Map<String, UrgentRequest> found, Set<String> gone})> _fetch(List<String> ids) async {
    final repo = ref.read(urgentRepositoryProvider);
    final found = <String, UrgentRequest>{};
    final gone = <String>{};
    var listed = false;
    try {
      for (final r in await repo.mine()) {
        if (ids.contains(r.id)) found[r.id] = r;
      }
      listed = true;
    } on ApiError {
      // Bittalab urinib ko'ramiz.
    }
    for (final id in ids) {
      if (found.containsKey(id)) continue;
      try {
        final r = await repo.request(id);
        if (r.id == id) found[id] = r;
      } on ApiError catch (e) {
        if (listed && const {403, 404, 410}.contains(e.status)) gone.add(id);
      }
    }
    return (found: found, gone: gone);
  }

  /// [create] — yo'q bo'lsa ochish (`show`), aks holda faqat bor bo'lsa
  /// yangilash (`update`; foydalanuvchi yopgan bo'lsa qayta ochilmaydi).
  Future<void> _apply(UrgentRequest r, {required bool create}) async {
    if (_ended.contains(r.id)) return;
    _requests[r.id] = r;
    final l = _l;
    final now = _now();
    final content = urgentLiveContent(l, r, now: now, onDuty: _onDuty.contains(r.id));
    if (UrgentLivePhase.isFinal(content.phase)) return _finish(r, content, now);
    final alert = urgentLiveAlert(_phases[r.id], content);
    _phases[r.id] = content.phase;
    final enter = urgentLiveEnters(content.phase);
    final header = urgentLiveHeader(l, r.id, enter: enter);
    final sig = '$_lang|$enter';
    final staleAt = urgentLiveStaleAt(r, content);
    final live = _live;
    bool gone() => !ref.mounted || _ended.contains(r.id);

    // iOS 26+: uzoq uchrashuv — orolni uchrashuvdan oldin tizimning o'zi ochadi.
    final startAt = _planStart(r, content, now);
    if (startAt != null && _foreground() && await live.scheduleSupported()) {
      if (gone()) return;
      if (_planned[r.id] == r.scheduledAt && _sigs[r.id] == sig) return _watch(r.id);
      // Ko'rinib turgani (yoki eski rejasi) o'rniga — yangi reja.
      await live.end(LiveKind.urgent, r.id);
      final ok = await live.schedule(
        header,
        content,
        startAt: startAt,
        alert: urgentLiveSoonAlert(l, r, minutes: scheduleLead.inMinutes),
        staleAt: staleAt,
        relevance: relevance,
      );
      if (gone()) return;
      if (ok) {
        _planned[r.id] = r.scheduledAt!;
        _sigs[r.id] = sig;
        return _watch(r.id);
      }
      // Rejalashtirib bo'lmadi (chegara) — darhol sanoq.
      _planned.remove(r.id);
      _sigs.remove(r.id);
      create = true;
    }

    final visible = _foreground();
    final known = _sigs[r.id];
    // Sarlavha eskirgan (til yoki tugma o'zgardi). Ilova oldin ochib
    // qoldirgan orolniki noma'lum — tugma kerak bo'lsagina qayta yaratiladi.
    final outdated = known == null ? enter && !create : known != sig;
    final planned = _planned.containsKey(r.id);
    // Qayta yaratish yoki rejalashtirilgani o'rniga darhol — faqat ilova ekranda.
    final recreate = (outdated || planned) && visible;
    final bool ok;
    final bool fresh;
    if (recreate) {
      // Foydalanuvchi surib yopgan (yoki tizim tugatgan) orol qayta
      // tiklanmaydi ([track] — sahifasi ochilgani — tiklanadi).
      if (!create && !await _isOpen(live, r.id)) {
        if (gone()) return;
        return _unwatch(r.id);
      }
      if (gone()) return;
      if (outdated) await live.end(LiveKind.urgent, r.id);
      if (gone()) return;
      ok = await live.show(header, content, alert: alert, staleAt: staleAt, relevance: relevance);
      fresh = true;
    } else if (create && !planned) {
      ok = await live.show(header, content, alert: alert, staleAt: staleAt, relevance: relevance);
      fresh = known == null;
    } else {
      ok = await live.update(LiveKind.urgent, r.id, content, alert: alert, staleAt: staleAt, relevance: relevance);
      // Fonda yangilangan eskirgan sarlavha — ilova qaytganda qayta yaratiladi.
      fresh = !outdated;
    }
    if (gone()) return;
    if (!ok) return _unwatch(r.id);
    if (fresh) _sigs[r.id] = sig;
    if (recreate) _planned.remove(r.id);
    _watch(r.id);
  }

  /// So'rov oroli hali ochiqmi (yoki rejalashtirilgan): surib yopilmagan,
  /// tizim tugatmagan.
  static Future<bool> _isOpen(LiveActivityService live, String id) async {
    for (final a in await live.active()) {
      if (a.kind == LiveKind.urgent && a.refId == id) return true;
    }
    return false;
  }

  /// Rejalashtirilgan ochilish vaqti: belgilangan uchrashuv [scheduleBeyond]
  /// dan uzoq bo'lsa — [scheduleLead] oldin; aks holda null (darhol sanoq).
  DateTime? _planStart(UrgentRequest r, LiveContent c, DateTime now) {
    final at = r.scheduledAt;
    if (c.phase != UrgentLivePhase.scheduled || at == null) return null;
    if (at.difference(now) <= scheduleBeyond) return null;
    return at.subtract(scheduleLead);
  }

  /// Yakuniy holat bilan yopadi. Oldinga siljigan bo'lsa (masalan,
  /// maslahat yakunlandi) — avval alert bilan yangilanadi. Bajarilgani
  /// ekran qulfida baholash oynasi tugaguncha turadi.
  Future<void> _finish(UrgentRequest r, LiveContent last, DateTime now) async {
    final id = r.id;
    if (!_ended.add(id)) return;
    final live = _live;
    final alert = urgentLiveAlert(_phases[id], last);
    final planned = _planned.remove(id) != null;
    _onDuty.remove(id);
    // Rejalashtirilgani (hali ko'rinmagan) yangilanmaydi — darhol bekor qilinadi.
    if (alert != null && !planned) await live.update(LiveKind.urgent, id, last, alert: alert, relevance: relevance);
    await live.end(LiveKind.urgent, id, last: last, dismissAfter: _dismissAfter(r, last, now));
    if (ref.mounted) _unwatch(id);
  }

  /// Yakuniy holat ekran qulfida qancha turadi: bajarilgan va baholash
  /// oynasi ochiq — aynan oyna tugaguncha; bajarilgan — [doneDismiss];
  /// bekor qilingan — [cancelledDismiss].
  static Duration _dismissAfter(UrgentRequest r, LiveContent last, DateTime now) {
    if (last.phase != UrgentLivePhase.done) return cancelledDismiss;
    final until = urgentLiveRateUntil(r, now);
    if (until == null) return doneDismiss;
    final left = until.difference(now);
    if (left < minRateDismiss) return minRateDismiss;
    return left > maxRateDismiss ? maxRateDismiss : left;
  }

  /// Til almashdi: kuzatilayotgan orollar yangi tilda qayta yaratiladi.
  Future<void> _relocalize() async {
    for (final id in state.toList()) {
      final r = _requests[id];
      if (r == null || !ref.mounted) continue;
      await _apply(r, create: false);
    }
  }

  void _watch(String id) {
    if (!state.contains(id)) state = Set.unmodifiable({...state, id});
    _listen();
  }

  void _unwatch(String id) {
    _phases.remove(id);
    _requests.remove(id);
    _sigs.remove(id);
    _planned.remove(id);
    if (state.contains(id)) state = Set.unmodifiable({...state}..remove(id));
    if (state.isEmpty) _unlisten();
  }

  void _listen() {
    if (_events != null) return;
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((e) {
      if (!MyUrgentRequestsController.isUrgentEvent(str(e['event']))) return;
      _debounce?.cancel();
      _debounce = Timer(debounce, () => unawaited(refresh()));
    });
    _reconnects = socket.reconnected.listen((_) => unawaited(refresh()));
  }

  void _unlisten() {
    _debounce?.cancel();
    _debounce = null;
    _events?.cancel();
    _reconnects?.cancel();
    _events = null;
    _reconnects = null;
  }

  /// Boshqa foydalanuvchi yoki chiqish: kuzatuv boshidan.
  void _reset() {
    _unlisten();
    _phases.clear();
    _onDuty.clear();
    _ended.clear();
    _requests.clear();
    _sigs.clear();
    _planned.clear();
    _again = false;
    if (state.isNotEmpty) state = const {};
  }
}

/// Ilova ekranda (iOS yangi Live Activity'ni faqat shunda ochadi). Holat hali
/// noma'lum yoki binding yo'q (testlar) — ha.
bool _appVisible() {
  try {
    final s = SchedulerBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  } catch (_) {
    return true;
  }
}
