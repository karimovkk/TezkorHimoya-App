import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_event_toasts.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_banner.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_pill.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/new_order_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_event_toast.dart';

/// Yangi buyurtma oynasi va kichik xabarlarni ko'rsatuvchi qatlam — butun
/// ilovani o'raydi (`MaterialApp.router(builder:)` ichida, ilova qulfi ostida;
/// `IncomingCallListener` kabi). Holat — [newOrderAlertProvider].
///
/// - Oyna ildiz navigatorida ([navigatorKey]) pastki oyna bo'lib ochiladi
///   (sahifalar, qobiq va qo'ng'iroq sahifasi ustida); ochilganda kontroller
///   ovoz va tebranishni chaladi ([NewOrderAlertController.shown]).
/// - Kutadi (keyinroq o'zi qayta urinadi): ilova fonda — qaytganda; kirish,
///   rozilik, `/use-web`, `/pending`, qo'ng'iroq sahifalari ([blockedPaths])
///   va router hali tayyor bo'lmasa.
/// - O'sha buyurtma (yoki taklif) sahifasi ochiq bo'lsa — oyna ochilmaydi
///   (sahifaning o'zi javob panelini ko'rsatadi; web `holdMarketOrder`).
/// - Faol qo'ng'iroqda — tepada ovozsiz banner; bosilsa oyna ochiladi.
///   [NewOrderPill.collapseAfter] dan keyin banner chap yuqoridagi kichik
///   kapsulaga yig'iladi — sahifa sarlavhasi va qo'ng'iroqning tepa qatori
///   ostida ([NewOrderPill.topOffset]): "orqaga", yon menyu, "Kichraytirish"
///   va "yozib olinmoqda" belgisi ochiq qoladi. Qo'ng'iroq sahifasi GoRouter yo'li emas (ildiz
///   navigatoridagi oddiy sahifa — [callRouteNames]): host uni o'zi ko'radi va
///   kontrollerga aytadi ([NewOrderAlertController.setCallScreen]) — B
///   bosqichidagi `newOrderCallBusyProvider` ulanmagan bo'lsa ham oyna
///   qo'ng'iroq ustida ovoz bilan ochilmaydi.
/// - Tepada boshqa oyna yoki dialog ochiq bo'lsa — u yopilguncha kutadi.
/// - Tezkor so'rov va hujjat so'rovi — tepada engil xabar (8 soniya).
/// - Oyna yopilsa (surib, fonni bosib, "Keyinroq", "Yopish") — shu buyurtma
///   qayta chiqmaydi (eslatmadan tashqari); karta yoki "Buyurtmani ochish"
///   bosilsa — oyna yopilib, sahifa ochiladi.
/// - Jonli qisqa xabarlar ([sellerEventToastsProvider], [SellerEventToast]):
///   buyurtma tasdiqlandi, shikoyat va bekor qilish qarori, qayta
///   biriktirish — tepada bittadan; bosilsa — buyurtma. Kutadi: ilova fonda, to'sib qo'yilgan
///   sahifalar ([blockedPaths]), qo'ng'iroq sahifasi tepada (ilova qulfi va
///   kiruvchi qo'ng'iroqni kontrollerning o'zi kutadi). O'sha buyurtma sahifasi
///   ochiq bo'lsa — xabar chiqmaydi (sahifa o'zi yangilanadi). Muddat xabar
///   haqiqatan ko'rsatilgandan sanaladi.
class NewOrderAlertHost extends ConsumerStatefulWidget {
  const NewOrderAlertHost({super.key, required this.child, this.navigatorKey});

  final Widget child;

  /// Oyna shu navigatorda ochiladi (standart — ildiz navigatori).
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Oyna yo'lining nomi (testlar va navigatsiya kuzatuvchilari uchun).
  static const routeName = 'new-order-sheet';

  /// Bu sahifalar ustida oyna ochilmaydi (`/auth...` ham).
  static const blockedPaths = {
    Routes.splash,
    Routes.useWeb,
    Routes.pending,
    Routes.consents,
    Routes.call,
    Routes.incomingCall,
  };

  /// Ildiz navigatori tepasidagi shu nomli sahifalar — qo'ng'iroq (oyna
  /// o'rniga ovozsiz banner).
  static const callRouteNames = {Routes.call, Routes.incomingCall};

  /// Yo'l to'sib qo'yilgan bo'lsa shuncha kutib qayta urinadi.
  static const retryEvery = Duration(seconds: 2);

  @override
  ConsumerState<NewOrderAlertHost> createState() => _NewOrderAlertHostState();
}

