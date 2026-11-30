import 'dart:async';
import 'dart:io' show Platform;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tezkor_himoya_app/core/share/incoming_files.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';

import 'core/calls/active_call.dart';
import 'core/l10n/gen/app_localizations.dart';
import 'core/launch/launch_hold.dart';
import 'core/launch/launch_queue.dart';
import 'core/launch/launch_request.dart';
import 'core/launch/launch_service.dart';
import 'core/launch/launch_target.dart';
import 'core/launch/quick_launch_sync.dart';
import 'core/live_activity/live_activity_service.dart';
import 'core/live_activity/live_content.dart';
import 'core/platform/call_device.dart';
import 'core/providers.dart';
import 'core/realtime/badges.dart';
import 'core/realtime/user_socket.dart';
import 'core/regions/regions_provider.dart';
import 'core/router/app_router.dart';
import 'core/router/intro_state.dart';
import 'core/router/navigator_keys.dart';
import 'core/security/app_lock_controller.dart';
import 'core/session/role_policy.dart';
import 'core/session/session_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/transcripts/transcript_watch.dart';
import 'core/widgets/app_lock/app_lock_gate.dart';
import 'features/calls/ui/call_host.dart';
import 'features/calls/ui/call_lock_gate.dart';
import 'features/calls/ui/incoming_call_listener.dart';
import 'features/chat/logic/chat_rooms_controller.dart';
import 'features/legal/logic/consent_gate_controller.dart';
import 'features/orders/logic/order_live_activity.dart';
import 'features/seller/logic/work/deadline_live_tracker.dart';
import 'features/seller/ui/widgets/work/new_order_alert_host.dart';
import 'features/support/logic/support_live_activity.dart';
import 'features/urgent/logic/urgent_live_activity.dart';

/// Ilova ildizi: tema, til, router.
class TezkorHimoyaApp extends ConsumerStatefulWidget {
  const TezkorHimoyaApp({super.key});

  @override
  ConsumerState<TezkorHimoyaApp> createState() => _TezkorHimoyaAppState();
}

class _TezkorHimoyaAppState extends ConsumerState<TezkorHimoyaApp> {
  late final AppLifecycleListener _lifecycle;
  DateTime? _pausedAt;
  StreamSubscription<LaunchRequest>? _launchSub;

  /// Foydalanuvchi sozlamada Live Activity'ni qayta yoqdi — ko'rsatilishi
  /// kerak bo'lganlar qayta ochiladi ([_resumeLiveActivities]).
  StreamSubscription<bool>? _liveEnabled;

  /// Tashqaridan ochish so'rovi (Live Activity, vidjet, tezkor menyu, Siri,
  /// Google Assistant): ilova qulfi, sessiya, kirish animatsiyasi va
  /// roziliklar tayyor bo'lgach ochiladi ([_flushLaunch]). Bitta o'rin —
  /// oxirgisi ustun.
  final _launches = LaunchQueue();

  /// Ilova qulfi kontentni yopib turibdi (yoki paneli hali so'nmoqda): xabar
  /// va sahifalar qulf ochilgach ([_onLockRevealed]).
  bool get _lockBlocks =>
      ref.read(appLockProvider).blocksContent || ref.read(launchHoldProvider).contains(appLockLayerHold);

