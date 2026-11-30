import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_live_activity.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_room_modules.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ringing_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_actions.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_duration_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/incoming_call_banner.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_done_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/waiting_call_capsule.dart';

/// Faol qo'ng'iroqni ([activeCallProvider]) ilova bo'yi tirik ushlaydi:
///
/// - LiveKit boshqaruvchisi ([callControllerProvider]) ekran yopilsa, router
///   yangilansa, stek almashsa yoki ilova qulflansa ham ishlayveradi
///   (`autoDispose` — shu tinglovchi bor ekan, yopilmaydi);
/// - qo'ng'iroq Live Activity'si (Dynamic Island, ekran qulfi) shu yerda —
///   ekran yo'q paytda ham yangilanadi, router yangilanganda yopilmaydi;
/// - ekransiz (kapsula holatida) tugagan qo'ng'iroq yopiladi va qisqa
///   "Qo'ng'iroq tugadi" xabari chiqadi (o'zim tugatgan bo'lsam — xabarsiz);
/// - [hangUpActive] uchun tugatish usuli beriladi (hisobdan chiqishda
///   signal va `leave`/`end` token bilan ketadi);
/// - qo'ng'iroq tugagach (ekranda, kapsulada yoki qulf ustida — qayerda
///   tugasa ham) shu qo'ng'iroqda saqlangan yozuv haqida «Uchrashuv yozuvi
///   saqlandi · 01:23 · Ochish» (→ "Uchrashuv yozuvlari"); yozuv hali
///   saqlanayotgan bo'lsa — saqlangach ([announceSavedRecording]).
///
/// `app.dart` (ilova qulfidan tashqarida) va [CallHost] `ref.listen` bilan
/// tinglaydi — qulf ostida ham to'xtamaydi.
final callKeeperProvider = Provider<void>((ref) {
  final call = ref.watch(activeCallProvider.select(_callOf));
  if (call == null) return;
  final active = ref.read(activeCallProvider.notifier);
  final controller = callControllerProvider(call.session);
  final live = CallLiveActivity(ref.read(liveActivityProvider), call.session);
  ref.onDispose(live.dispose);
  // Qo'ng'iroq modullari (qolgan vaqt, 2 daqiqa ogohlantirishi, orol sanog'i,
  // uchrashuv chati) qo'ng'iroq kichraytirilganda ham ishlasin. `live`
  // modullardan OLDIN yaratiladi (sanoq unga yoziladi).
  ref.listen(callRoomModulesProvider(call.session), (_, _) {});
  // Android: qo'ng'iroq tugadi — telefon qulfi ustida ochilgan ilova endi qulf
  // ortiga qaytadi (qabul qilishda `holdOverLock(true)` so'ralgan edi).
  final notify = ref.read(callNotifyProvider);
  ref.onDispose(() => unawaited(notify.holdOverLock(false)));
  // Yozib olish: oxirgi saqlangan (yopilmagan) yozuv va matnlar tili — tugash
  // paytida `ref` ishlatilmaydi, shuning uchun shu yerda eslab qolinadi.
  final recorder = ref.read(meetingRecorderProvider.notifier);
  RecDone? savedRecording;
  var strings = _strings(ref);
  ref.onDispose(() => announceSavedRecording(recorder, done: savedRecording, l: strings));

  /// Tugagan qo'ng'iroq ekrani yo'q (kapsula) — yopiladi. Ekran ko'rinib
  /// turgan bo'lsa, u "Qo'ng'iroq tugadi" ni o'zi ko'rsatib, o'zi yopadi.
  void closeIfHidden() {
    if (!ref.mounted) return;
    final c = ref.read(activeCallProvider);
    if (c == null || c.id != call.id || c.screen) return;
    final s = ref.read(controller);
    if (s.phase != CallPhase.ended) return;
    if (!s.endedByMe) {
      final l = _strings(ref);
      // Sababi bilan: "Javob bermadi", "Rad etildi", aks holda "Qo'ng'iroq tugadi".
      final text = switch (s.endReason) {
        CallEndReason.noAnswer => l.callsNoReply,
        CallEndReason.declined => l.callsRejected,
        CallEndReason.timeLimit => l.callRoomTimeUp,
        _ => l.callsEnded,
      };
      rootMessengerKey.currentState?.showSnackBar(SnackBar(content: Text(text)));
    }
    active.finish(call.session);
  }

  ref.listen<CallViewState>(controller, (_, next) {
    savedRecording = next.rec.done;
    live.sync(_strings(ref), next);
    // Provider qurilayotganda holat o'zgartirilmaydi — keyingi microtaskda.
    if (next.phase == CallPhase.ended) scheduleMicrotask(closeIfHidden);
  }, fireImmediately: true);
  ref.listen<bool?>(activeCallProvider.select((c) => c?.id == call.id ? c!.screen : null), (_, screen) {
    if (screen == false) scheduleMicrotask(closeIfHidden);
  });
  // Til almashsa — Live Activity matni ham.
  ref.listen<Locale>(localeProvider, (_, _) {
    strings = _strings(ref);
    live.sync(strings, ref.read(controller));
  }, onError: (_, _) {});
  // Zaxira: hisobdan chiqildi yoki hisob almashdi — qo'ng'iroq boshqa hisob
  // ostida davom etmasin (`signOut` uni tokenlardan oldin o'zi tugatadi).
  ref.listen<String?>(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null), (prev, next) {
    if (prev != null && next != prev) scheduleMicrotask(() => unawaited(active.hangUp()));
  });
  active.bind(call.id, ref.read(controller.notifier).hangUp);
});

