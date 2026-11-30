import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_system.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/missed_calls.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ringing_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_actions.dart';

/// Butun ilovani o'raydi (ilova qulfidan tashqarida) va kiruvchi qo'ng'iroqni
/// telefon kabi ko'rsatadi ([incomingCallWatcherProvider]: `/ws/users/me` dagi
/// `call.incoming` / `call.invited` / `support.call_created`, taklifsiz xona
/// qo'ng'irog'i — bilvosita belgi va `GET call`, zaxira sifatida
/// `GET /calls/invited` har 15 soniyada va ilova qayta ochilganda) — ilovaning
/// istalgan sahifasida, chat ichida ham (chatning o'z kartasi shu payt chiqmaydi):
///
/// - jiringlash boshqaruvchisini ([incomingRingProvider] — ohang, tebranish,
///   60 s, Android bildirishnomasi) jiringlash tugaguncha tirik ushlaydi —
///   ekran ko'rinmasa ham (ilova fonda, qulf ostida) va uni
///   [ringingCallProvider] ga yozadi;
/// - ilova ochiq bo'lsa — tepada banner (tasdiqlangan prototip `call_v1`, 03;
///   `CallHost` chizadi), shu xonaning chatida ham; banner bosilsa —
///   to'liq ekranli `Routes.incomingCall`. Ilova qulfi turganda — qulf
///   ustidagi qo'ng'iroq qatlami (faqat "Rad etish" / "Qabul qilish");
/// - Android'da ilova fonda bo'lsa jiringlash bildirishnoma (to'liq ekranli
///   qo'ng'iroq oynasi) bilan chiqadi: "Javob" — qabul (qo'ng'iroq ekrani
///   ochiladi), "Rad etish" — rad, bildirishnoma bosilsa — to'liq ekranli
///   jiringlash sahifasi;
/// - qo'ng'iroq davom etayotganda jiringlamaydi (kutishdagi qo'ng'iroq —
///   `waitingCallProvider`); tizim qo'ng'iroq UI'si ko'rsatsa
///   ([CallSystem.systemUiActive]) — ilova ichidagi ekran ochilmaydi;
/// - javobsiz qo'ng'iroqda qisqa xabar: "Javobsiz qo'ng'iroq — X"; uchrashuv
///   jiringlashi 60 s da tugasa (uchrashuv davom etadi, taklif ochiq — MOBILE
///   §7.3) — "Uchrashuv davom etmoqda…" va "Qo'shilish" (qo'shilish sahifasi;
///   boshqa qo'ng'iroq davom etayotganda — faqat xabar).
///
/// Klass nomi va konstruktor `app.dart` da ishlatiladi.
class IncomingCallListener extends ConsumerStatefulWidget {
  const IncomingCallListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<IncomingCallListener> createState() => _IncomingCallListenerState();
}

class _IncomingCallListenerState extends ConsumerState<IncomingCallListener> {
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<CallNotifyEvent>? _native;

  /// Hozir jiringlayotgan (boshqaruvchisi tirik ushlanayotgan) qo'ng'iroq.
  IncomingCall? _ringing;
  ProviderSubscription<RingState>? _ring;

  /// Banner va qulf qatlami uchun (yopilishda ham ishlatiladi — `ref` emas).
  late final RingingCallController _shown;

  /// Bu sahifalarda jiringlash ochilmaydi (keyingi so'rovda qayta urinadi).
  /// `Routes.consents` bu yerda yo'q: qo'ng'iroq ekranlari roziliklardan ozod
  /// (router va web `ConsentGate` kabi), qo'ng'iroqdan keyin rozilik sahifasiga
  /// qaytiladi. Qo'ng'iroq ekrani GoRouter yo'li emas — davom etayotgan
  /// qo'ng'iroq [activeCallProvider] bo'yicha (ekran yopiq, kapsula holatida ham).
  static const _blocked = {Routes.splash, Routes.useWeb, Routes.pending, Routes.incomingCall};

