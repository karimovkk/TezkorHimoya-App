import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable, visibleForTesting;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

/// Har soniyada qayta chiziladigan qolgan vaqt (2026-11-20; Buyurtmalardagi
/// sanoq — endi umumiy: advokatning javob va topshirish muddatlari ham).
/// Muddat o'tsa [onExpired] shu muddat uchun bir marta chaqiriladi; yangi
/// muddat kelsa (boshqa ijrochi, yangi taklif) hisob qaytadan boshlanadi —
/// qayta o'qilgan ma'lumotdagi o'sha muddat esa yangi emas.
///
/// - Hamma sanoq bitta umumiy soniya soatiga yoziladi (2026-11-21, issiqlik
///   tekshiruvi): ekrandagi bir nechta sanoq bitta tikda, bitta kadrda
///   yangilanadi (har biri o'z taymeri bilan soniyasiga bir necha kadr emas).
///   Faqat [builder] qayta quriladi — sanoq atrofidagi og'ir qismlarni
///   (karta boshi, kuzatuv) chaqiruvchi builder'dan tashqarida quradi.
/// - Ko'rinmasa (boshqa tab, ustida sahifa — `TickerMode`) sanoq soatdan
///   chiqadi; ilova fonda bo'lsa soatning o'zi to'xtaydi. Qaytganda darhol
///   yangilanadi (o'sha paytda muddat o'tgan bo'lsa — [onExpired]).
///   Ko'rinadigan sanoq qolmasa — soat to'xtaydi (kadr ham, taymer ham yo'q).
/// - [warnBelow] (advokat sanoqlari — [lawyerWarn], egasi qarori
///   2026-11-20): qolgan vaqt undan kam bo'lsa va muddat o'tganda sanoq
///   "ogohlantirish" holatida — [builder] ichida [warningOf] /
///   [toneOf] qizilni beradi. null (standart) — ogohlantirish yo'q
///   (mijoz buyurtmalaridagi sanoq o'zgarmaydi).
/// - [skipPastExpiry] (advokat ro'yxatlari, 2026-11-21): muddat sanoq
///   ko'ringanda (yoki yangi muddat kelganda) allaqachon o'tgan bo'lsa,
///   [onExpired] chaqirilmaydi — faqat ko'z oldida tugagan muddat uchun.
///   Ro'yxat qayta qurilganda (filtr almashdi) muddati o'tgan har karta
///   qayta-qayta yangilash so'rovi yubormasin.
///
/// Web: `useCountdown` (`law/lib/useCountdown.ts`, muddatga bog'liq).
class CaseCountdown extends StatefulWidget {
  const CaseCountdown({
    super.key,
    required this.until,
    required this.builder,
    this.onExpired,
    this.warnBelow,
    this.skipPastExpiry = false,
  });

  final DateTime until;

  /// [left] — qolgan vaqt (0 dan kam emas). Ichidagi `context` da
  /// [warningOf] ishlaydi.
  final Widget Function(BuildContext context, Duration left) builder;
  final VoidCallback? onExpired;
  final Duration? warnBelow;

  /// Ko'ringanda o'tib bo'lgan muddat uchun [onExpired] chaqirilmaydi.
  final bool skipPastExpiry;

  /// Advokatning javob va topshirish sanoqlari: 5 daqiqadan kam qolganda
  /// qizil (egasi qarori, 2026-11-20).
  static const lawyerWarn = Duration(minutes: 5);

  /// [left] qolganda ogohlantirish (qizil) kerakmi: [warnBelow] berilgan va
  /// qolgani undan kam (muddat o'tgani — 0 — ham shunga kiradi).
  static bool warns(Duration left, Duration? warnBelow) => warnBelow != null && left < warnBelow;

  /// [builder] ichida: shu sanoq ogohlantirish holatidami.
  static bool warningOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_CountdownScope>()?.warning ?? false;

  /// [builder] ichida: holat qatori ohangi — odatda ko'k, ogohlantirishda qizil.
  static StateBarTone toneOf(BuildContext context, {StateBarTone normal = StateBarTone.info}) =>
      warningOf(context) ? StateBarTone.danger : normal;

  /// [builder] ichida: vaqt (son) rangi — odatda [normal] (standart `primary`),
  /// ogohlantirishda qizil.
  static Color colorOf(BuildContext context, {Color? normal}) {
    final cs = Theme.of(context).colorScheme;
    return warningOf(context) ? cs.error : (normal ?? cs.primary);
  }

  /// Umumiy soatga yozilgan (ko'rinib turgan, muddati o'tmagan) sanoqlar
  /// soni — testlar uchun.
  @visibleForTesting
  static int get debugTickingCount => _SecondClock.instance._listeners.length;

  /// Umumiy soat yurib turibdimi (taymer bor) — testlar uchun.
  @visibleForTesting
  static bool get debugClockRunning => _SecondClock.instance._timer != null;

  @override
  State<CaseCountdown> createState() => _CaseCountdownState();
}

/// Hamma sanoqlar uchun bitta soniya soati: ko'rinib turgan sanoqlar unga
/// yoziladi, soat ularni bitta taymer tikida yangilaydi. Ilova fonda —
/// to'xtaydi, qaytganda darhol bir tik beradi. Yozilgan sanoq qolmasa
/// taymer ham, ilova holati kuzatuvchisi ham olib tashlanadi.
class _SecondClock with WidgetsBindingObserver {
  _SecondClock._();

  static final instance = _SecondClock._();

  final _listeners = <_CaseCountdownState>{};
  Timer? _timer;

  /// Fondan qaytgandagi darhol tik (hamma sanoq bitta kadrda).
  Timer? _kick;
  bool _observing = false;