({int id, CallSession session})? _callOf(ActiveCall? c) => c == null ? null : (id: c.id, session: c.session);

/// Qo'ng'iroq tugadi: shu qo'ng'iroqda saqlangan yozuv bo'lsa — «Uchrashuv
/// yozuvi saqlandi · 01:23 · Ochish» (ildiz `ScaffoldMessenger`, "Ochish" —
/// "Uchrashuv yozuvlari"). Yozuv hali saqlanayotgan bo'lsa (tugash bilan
/// to'xtatildi) — saqlangach ([saveWait] gacha kutiladi); juda qisqa yoki
/// ovozsiz bo'lib o'chirilgani — xabarsiz. [done] — "Yozuv saqlandi" kartasi
/// yopilmagan yozuv (yopilgan bo'lsa — xabar yo'q).
@visibleForTesting
void announceSavedRecording(MeetingRecorder recorder, {RecDone? done, required AppLocalizations l}) {
  final active = recorder.activeId;
  if (active == null) {
    if (done != null) _showSavedRecording(done, l);
    return;
  }
  StreamSubscription<RecorderEvent>? sub;
  late final Timer timer;
  void stop() {
    timer.cancel();
    unawaited(sub?.cancel());
  }

  timer = Timer(saveWait, () {
    stop();
    if (done != null) _showSavedRecording(done, l);
  });
  sub = recorder.events.listen((e) {
    if (e.id != active) return;
    final saved = switch (e) {
      RecorderSaved(:final recording) => recording,
      RecorderLimit(:final recording) => recording,
      RecorderDiskFull(:final recording) => recording,
      RecorderFailed(:final recording) => recording,
      _ => null,
    };
    stop();
    if (saved != null) {
      _showSavedRecording(RecDone(recording: saved), l);
    } else if (done != null) {
      _showSavedRecording(done, l);
    }
  });
}

/// [announceSavedRecording] yozuv saqlanishini shuncha kutadi.
const saveWait = Duration(seconds: 20);

void _showSavedRecording(RecDone done, AppLocalizations l) => scheduleMicrotask(() {
  final messenger = rootMessengerKey.currentState;
  if (messenger == null || !messenger.mounted) return;
  showRecordingSavedSnack(
    messenger,
    l,
    done,
    onOpen: () {
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) openRoute(context, Routes.recordings);
    },
  );
});

/// Live Activity va xabar matnlari — ilova tilida (provider ichida
/// `BuildContext` yo'q). Til o'qilmasa (ba'zi testlar) — o'zbekcha.
AppLocalizations _strings(Ref ref) {
  Locale locale;
  try {
    locale = ref.read(localeProvider);
  } catch (_) {
    locale = const Locale('uz');
  }
  return lookupAppLocalizations(locale);
}