  /// Jiringlash sahifa tufayli o'tkazib yuborildi (ilova qo'ng'iroq paytida
  /// ochildi — ochilish ekrani, kirish animatsiyasi): sahifa almashishi shuncha
  /// oraliqda tekshiriladi (ko'pi bilan [RingRules.ringTimeout]) va almashgach
  /// `GET /calls/invited` DARHOL so'raladi — avval navbatdagi 15 soniyalik
  /// so'rov kutilardi (jiringlash animatsiyadan ~13 s keyin chiqardi).
  static const _showableEvery = Duration(milliseconds: 400);
  Timer? _showable;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(incomingCallWatcherProvider.notifier).setForeground(true),
      onPause: () => ref.read(incomingCallWatcherProvider.notifier).setForeground(false),
    );
    _native = ref.read(callNotifyProvider).events.listen(_onNative);
    _shown = ref.read(ringingCallProvider.notifier);
    ref.listenManual<IncomingCall?>(incomingCallWatcherProvider, _onWatcher);
    ref.listenManual<List<MissedCall>>(missedCallsProvider, _onMissed);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_native?.cancel());
    _showable?.cancel();
    _showable = null;
    _release();
    super.dispose();
  }

  void _onWatcher(IncomingCall? prev, IncomingCall? next) {
    if (next == null) {
      _release();
      return;
    }
    if (next.callId == _ringing?.callId) return;
    _open(next);
  }

  void _open(IncomingCall call) {
    final watcher = ref.read(incomingCallWatcherProvider.notifier);
    // Tinglovchi ichida shu providerni o'zgartirmaymiz — keyingi microtaskda.
    void skip() => scheduleMicrotask(() => watcher.settle(call.callId, dismiss: false));
    // Qo'ng'iroq paytida boshqasi jiringlamaydi (kuzatuvchi uni kutishdagi
    // qo'ng'iroq qiladi; bu yerga yetsa — tugagach keyingi so'rovda).
    if (ref.read(activeCallProvider) != null) {
      skip();
      return;
    }
    final systemUi = ref.read(callSystemProvider).systemUiActive;
    final router = _router();
    if (router == null || (!systemUi && !_canShow(router))) {
      skip();
      _pollWhenShowable();
      return;
    }
    _showable?.cancel();
    _showable = null;
    _hold(call);
    // Ilova ichida — tepada banner (`CallHost`); to'liq ekran — banner bosilsa,
    // bildirishnomadan ochilsa. Tizim qo'ng'iroq UI'si bo'lsa — ilovada hech narsa.
    if (!systemUi) scheduleMicrotask(() => _present(call));
  }

  void _present(IncomingCall call) {
    if (mounted && _ringing == call) _shown.show(call);
  }

  /// Sahifa jiringlashni ko'rsata oladigan bo'lgach — darhol `GET /calls/invited`
  /// ([_showableEvery]). Qo'ng'iroq hali kutilayotgan bo'lsa, kuzatuvchi uni
  /// qaytadan (tekshirib) beradi; tugagan bo'lsa — hech narsa.
  void _pollWhenShowable() {
    _showable?.cancel();
    var left = RingRules.ringTimeout.inMilliseconds ~/ _showableEvery.inMilliseconds;
    _showable = Timer.periodic(_showableEvery, (t) {
      final router = mounted ? _router() : null;
      final ready = router != null && (ref.read(callSystemProvider).systemUiActive || _canShow(router));
      if (!ready && mounted && --left > 0) return;
      t.cancel();
      if (identical(_showable, t)) _showable = null;
      if (ready) unawaited(ref.read(incomingCallWatcherProvider.notifier).poll());
    });
  }

  /// Jiringlash boshqaruvchisi jiringlash tugaguncha tirik (ohang, 60 s,
  /// bildirishnoma — ekran bo'lmasa ham).
  void _hold(IncomingCall call) {
    _release();
    _ringing = call;
    _ring = ref.listenManual<RingState>(incomingRingProvider(call), (_, _) {});
  }

  void _release() {
    final sub = _ring;
    final had = _ringing != null;
    _ring = null;
    _ringing = null;
    sub?.close();
    // Tinglovchi ichida (yoki yopilayotganda) provider o'zgartirilmaydi.
    if (had) {
      scheduleMicrotask(() {
        if (_ringing == null) _shown.clear();
      });
    }
  }

  GoRouter? _router() {
    final ctx = rootNavigatorKey.currentContext;
    return ctx == null ? null : GoRouter.maybeOf(ctx);
  }

  static String _path(GoRouter router) {
    try {
      return router.state.uri.path;
    } catch (_) {
      return '';
    }
  }

  bool _canShow(GoRouter router) {
    final path = _path(router);
    return path.isNotEmpty && !_blocked.contains(path) && !path.startsWith('/auth');
  }

  /// Jiringlash sahifasi ko'rinsin (bildirishnoma bosildi yoki jiringlash
  /// paytida ilova ochildi).
  void _ensureScreen(IncomingCall call) {
    final router = _router();
    if (router == null || ref.read(callSystemProvider).systemUiActive) return;
    if (incomingScreenOnTop(call.callId)) return;
    if (!_canShow(router)) return;
    showIncomingScreen(ref, call);
  }

  // ── Android bildirishnomasi ──────────────────────────────────────────

  void _onNative(CallNotifyEvent e) {
    final call = _ringing;
    // Eskirgan (jiringlash allaqachon tugagan) — native o'zi tozalaydi.
    if (call == null || call.callId != e.callId || !mounted) return;
    switch (e.action) {
      case CallNotifyAction.answer:
        unawaited(_answer(call));
      case CallNotifyAction.decline:
        declineIncoming(ref, call);
      case CallNotifyAction.opened:
        _ensureScreen(call);
    }
  }

  /// Bildirishnomadagi "Javob": jiringlash ekranidagi "Qabul qilish" bilan
  /// bir xil — join-token, jiringlash sahifasi yopiladi, qo'ng'iroq ekrani
  /// uning o'rnida (animatsiyasiz) ochiladi.
  Future<void> _answer(IncomingCall call) async {
    final session = await answerIncoming(ref, call, instant: true);
    if (!mounted || session != null) return;
    // Jiringlash davom etmoqda (xato) — ilova ichidagi ekranda yana urinadi.
    final sub = _ring;
    final error = _ringing == call && sub != null ? sub.read().error : null;
    if (error != null) _snack(errorText(context, error));
    if (_ringing == call) _ensureScreen(call);
  }

  // ── Javobsiz qo'ng'iroq ──────────────────────────────────────────────

  void _onMissed(List<MissedCall>? prev, List<MissedCall> next) {
    if (next.isEmpty) return;
    final latest = next.first;
    if (prev != null && prev.any((m) => m.callId == latest.callId)) return;
    final l = AppLocalizations.of(context);
    // Uchrashuvning jiringlashi tugadi (60 s), uchrashuv esa davom etadi —
    // taklif ochiq qoladi (MOBILE §7.3): "Qo'shilish" bilan. Oddiy qo'ng'iroq
    // va yakunlangan uchrashuv — "Javobsiz qo'ng'iroq".
    if (_meetingStillOn(latest)) {
      final host = latest.callerName.trim();
      scheduleMicrotask(() {
        if (!mounted) return;
        _snack(
          host.isEmpty ? l.callRingMeetingMissedNoName : l.callRingMeetingMissed(host),
          // Boshqa qo'ng'iroq davom etayotganda qo'shilish uni tugatib yuborardi —
          // unda faqat xabar (bildirishnomalarda "Qo'shilish" qoladi).
          join: ref.read(activeCallProvider) == null ? () => _joinMeeting(latest) : null,
          joinLabel: l.meetingsJoin,
        );
      });
      return;
    }
    final name = latest.isSupport ? l.callRingSupport : latest.callerName;
    // Jiringlash sahifasining o'z xabari ("Qo'ng'iroq tugadi") ustidan.
    scheduleMicrotask(() {
      if (mounted) _snack(name.isEmpty ? l.callRingMissed : l.callRingMissedFrom(name));
    });
  }

  /// Uchrashuv (ikki kishilikdan ko'p) va jiringlash vaqti tugadi — chaqiruvchi
  /// qo'ymagan: uchrashuv hali davom etmoqda.
  static bool _meetingStillOn(MissedCall m) =>
      m.isMeeting && m.timedOut && !m.isSupport && m.roomId.isNotEmpty && m.callId.isNotEmpty;

  /// "Qo'shilish": taklif bo'yicha qo'shilish sahifasi (join-token; uchrashuv
  /// tugagan bo'lsa — sahifaning o'zi aytadi). Shu payt boshqa qo'ng'iroq
  /// boshlangan bo'lsa — hech narsa.
  void _joinMeeting(MissedCall m) {
    final ctx = rootNavigatorKey.currentContext;
    if (!mounted || ctx == null || ref.read(activeCallProvider) != null) return;
    openRoute(ctx, Routes.meetingJoin(m.roomId, m.callId));
  }

  void _snack(String text, {VoidCallback? join, String joinLabel = ''}) {
    if (text.isEmpty) return;
    final messenger = rootMessengerKey.currentState ?? ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: join == null ? null : SnackBarAction(label: joinLabel, onPressed: join),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