class _NewOrderAlertHostState extends ConsumerState<NewOrderAlertHost> {
  late final AppLifecycleListener _life;
  bool _foreground = true;
  ModalBottomSheetRoute<void>? _route;
  String? _routeId;

  /// Banner sifatida ko'rsatilgani (kontrollerga bir marta aytiladi).
  String? _bannerId;

  /// Qo'ng'iroq bannerining kapsulaga yig'ilgani va uning taymeri.
  String? _collapsedId;
  Timer? _collapse;

  /// Oxirgi ko'rilgan holat: ildiz navigatori tepasida qo'ng'iroq sahifasi.
  bool _callShown = false;
  Timer? _retry;
  bool _syncQueued = false;

  /// Ko'rsatilayotgan jonli xabar ([SellerToast.key]) va uning qayta urinish taymeri.
  String? _toastKey;
  Timer? _toastRetry;
  bool _toastQueued = false;

  GlobalKey<NavigatorState> get _key => widget.navigatorKey ?? rootNavigatorKey;

  NewOrderAlertController get _controller => ref.read(newOrderAlertProvider.notifier);

  @override
  void initState() {
    super.initState();
    final s = WidgetsBinding.instance.lifecycleState;
    _foreground = s == null || s == AppLifecycleState.resumed || s == AppLifecycleState.inactive;
    _life = AppLifecycleListener(
      onStateChange: (s) {
        _foreground = s == AppLifecycleState.resumed || s == AppLifecycleState.inactive;
        if (_foreground) {
          _scheduleSync();
          _scheduleToastSync();
        }
      },
    );
    _scheduleSync();
    _scheduleToastSync();
  }

  @override
  void dispose() {
    _retry?.cancel();
    _toastRetry?.cancel();
    _collapse?.cancel();
    _life.dispose();
    super.dispose();
  }

  SellerEventToastsController get _toasts => ref.read(sellerEventToastsProvider.notifier);