  /// Qulf paneli butunlay olib tashlandi: kutayotgan sahifa va xabarlar.
  void _onLockRevealed() {
    _flushLaunch();
    _askCallNotifications();
    _showNotice(ref.read(sessionProvider).notice);
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onPause: _onPause, onResume: _onResume);
    final launch = ref.read(launchServiceProvider);
    _launchSub = launch.requests.listen(_openLaunch);
    // Ilova yopiq turganda bosilgan bo'lsa (ishga tushish shu bosishdan).
    unawaited(launch.takeInitial().then((requests) => requests.forEach(_openLaunch)));
    // Ilova qayta ishga tushdi — oldingi qo'ng'iroq tirik emas.
    unawaited(ref.read(liveActivityProvider).endAll(kinds: {LiveKind.call}));
    _liveEnabled = ref.read(liveActivityProvider).enablementChanges.listen((on) {
      if (on && mounted && ref.read(sessionProvider).isSignedIn) _resumeLiveActivities();
    });
    // Viloyat nomlari backenddan (`GET /regions`, ommaviy — kirishdan oldin
    // ham): ro'yxatdan o'tish va profil ularni kutmaydi, kelganda yangilanadi.
    unawaited(ref.read(regionsProvider.future));
    _syncIntlLocale(ref.read(localeProvider));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onSessionChanged(null, ref.read(sessionProvider).status);
    });
  }

  /// O'zbek yozuvi (kirill, yangi lotin) `Intl.defaultLocale` ga yoziladi:
  /// `formatLongDate` kabi yordamchilar `languageCode` (`uz`)
  /// bilan chaqirilsa ham oy nomlari ilova yozuvida chiqadi
  /// (`core/utils/uz_script.dart`). Hozirgi lotin, ru, en — null (avvalgidek).
  static void _syncIntlLocale(Locale locale) =>
      Intl.defaultLocale = locale.languageCode == 'uz' && locale.scriptCode != null ? locale.toString() : null;

  @override
  void dispose() {
    _launchSub?.cancel();
    _liveEnabled?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Tashqaridan kelgan ochish so'rovi. Kirilmagan bo'lsa AI'ga savol
  /// saqlanmaydi: kirgandan keyin sahifa ochiladi, savol esa yuborilmaydi
  /// (telefonda boshqa odam kirishi mumkin — savol uning hisobidan ketmasin).
  void _openLaunch(LaunchRequest request) {
    final signedOut = ref.read(sessionProvider).status == AuthStatus.signedOut;
    if (_launches.offer(signedOut ? request.withoutQuestion() : request)) _flushLaunch();
  }

  /// Yagona darvoza — navbatdagi so'rov faqat hamma shart bajarilganda
  /// ochiladi (tartib muhim):
  /// 1. ilova qulfi va boshqa ushlab turuvchilar ([launchHoldProvider]) —
  ///    kutadi;
  /// 2. sessiya yoki kirish animatsiyasi tayyor emas — kutadi (kirilmagan
  ///    bo'lsa avval kirish, keyin sahifa — [LaunchQueue.ttl] ichida);
  /// 3. roziliklar hali tekshirilmoqda — rozilik talab qilmaydigan sahifa (SOS,
  ///    Tezkor advokat, chatlar) darhol, qolgani natijani kutadi (aks holda
  ///    sahifa ochilib, darhol `/consents` bilan almashardi va yo'qolardi);
  /// 4. [resolveLaunch]: rozilik yoki rol siyosati kerak — kutadi, ochib
  ///    bo'lmaydi — tashlanadi, aks holda ochiladi (`push`/`go`; hisob uchun
  ///    yopiq bo'lim o'rniga bosh sahifa va "Bu bo'lim hisobingiz uchun yopilgan").
  void _flushLaunch() {
    if (!mounted) return;
    final request = _launches.pending;
    if (request == null) return;
    if (ref.read(launchHoldProvider).isNotEmpty) return;
    final session = ref.read(sessionProvider);
    if (!session.isSignedIn || !ref.read(introDoneProvider)) return;
    final gate = ref.read(consentGateProvider);
    if (gate == ConsentGateStatus.checking && resolveLaunch(request, session, consentRequired: true) is! LaunchOpen) {
      return;
    }
    final consent = gate == ConsentGateStatus.required;
    switch (resolveLaunch(request, session, consentRequired: consent)) {
      case LaunchWait():
        return;
      case LaunchIgnore():
        _launches.clear();
      case LaunchOpen(:final location, :final push, :final notice):
        _launches.clear();
        _navigate(location, push: push);
        if (notice) _showPageClosed();
    }
  }

  /// Router yangi holatni (qulf ochildi, roziliklar qabul qilindi) hisoblab
  /// olgach — keyingi kadrda.
  void _flushLaunchSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _flushLaunch());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _navigate(String location, {required bool push}) {
    final router = ref.read(routerProvider);
    String here;
    try {
      here = router.state.uri.toString();
    } catch (_) {
      here = '';
    }
    if (here == location) return;
    if (push) {
      unawaited(router.push(location));
    } else {
      router.go(location);
    }
  }

  void _showPageClosed() {
    final ctx = rootMessengerKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    rootMessengerKey.currentState?.showSnackBar(SnackBar(content: Text(AppLocalizations.of(ctx).commonPageClosed)));
  }

  /// Sessiya o'zgardi: chiqishda Live Activity'lar yopiladi (ekran qulfida
  /// boshqa odamning ma'lumoti qolmasin), kirishda davom ettiriladi.
  void _onSessionChanged(AuthStatus? prev, AuthStatus next) {
    final live = ref.read(liveActivityProvider);
    if (next == AuthStatus.signedOut) {
      if (prev == AuthStatus.signedIn) {
        // Hisobdan chiqildi: kutayotgan sahifa boshqa hisobda ochilmasin.
        _launches.clear();
      } else {
        // Ilova kirilmagan holda ochildi: sahifa kirgandan keyin, savolsiz.
        _launches.forgetQuestion();
      }
      unawaited(live.endAll());
    } else if (next == AuthStatus.signedIn && prev != AuthStatus.signedIn) {
      _resumeLiveActivities();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _flushLaunch();
        _askCallNotifications();
      });
    }
  }

  /// Android 13+: bildirishnoma ruxsati — kirgandan keyin bir marta (qulf
  /// ochilgach). Ruxsatsiz ilova fonda bo'lganda kiruvchi qo'ng'iroq
  /// (to'liq ekranli oyna va qo'ng'iroq ohangi) chiqmaydi; avval faqat birinchi
  /// qo'ng'iroq ulangandan keyin so'ralardi. Tizim oynasi bir marta chiqadi
  /// (rad etilsa — qayta so'ramaydi); iOS'da — hech narsa.
  bool _callNotificationsAsked = false;

  void _askCallNotifications() {
    if (_callNotificationsAsked || !mounted || !ref.read(sessionProvider).isSignedIn) return;
    if (_lockBlocks || !ref.read(introDoneProvider)) return;
    _callNotificationsAsked = true;
    unawaited(ref.read(callDeviceProvider).requestNotificationPermission());
  }

  /// Ilova qayta ochilganda ochiq Live Activity'larni yangi holat bilan
  /// yangilash (bo'limlar o'zi tekshiradi: rol mos kelmasa hech narsa qilmaydi).
  void _resumeLiveActivities() {
    unawaited(ref.read(urgentLiveActivityProvider.notifier).resume());
    unawaited(ref.read(supportLiveActivityProvider.notifier).resume());
    // Mijoz buyurtmasi oroli: javob kutish sanog'i, tanlov, ish muddati, baholash.
    unawaited(ref.read(orderLiveActivityProvider.notifier).resume());
  }

  /// Fonga o'tdi: iPhone'da user socket yurak urishi to'xtaydi (MD 2026-11-26 §9 — suhbatdoshlarda
  /// "onlayn" qolib ketmasin; iOS fondagi ilovani baribir to'xtatadi). Android'da to'xtatilmaydi:
  /// fondagi kiruvchi qo'ng'iroq shu socketdan keladi (push hali yo'q). Qo'ng'iroq davomida — hech qayerda.
  void _onPause() {
    _pausedAt = DateTime.now();
    if (!Platform.isIOS || ref.read(activeCallProvider) != null) return;
    ref.read(userSocketProvider).setForeground(false);
  }

  /// Ilova qayta ochilganda: socketni darhol ulash, sessiya va hisoblagichlarni yangilash.
  void _onResume() {
    ref.read(userSocketProvider).setForeground(true);
    final session = ref.read(sessionProvider);
    if (!session.isSignedIn) return;
    final away = _pausedAt == null ? Duration.zero : DateTime.now().difference(_pausedAt!);
    final socket = ref.read(userSocketProvider);
    // Uzoq fonda turganda OS ulanishni jimgina uzishi mumkin — qayta ulanamiz.
    if (!socket.isOpen || away > const Duration(seconds: 30)) socket.reconnectNow();
    if (away > const Duration(seconds: 30)) {
      ref.read(sessionProvider.notifier).refreshAll();
      ref.read(badgesProvider.notifier).refreshNotifications();
    }
    // Fonda push yo'q — Live Activity'lar shu yerda yangi holatga keltiriladi.
    _resumeLiveActivities();
  }

  void _showNotice(SessionNotice? notice) {
    final ctx = rootMessengerKey.currentContext;
    if (notice == null || ctx == null) return;
    // Qulf ochilgach ko'rsatiladi (`_onLockRevealed`), hozircha saqlanadi.
    if (_lockBlocks) return;
    final l = AppLocalizations.of(ctx);
    final text = switch (notice) {
      SessionNotice.expired => l.commonSessionExpired,
      SessionNotice.accessChanged => l.commonAccessChanged,
      SessionNotice.pageClosed => l.commonPageClosed,
    };
    rootMessengerKey.currentState?.showSnackBar(SnackBar(content: Text(text)));
    ref.read(sessionProvider.notifier).consumeNotice();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(userSocketProvider);
    // Chat xonalari ombori ilova bo'yi tirik turadi: pastki menyudagi
    // "Xabarlar" belgisi tab ochilmasdan ham yangilansin.
    ref.listen(chatRoomsProvider, (_, _) {});
    // Advokatning javob muddati Live Activity'si (faqat faol advokatda ishlaydi).
    ref.listen(sellerDeadlineLiveActivityProvider, (_, _) {});
    // Mijoz buyurtmasining Live Activity'si (faqat kirgan mijozda ishlaydi):
    // buyurtma hodisalari va muddatlar ilova bo'yi kuzatiladi.
    ref.listen(orderLiveActivityProvider, (_, _) {});
    // Davom etayotgan qo'ng'iroq (LiveKit va uning Live Activity'si) ilova bo'yi
    // tirik: ekran yopilsa, router yangilansa yoki ilova qulflansa ham uzilmaydi.
    ref.listen(callKeeperProvider, (_, _) {});
    // Matnga o'girish ishlari (qo'ng'iroq yozuvlari): ilova ochilganda va socket
    // qayta ulanganda `GET` bilan tiklanadi, tugaganlari o'chadi.
    ref.listen(transcriptWatchProvider, (_, _) {});
    ref.listen(sessionProvider.select((s) => s.notice), (_, notice) => _showNotice(notice));
    ref.listen(sessionProvider.select((s) => s.status), _onSessionChanged);
    ref.listen(localeProvider, (_, locale) => _syncIntlLocale(locale));
    ref.listen(introDoneProvider, (_, done) {
      if (done) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _flushLaunch();
          _askCallNotifications();
        });
      }
    });
    // Ilova qulfi (va boshqa ushlab turuvchilar) ochilgach — kutayotgan sahifa.
    ref.listen(launchHoldProvider, (_, hold) {
      if (hold.isEmpty) _flushLaunchSoon();
    });
    // Roziliklar tekshirib bo'lingach yoki qabul qilingach — kutayotgan sahifa.
    ref.listen(consentGateProvider, (was, now) {
      final checked = was == ConsentGateStatus.checking && now != ConsentGateStatus.checking;
      final accepted = was == ConsentGateStatus.required && now != ConsentGateStatus.required;
      if (checked || accepted) _flushLaunchSoon();
    });
    // Rol siyosati yuklangach (advokat: "Mening ishlarim", takliflar) — kutayotgan sahifa.
    ref.listen(sessionProvider.select((s) => s.policy.status), (was, now) {
      if (was == PolicyStatus.loading && now != PolicyStatus.loading) _flushLaunchSoon();
    });
    // Ilova belgisidagi tezkor menyu: sessiya, rol va til bilan yangilanadi.
    ref.listen(quickLaunchSyncProvider, (_, _) {});
    return MaterialApp.router(
      title: 'Tezkor Himoya',
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      scaffoldMessengerKey: rootMessengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      // Ilova qulfi router ustida; kiruvchi qo'ng'iroq kuzatuvchisi undan
      // tashqarida (qulf ostidagi iste'molchilar to'xtatiladi — jiringlash qolmasin).
      // Qo'ng'iroq xosti qulf ichida, router ustida: qo'ng'iroq ekranini ildiz
      // navigatorida ochadi, ekransiz qo'ng'iroqda «Qo'ng'iroqqa qaytish», ilova
      // ochiq bo'lsa kiruvchi qo'ng'iroq banneri.
      //
      // Yangi buyurtma qatlami (advokat/yurist, 2026-11-21) — qo'ng'iroq xosti
      // ICHIDA, sahifalar ustida: oyna ildiz navigatorida ochiladi; qo'ng'iroq
      // paytidagi ovozsiz banner va kapsula xost bergan tepa chekinishidan
      // boshlanadi — «Qo'ng'iroqqa qaytish» kapsulasini yopmaydi (kapsula,
      // kutishdagi qo'ng'iroq va kiruvchi qo'ng'iroq banneri uning ustida).
      // Qulf turganda oyna kutadi (`newOrderHeldProvider`).
      //
      // Qulf USTIDA qo'ng'iroq (egasi qarori 2026-11-21): ilova qulfi turganda —
      // panel ustida qo'ng'iroq qatlami (faqat "Rad etish" / "Qabul qilish" va
      // qo'ng'iroq tugmalari; "Qulfni ochish" — PIN klaviatura va tepada
      // «Qo'ng'iroqqa qaytish»). Android'da ilova telefon qulfi ustida ochilgan
      // bo'lsa (to'liq ekranli qo'ng'iroq) — butun ilova ustida o'sha qatlam,
      // "Qulfni ochish" — tizim qulfini ochish oynasi. Ma'lumot qulf ortida qoladi.
      builder: (context, child) => IncomingCallListener(
        child: CallLockGate(
          onRevealed: _onLockRevealed,
          child: CallHost(
            child: NewOrderAlertHost(child: IncomingFilesHost(child: child ?? const SizedBox.shrink())),
          ),
        ),
      ),
    );
  }
}