  /// Ilova old fonda (`inactive` ham — masalan, tizim oynasi ochiq).
  static bool get _foreground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
  }

  void add(_CaseCountdownState s) {
    if (!_listeners.add(s)) return;
    if (!_observing) {
      _observing = true;
      WidgetsBinding.instance.addObserver(this);
    }
    _start();
  }

  void remove(_CaseCountdownState s) {
    if (!_listeners.remove(s) || _listeners.isNotEmpty) return;
    _stop();
    if (_observing) {
      _observing = false;
      WidgetsBinding.instance.removeObserver(this);
    }
  }

  void _start() {
    if (_timer != null || _listeners.isEmpty || !_foreground) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _kick?.cancel();
    _kick = null;
  }

  void _tick() {
    // Ro'yxat nusxasi: tik paytida sanoq soatdan chiqishi mumkin (muddat o'tdi).
    for (final s in _listeners.toList()) {
      s._onSecond();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_foreground) {
      _stop();
      return;
    }
    if (_timer != null || _listeners.isEmpty) return;
    _start();
    // Fondan qaytdi: darhol bir tik (qurish paytida emas — taymer orqali).
    _kick ??= Timer(Duration.zero, () {
      _kick = null;
      _tick();
    });
  }
}

class _CaseCountdownState extends State<CaseCountdown> {
  ValueListenable<TickerModeData>? _mode;

  /// Shu muddat uchun [CaseCountdown.onExpired] chaqirilgan (hisob tugagan).
  bool _done = false;

  /// Shu muddat birinchi ko'ringanda hali o'tmagan edi ([CaseCountdown.skipPastExpiry]).
  /// Yaratilganda hisoblanadi: kechiktirilgan (`late … =`) hisob birinchi marta
  /// muddat o'tgandan keyin o'qilardi — jonli ko'ringan sanoqda ham
  /// [CaseCountdown.onExpired] chaqirilmasdi (2026-11-23, w2-orders).
  late bool _seenLive;

  static bool _isLive(DateTime until) => until.difference(DateTime.now().toUtc()) > Duration.zero;

  /// Ko'rinmagani uchun soatdan chiqqan: qaytganda darhol yangilanadi.
  bool _stale = false;

  /// Darhol yangilash (ko'ringanda, fondan qaytganda) — qurish paytida emas.
  Timer? _refresh;

  bool get _enabled => _mode?.value.enabled ?? true;

  @override
  void initState() {
    super.initState();
    _seenLive = _isLive(widget.until);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listenMode();
  }

  @override
  void activate() {
    super.activate();
    _listenMode();
  }

  @override
  void deactivate() {
    // Daraxtdan olindi (boshqa joyga ko'chishi mumkin): qaytguncha soatda emas.
    _unsubscribe();
    super.deactivate();
  }

  @override
  void didUpdateWidget(CaseCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Yangi muddat (boshqa ijrochi, yangi taklif): hisob qaytadan boshlanadi.
    // Qayta o'qilgan ma'lumotdagi o'sha muddat esa yangi muddat emas.
    if (!oldWidget.until.isAtSameMomentAs(widget.until)) {
      _done = false;
      _stale = false;
      _seenLive = _isLive(widget.until);
      _sync();
    }
  }

  @override
  void dispose() {
    _unsubscribe();
    _mode?.removeListener(_sync);
    super.dispose();
  }

  void _listenMode() {
    final next = TickerMode.getValuesNotifier(context);
    if (!identical(next, _mode)) {
      _mode?.removeListener(_sync);
      _mode = next..addListener(_sync);
    }
    _sync();
  }

  void _unsubscribe() {
    _refresh?.cancel();
    _refresh = null;
    _SecondClock.instance.remove(this);
  }

  /// Ko'rinib turganda — soatda; ko'rinmasa — soatdan chiqadi. Qaytganda
  /// darhol bir marta yangilanadi (taymer orqali, shuning uchun bu yerda
  /// `setState` yo'q — `TickerMode` qurish paytida o'zgaradi).
  void _sync() {
    if (!mounted || _done) {
      _unsubscribe();
      return;
    }
    final ticking = _SecondClock.instance._listeners.contains(this);
    if (!_enabled) {
      if (ticking) {
        _unsubscribe();
        _stale = true;
      }
      return;
    }
    if (ticking) return;
    _SecondClock.instance.add(this);
    if (_stale) {
      _stale = false;
      _refreshSoon();
    }
  }

  void _refreshSoon() {
    _refresh?.cancel();
    _refresh = Timer(Duration.zero, () {
      _refresh = null;
      _onSecond();
    });
  }

  /// Soat tiki: qayta chiziladi; muddat o'tgan bo'lsa — hisob to'xtaydi,
  /// [CaseCountdown.onExpired] shu muddat uchun bir marta.
  void _onSecond() {
    if (!mounted || _done) return;
    setState(() {});
    if (widget.until.difference(DateTime.now().toUtc()) > Duration.zero) return;
    _done = true;
    _unsubscribe();
    if (widget.skipPastExpiry && !_seenLive) return;
    widget.onExpired?.call();
  }

  @override
  Widget build(BuildContext context) {
    final raw = widget.until.difference(DateTime.now().toUtc());
    final left = raw.isNegative ? Duration.zero : raw;
    return _CountdownScope(
      warning: CaseCountdown.warns(left, widget.warnBelow),
      child: Builder(builder: (context) => widget.builder(context, left)),
    );
  }
}

/// Sanoqning ogohlantirish holati ichki vidjetlar uchun ([CaseCountdown.warningOf]).
class _CountdownScope extends InheritedWidget {
  const _CountdownScope({required this.warning, required super.child});

  final bool warning;

  @override
  bool updateShouldNotify(_CountdownScope old) => old.warning != warning;
}