  /// Jonli xabar — keyingi kadrda (qurish paytida holat o'zgartirilmaydi).
  void _scheduleToastSync() {
    if (_toastQueued) return;
    _toastQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _toastQueued = false;
      _syncToast();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Navbatdagi jonli xabarni ko'rsatish mumkinmi: ilova oldinda, sahifa
  /// to'sib qo'yilmagan, tepada qo'ng'iroq sahifasi yo'q. O'sha buyurtma
  /// sahifasi ochiq bo'lsa — xabar tashlanadi. Ko'rsatilsa — kontrollerga
  /// aytiladi (muddat shundan sanaladi).
  void _syncToast() {
    if (!mounted) return;
    _toastRetry?.cancel();
    _toastRetry = null;
    final t = ref.read(sellerEventToastsProvider).current;
    if (t == null) {
      if (_toastKey != null) setState(() => _toastKey = null);
      return;
    }
    if (_toastKey == t.key) return;
    final nav = _key.currentState;
    final ready = nav != null && nav.mounted;
    final path = ready ? _pathOf(nav.context) : null;
    final top = ready ? _topRoute(nav) : null;
    final call = top != null && NewOrderAlertHost.callRouteNames.contains(top.settings.name);
    if (!_foreground || path == null || _blocked(path) || call) {
      if (_toastKey != null) setState(() => _toastKey = null);
      _toastRetry = Timer(NewOrderAlertHost.retryEvery, _syncToast);
      return;
    }
    final order = t.signal.orderId;
    if (order.isNotEmpty && (path == Routes.sellerOrder(order) || path == Routes.sellerOffer(order))) {
      _toasts.skip(t.key);
      return;
    }
    setState(() => _toastKey = t.key);
    _toasts.shown(t.key);
  }

  /// Keyingi kadrda (qurish paytida sahifa ochilmaydi).
  void _scheduleSync() {
    if (_syncQueued) return;
    _syncQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncQueued = false;
      _sync();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _sync() {
    if (!mounted) return;
    _retry?.cancel();
    _retry = null;
    final nav = _key.currentState;
    // Ildiz navigatori tepasi: qo'ng'iroq sahifasi yoki boshqa oyna/dialog.
    // O'zimiz ochgan oyna turganda (yoki uning ustida) qayta baholanmaydi.
    final pending = ref.read(newOrderAlertProvider).current != null;
    final top = !pending || _route != null || nav == null || !nav.mounted ? null : _topRoute(nav);
    final popup = top is PopupRoute;
    if (top != null && !popup) {
      _callShown = NewOrderAlertHost.callRouteNames.contains(top.settings.name);
      _controller.setCallScreen(_callShown);
    }
    // Kontroller yangi holatni (banner yoki oyna) darhol beradi.
    final s = ref.read(newOrderAlertProvider);
    final c = s.current;
    final sheet = c != null && s.view == NewOrderView.sheet;
    // Ochiq oyna endi kerak emas (chiqildi, banner rejimi, boshqa buyurtma).
    if (_route != null && (!sheet || c.id != _routeId)) _closeRoute();
    if (c == null) {
      _bannerId = null;
      _collapsedId = null;
      _collapse?.cancel();
      _collapse = null;
      return;
    }
    if (s.view == NewOrderView.banner) {
      if (_bannerId != c.id) {
        _bannerId = c.id;
        _controller.shown(c.id);
        _armCollapse(c.id);
      }
      // Qo'ng'iroq sahifasi yopilganini bilish uchun (u holatni o'zgartirmaydi).
      if (_callShown || popup) _retry = Timer(NewOrderAlertHost.retryEvery, _sync);
      return;
    }
    _bannerId = null;
    if (_route != null || !_foreground) return;
    final path = nav == null || !nav.mounted ? null : _pathOf(nav.context);
    // Boshqa oyna yoki dialog ustiga oyna qo'yilmaydi — yopilguncha kutadi.
    if (nav == null || path == null || _blocked(path) || popup) {
      _retry = Timer(NewOrderAlertHost.retryEvery, _sync);
      return;
    }
    if (path == Routes.sellerOrder(c.id) || path == Routes.sellerOffer(c.id)) {
      _controller.skip(c.id);
      return;
    }
    _open(nav, c.id);
    _controller.shown(c.id);
  }

  /// Qo'ng'iroq bannerini [NewOrderPill.collapseAfter] dan keyin kapsulaga yig'adi.
  void _armCollapse(String id) {
    _collapse?.cancel();
    _collapsedId = null;
    _collapse = Timer(NewOrderPill.collapseAfter, () {
      if (!mounted || _bannerId != id) return;
      setState(() => _collapsedId = id);
    });
  }

  /// Ildiz navigatorining eng ustidagi sahifasi (hech narsani yopmaydi:
  /// birinchi — eng ustidagi — sahifada to'xtaydi).
  static Route<dynamic>? _topRoute(NavigatorState nav) {
    Route<dynamic>? top;
    try {
      nav.popUntil((r) {
        top = r;
        return true;
      });
    } catch (_) {
      return null;
    }
    return top;
  }

  /// Joriy sahifa manzili; router yo'q (testlar) — '', o'qib bo'lmadi — null.
  static String? _pathOf(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return '';
    try {
      return router.state.uri.path;
    } catch (_) {
      return null;
    }
  }

  static bool _blocked(String path) =>
      path.isNotEmpty && (NewOrderAlertHost.blockedPaths.contains(path) || path.startsWith(Routes.welcome));

  void _open(NavigatorState nav, String id) {
    final context = nav.context;
    final theme = Theme.of(context);
    final route = ModalBottomSheetRoute<void>(
      builder: (_) => _LiveSheet(id: id, onOpen: _openFromSheet, onClose: () => _dismiss(id)),
      capturedThemes: InheritedTheme.capture(from: context, to: context),
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      // Kulrang fon: ichidagi oq karta bosh sahifadagidek ajralib tursin.
      backgroundColor: theme.scaffoldBackgroundColor,
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      modalBarrierColor: theme.bottomSheetTheme.modalBarrierColor,
      settings: const RouteSettings(name: NewOrderAlertHost.routeName),
    );
    _route = route;
    _routeId = id;
    unawaited(
      nav.push(route).whenComplete(() {
        // Foydalanuvchi yopdi (surib, fonni bosib, "orqaga").
        if (!identical(_route, route)) return;
        _route = null;
        _routeId = null;
        if (mounted) _controller.closed(id);
      }),
    );
  }

  /// "Keyinroq" / "Yopish".
  void _dismiss(String id) {
    final route = _route;
    _route = null;
    _routeId = null;
    _controller.closed(id);
    _pop(route);
  }

  /// Oyna dasturdan yopiladi (kontroller boshqasini ko'rsatmoqchi).
  void _closeRoute() {
    final route = _route;
    _route = null;
    _routeId = null;
    _pop(route);
  }

  static void _pop(ModalBottomSheetRoute<void>? route) {
    final nav = route?.navigator;
    if (route == null || nav == null || !route.isActive) return;
    if (route.isCurrent) {
      nav.pop();
    } else {
      nav.removeRoute(route);
    }
  }

  /// Oynadan sahifa: oyna yopiladi, keyin sahifa ochiladi.
  void _openFromSheet(String location) {
    final id = _routeId;
    if (id != null) _dismiss(id);
    _navigate(location);
  }

  void _navigate(String location) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _key.currentContext;
      if (context != null && context.mounted && GoRouter.maybeOf(context) != null) openRoute(context, location);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(newOrderAlertProvider, (_, _) => _scheduleSync());
    ref.listen(sellerEventToastsProvider, (_, _) => _scheduleToastSync());
    final toast = ref.watch(sellerEventToastsProvider.select((t) => t.current));
    final s = ref.watch(newOrderAlertProvider);
    final l = AppLocalizations.of(context);
    final c = s.current;
    final notice = s.notice;
    final collapsed = c != null && s.view == NewOrderView.banner && _collapsedId == c.id;
    final cards = <Widget>[
      if (c != null && s.view == NewOrderView.banner && !collapsed)
        NewOrderBanner(
          key: ValueKey('order-${c.id}'),
          icon: AppIcons.inbox,
          title: l.newOrderBannerTitle,
          text: c.item.title.trim().isEmpty ? '' : serverText(context, c.item.title.trim()),
          until: c.item.deadlineAt,
          actionLabel: l.newOrderBannerOpen,
          onTap: () => _controller.expand(c.id),
          onClose: () => _controller.closed(c.id),
        ),
      if (notice != null)
        NewOrderBanner(
          key: ValueKey('notice-${notice.kind.name}-${notice.at.microsecondsSinceEpoch}'),
          icon: notice.kind == NewWorkKind.urgent ? AppIcons.bolt : AppIcons.document,
          title: notice.kind == NewWorkKind.urgent ? l.newOrderUrgentTitle : l.newOrderDocTitle,
          text: notice.kind == NewWorkKind.urgent ? l.newOrderUrgentText : l.newOrderDocText,
          actionLabel: l.commonOpen,
          onTap: () {
            _controller.clearNotice();
            _navigate(notice.route);
          },
          onClose: _controller.clearNotice,
        ),
      if (toast != null && toast.key == _toastKey)
        SellerEventToast(
          key: ValueKey('toast-${toast.key}'),
          toast: toast,
          onTap: () {
            _toasts.dismiss(toast.key);
            _navigate(SellerEventToast.routeOf(toast));
          },
          onClose: () => _toasts.dismiss(toast.key),
        ),
    ];
    final calm = reduceMotionOf(context);
    final column = Column(
      key: ValueKey(cards.map((w) => w.key).join('|')),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, w) in cards.indexed) ...[if (i > 0) const SizedBox(height: 8), w],
      ],
    );
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        // Yig'ilgan qo'ng'iroq banneri: chap chetda, sahifa sarlavhasi (AppBar)
        // va video qo'ng'iroqning tepa qatori ostida — "orqaga", yon menyu va
        // "Kichraytirish" yopilmaydi; audio qo'ng'iroqda bu joy bo'sh.
        if (collapsed)
          Positioned(
            top: padding.top + NewOrderPill.topOffset,
            left: padding.left + 8,
            child: NewOrderPill(
              key: ValueKey('pill-${c.id}'),
              label: l.newOrderBannerTitle,
              until: c.item.deadlineAt,
              actionLabel: l.newOrderBannerOpen,
              onTap: () => _controller.expand(c.id),
            ),
          ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 8,
          left: 12,
          right: 12,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: calm
                  ? (cards.isEmpty ? const SizedBox.shrink() : column)
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(0, -0.25), end: Offset.zero).animate(a),
                          child: child,
                        ),
                      ),
                      child: cards.isEmpty ? const SizedBox.shrink(key: ValueKey('none')) : column,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ochiq oyna: kontroller holatidan shu buyurtmaning eng so'nggi ma'lumoti
/// (navbat yangilansa — mijoz va savol; boshqa joyda hal bo'lsa —
/// "Endi javob kerak emas"). Yopilayotganda oxirgi ko'rinishi qoladi.
class _LiveSheet extends ConsumerStatefulWidget {
  const _LiveSheet({required this.id, required this.onOpen, required this.onClose});

  final String id;
  final void Function(String route) onOpen;
  final VoidCallback onClose;

  @override
  ConsumerState<_LiveSheet> createState() => _LiveSheetState();
}

class _LiveSheetState extends ConsumerState<_LiveSheet> {
  NewOrderAlertState? _last;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(newOrderAlertProvider);
    if (s.current?.id == widget.id) _last = s;
    final shown = _last;
    final alert = shown?.current;
    if (shown == null || alert == null) return const SizedBox.shrink();
    return NewOrderSheet(
      alert: alert,
      others: shown.others,
      gone: shown.gone,
      onOpen: widget.onOpen,
      onClose: widget.onClose,
    );
  }
}