/// Qo'ng'iroq xosti — `MaterialApp.builder` ichida, ilova qulfi ostida
/// (router ustida, `app.dart`). Faol qo'ng'iroq ([activeCallProvider]):
///
/// - ekranni ildiz navigatorida ODDIY sahifa qilib ochadi (GoRouter yo'li
///   emas, `extra` yo'q — router yangilanganda yo'qolmaydi; nomi
///   [Routes.call]): yangi qo'ng'iroqda, «Qo'ng'iroqqa qaytish» bosilganda va
///   o'sha qo'ng'iroq yana ochilganda; qo'ng'iroq tugasa yoki boshqasi
///   boshlansa — eski sahifa olib tashlanadi;
/// - qo'ng'iroq davom etib, ekrani yo'q bo'lsa (stek almashdi — masalan,
///   rol yoki siyosat bo'yicha yo'naltirish, vidjetdagi `go` havolasi; sahifa
///   dasturdan yopildi) yoki ustida boshqa sahifa bo'lsa —
///   tepada (status bar ostida) «Qo'ng'iroqqa qaytish · 03:12» kapsulasi;
///   sahifalar uning ostidan boshlanadi (`MediaQuery` tepa chekinishi).
///   Dialog va pastki oyna ekranni "yopmaydi";
/// - qo'ng'iroq paytida kelgan ikkinchi qo'ng'iroq ([waitingCallProvider]) —
///   tepada qora karta ([WaitingCallCapsule]): "Rad etish" va "Qabul qilish ·
///   hozirgisi tugaydi"; qo'ng'iroq ekrani ochiq bo'lsa — u biroz xiralashadi;
/// - ilova ochiq turganda kiruvchi qo'ng'iroq ([ringingCallProvider], to'liq
///   ekran ochilmagan) — tepada banner ([IncomingCallBanner], prototip 03):
///   "Rad etish", "Qabul qilish", o'zi bosilsa — to'liq ekranli jiringlash.
///
/// Klass nomi va konstruktor `app.dart` da ishlatiladi.
class CallHost extends ConsumerStatefulWidget {
  const CallHost({super.key, required this.child, this.navigatorKey});

  final Widget child;

  /// Qo'ng'iroq sahifasi ochiladigan navigator (standart — [rootNavigatorKey]).
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  ConsumerState<CallHost> createState() => _CallHostState();
}

class _CallHostState extends ConsumerState<CallHost> {
  /// Hozirgi qo'ng'iroq sahifasi (yopilgan bo'lishi ham mumkin).
  _CallRoute? _route;

  GlobalKey<NavigatorState> get _navigatorKey => widget.navigatorKey ?? rootNavigatorKey;

  @override
  void initState() {
    super.initState();
    // Qo'ng'iroq ekransiz ham tirik (app.dart ham tinglaydi). Qo'lda
    // tinglovchilar qulf ostida (TickerMode o'chiq) ham to'xtamaydi.
    ref.listenManual(callKeeperProvider, (_, _) {});
    ref.listenManual<ActiveCall?>(activeCallProvider, _onCall, fireImmediately: true);
  }

  void _onCall(ActiveCall? prev, ActiveCall? next) {
    if (next == null) {
      _later(_dropRoute);
    } else if (prev?.id != next.id) {
      final id = next.id;
      _later(() => _show(id, first: true));
    } else if (prev!.showSeq != next.showSeq) {
      final id = next.id;
      _later(() => _show(id));
    }
  }

  /// Navigator va provider o'zgarishi keyingi microtaskda: tinglovchi widget
  /// qurilayotganda yoki navigator o'z ro'yxatini yangilayotganda (sahifa
  /// yopilishi ichida) chaqirilishi mumkin — o'sha payt ularga tegilmaydi.
  void _later(VoidCallback fn) => scheduleMicrotask(() {
    if (mounted) fn();
  });

  /// Qo'ng'iroq ekranini ko'rsatadi: ko'rinib turgan bo'lsa — hech narsa;
  /// yopilgan yoki ustida boshqa sahifa bo'lsa — eskisi olinib, yangisi
  /// tepaga qo'yiladi (o'sha boshqaruvchi — qo'ng'iroq uzilmaydi).
  void _show(int id, {bool first = false}) {
    if (!mounted) return;
    final active = ref.read(activeCallProvider.notifier);
    final call = ref.read(activeCallProvider);
    if (call == null || call.id != id) return;
    final current = _route;
    if (current != null && current.callId == id && current.isActive && current.shown) {
      active.screenShown(id, true);
      return;
    }
    _dropRoute();
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      // Navigator hali yo'q — kapsula orqali qayta ochiladi.
      active.screenShown(id, false);
      return;
    }
    final session = call.session;
    final route = _CallRoute(
      callId: id,
      instant: first && call.instant,
      onChanged: _onRouteChanged,
      builder: (_) => CallScreen(session: session),
    );
    _route = route;
    unawaited(navigator.push<void>(route));
    active.screenShown(id, true);
  }

  /// Sahifa yopildi, olib tashlandi yoki ustiga sahifa chiqdi/ketdi.
  void _onRouteChanged(_CallRoute route) => _later(() {
    if (!mounted || !identical(route, _route)) return;
    ref.read(activeCallProvider.notifier).screenShown(route.callId, route.isActive && route.shown);
  });

  /// Eski qo'ng'iroq sahifasi (hali navigatorda bo'lsa) olib tashlanadi.
  void _dropRoute() {
    final route = _route;
    _route = null;
    if (route == null || !route.isActive) return;
    route.navigator?.removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    final call = ref.watch(activeCallProvider);
    final waiting = ref.watch(waitingCallProvider);
    final ringing = ref.watch(ringingCallProvider);
    // Banner — qo'ng'iroq yo'q va to'liq ekranli jiringlash ochilmagan bo'lsa.
    final banner = call == null && waiting == null && ringing != null && !ringing.fullScreen ? ringing.call : null;
    final media = MediaQuery.of(context);
    final pill = call != null && !call.screen;
    final band = pill ? CallReturnPill.bandHeight(MediaQuery.textScalerOf(context)) : 0.0;
    // Sahifalar kapsula ostidan boshlanadi (tuzilma o'zgarmaydi — navigator
    // holati saqlanadi; faqat tepa chekinishi).
    final data = band == 0
        ? media
        : media.copyWith(
            padding: media.padding.copyWith(top: media.padding.top + band),
            viewPadding: media.viewPadding.copyWith(top: media.viewPadding.top + band),
          );
    final duration = motionDurationOf(context, const Duration(milliseconds: 260));
    return Stack(
      fit: StackFit.expand,
      children: [
        MediaQuery(data: data, child: widget.child),
        if (pill)
          Positioned(
            top: media.padding.top,
            left: 0,
            right: 0,
            height: band,
            child: CallReturnPill(session: call.session, onTap: ref.read(activeCallProvider.notifier).showScreen),
          ),
        // Ikkinchi qo'ng'iroq: qo'ng'iroq ekrani biroz xiralashadi (tugmalari
        // ishlayveradi), qaror — tepadagi kartada.
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: waiting != null && (call?.screen ?? false) ? 1 : 0,
            duration: duration,
            child: ColoredBox(color: AppColors.callShade.withValues(alpha: 0.38)),
          ),
        ),
        Positioned(
          top: media.padding.top + 4,
          left: 8,
          right: 8,
          child: AnimatedSwitcher(
            duration: duration,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, -0.25),
                  end: Offset.zero,
                ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                child: child,
              ),
            ),
            child: waiting != null
                ? WaitingCallCapsule(
                    key: ValueKey(waiting.call.callId),
                    waiting: waiting,
                    onDecline: ref.read(waitingCallProvider.notifier).decline,
                    onAccept: () => unawaited(ref.read(waitingCallProvider.notifier).endAndAccept()),
                  )
                : banner != null
                ? IncomingBannerSlot(key: ValueKey('ring-${banner.callId}'), call: banner)
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// Ilova bo'yi kiruvchi qo'ng'iroq banneri ([IncomingCallBanner]) va uning
/// amallari: "Rad etish", "Qabul qilish" (xato bo'lsa — to'liq ekran, sababi
/// o'sha yerda), bosilsa — to'liq ekranli jiringlash sahifasi.
class IncomingBannerSlot extends ConsumerWidget {
  const IncomingBannerSlot({super.key, required this.call});

  final IncomingCall call;

  Future<void> _accept(BuildContext context, WidgetRef ref) async {
    final session = await answerIncoming(ref, call);
    // Qabul qilib bo'lmadi — jiringlash davom etadi: to'liq ekranda sababi.
    if (session == null && context.mounted) showIncomingScreen(ref, call);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ring = ref.watch(incomingRingProvider(call));
    final name = call.isSupport ? l.callRingSupport : (ring.callerName.isNotEmpty ? ring.callerName : l.callsSomeone);
    final kind = ring.isMeeting
        ? (call.isVideo ? l.callsIncomingMeet : l.callsIncomingMeetAudio)
        : (call.isVideo ? l.callsLiveVideo : l.callsLiveAudio);
    return IncomingCallBanner(
      name: name,
      kind: kind,
      video: call.isVideo,
      photoUrl: ring.avatarUrl,
      busy: ring.phase == RingPhase.accepting,
      onDecline: () => declineIncoming(ref, call),
      onAccept: () => unawaited(_accept(context, ref)),
      onOpen: () => showIncomingScreen(ref, call),
    );
  }
}

/// Qo'ng'iroq ekrani sahifasi — ildiz navigatorida oddiy sahifa (nomi
/// [Routes.call]). Ustida sahifa bor-yo'qligini kuzatadi (dialog va pastki
/// oyna — `PopupRoute` — ekranni yopmaydi). [instant] — ochilish animatsiyasiz,
/// yopilishi odatiy.
class _CallRoute extends MaterialPageRoute<void> {
  _CallRoute({required this.callId, required this.instant, required this.onChanged, required super.builder})
    : super(settings: const RouteSettings(name: Routes.call));

  final int callId;
  final bool instant;
  final void Function(_CallRoute route) onChanged;

  bool _covered = false;
  bool _gone = false;

  /// Ekran ko'rinib turibdi: yopilmagan va ustida boshqa sahifa yo'q.
  bool get shown => !_gone && !_covered;

  @override
  Duration get transitionDuration => instant ? Duration.zero : super.transitionDuration;

  void _set({bool? covered, bool? gone}) {
    final was = shown;
    _covered = covered ?? _covered;
    _gone = gone ?? _gone;
    if (shown != was) onChanged(this);
  }

  @override
  void didChangeNext(Route<dynamic>? nextRoute) {
    super.didChangeNext(nextRoute);
    _set(covered: nextRoute != null && nextRoute is! PopupRoute);
  }

  @override
  void didPopNext(Route<dynamic> nextRoute) {
    super.didPopNext(nextRoute);
    _set(covered: false);
  }

  @override
  bool didPop(void result) {
    final popped = super.didPop(result);
    if (popped) _set(gone: true);
    return popped;
  }

  @override
  void didComplete(void result) {
    super.didComplete(result);
    _set(gone: true);
  }

  @override
  void dispose() {
    _set(gone: true);
    super.dispose();
  }
}

/// «Qo'ng'iroqqa qaytish · 03:12» — qo'ng'iroq davom etib, ekrani yo'q
/// paytda sahifalar tepasida (status bar ostida) qora kapsula: yashil
/// trubka va o'tgan vaqt (har soniyada; suhbat hali boshlanmagan bo'lsa —
/// vaqtsiz). Bosilsa — qo'ng'iroq ekrani. Tasdiqlangan prototip:
/// `test_preview/variants/call_v1/v1_light.dart` (`CallV1BackPill`).
class CallReturnPill extends ConsumerStatefulWidget {
  const CallReturnPill({super.key, required this.session, required this.onTap});

  final CallSession session;
  final VoidCallback onTap;

  /// Kapsulaning o'zi (katta matnda o'sadi).
  static double pillHeight(TextScaler scaler) {
    final text = scaler.scale(15) * 1.3 + 16;
    return text > 44 ? text : 44;
  }

  /// Kapsula egallaydigan tasma: tepada 4, pastda 6 pt bo'shliq.
  static double bandHeight(TextScaler scaler) => pillHeight(scaler) + 10;

  @override
  ConsumerState<CallReturnPill> createState() => _CallReturnPillState();
}

class _CallReturnPillState extends ConsumerState<CallReturnPill> {
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// Vaqt bor ekan — har soniyada qayta chiziladi.
  void _syncTick(bool timed) {
    if (timed && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!timed) {
      _tick?.cancel();
      _tick = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final startedAt = ref.watch(callControllerProvider(widget.session).select((s) => s.startedAt));
    _syncTick(startedAt != null);
    final label = startedAt == null
        ? l.callsBackToCall
        : l.callsBackToCallTime(callClock(DateTime.now().difference(startedAt)));
    final height = CallReturnPill.pillHeight(MediaQuery.textScalerOf(context));
    final style = TextStyle(
      fontFamily: AppText.body,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: AppColors.callOnDark,
      height: 1.3,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Router ustida (Scaffold/Material yo'q) — matn uslubi uchun. Faqat
    // kapsulaning o'zi bosiladi (tasma chetlari ostidagi sahifaga o'tadi).
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 6),
                child: Container(
                  height: height,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.callBanner,
                    borderRadius: BorderRadius.circular(height / 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.callShade.withValues(alpha: 0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(AppIcons.callFill, size: 18, color: AppColors.callAccept),
                      const SizedBox(width: 9),
                      // Tor ekran yoki katta matnda kichrayadi — kesilmaydi.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, maxLines: 1, softWrap: false, style: style),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
