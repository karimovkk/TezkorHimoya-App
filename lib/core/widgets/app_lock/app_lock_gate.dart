import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/launch/launch_hold.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/lock_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/intro_replica.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_reveal_view.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_screen.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/privacy_cover.dart';

/// Tashqaridan ochish so'rovlari qulf qatlami butunlay olib tashlanguncha
/// (va yana 100 ms) kutadi (`launchHoldProvider`).
const appLockLayerHold = #appLockLayer;

/// Qulf qatlami kontentni yopib turibdimi (pastki native menyu shunga qarab
/// yashirinadi — `AppTabBar.lockAware`). Riverpod emas: yopiq kontent ostida
/// iste'molchilar to'xtatilgan bo'ladi.
class AppLockScope extends InheritedWidget {
  const AppLockScope({super.key, required this.covering, required super.child});

  final bool covering;

  /// Ota-bobolarda qulf yo'q bo'lsa — false.
  static bool coveringOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLockScope>()?.covering ?? false;

  @override
  bool updateShouldNotify(AppLockScope old) => old.covering != covering;
}

enum _Layer { none, cover, replica, panel }

enum _Exit { unlock, fade, cover, replica }

/// Ilova qulfi darvozasi — `MaterialApp.builder` ichida, router ustida.
///
/// Kontent ([child]) hech qachon olib tashlanmaydi va qayta joylashmaydi
/// (sahifalar, yozilgan matn va holat saqlanadi) — faqat bayroqlar o'zgaradi:
/// qulf turganda kontent chizilmaydi (`Offstage`), bosilmaydi, fokus va ekran
/// o'quvchidan chiqariladi, animatsiyalari to'xtaydi (`TickerMode`). Ustida
/// qatlam: maxfiylik pardasi, kirish animatsiyasi nusxasi yoki qulf paneli.
///
/// Qatlam navigator va `Overlay` dan tashqarida — unda dialog, pastki oyna,
/// SnackBar, matn maydoni va tooltip ishlatilmaydi.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({
    super.key,
    required this.child,
    this.incomingCall = false,
    this.callLayer,
    this.callBanner,
    this.onRevealed,
  });

  final Widget child;

  /// Kiruvchi qo'ng'iroq jiringlamoqda (qulf ekranida yozuv chiqadi).
  final bool incomingCall;

  /// Qo'ng'iroq qatlami (`app.dart` beradi — yadro bo'limlarni bilmaydi; egasi
  /// qarori 2026-11-21): qulf paneli USTIDA chiziladi — kiruvchi qo'ng'iroqda
  /// faqat "Rad etish" / "Qabul qilish", davom etayotgan qo'ng'iroqda faqat
  /// qo'ng'iroq tugmalari. Kontent qulf ortida qoladi. Qatlam turganda panel
  /// bosilmaydi, ekran o'quvchidan chiqariladi va biometrik so'rov o'zi
  /// ochilmaydi. null — yo'q (yoki yig'ilgan — PIN klaviatura ko'rinadi).
  final Widget? callLayer;

  /// Panel tepasidagi qo'ng'iroq yozuvi ([incomingCall] yozuvi o'rnida):
  /// qatlam yig'ilganda — «Qo'ng'iroqqa qaytish · 03:12».
  final Widget? callBanner;

  /// Qulf paneli (yoki nusxa) butunlay olib tashlangach, 100 ms dan keyin.
  final VoidCallback? onRevealed;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate> with WidgetsBindingObserver, TickerProviderStateMixin {
  _Layer _layer = _Layer.none;

  /// Panel sovuq ochilishdan (M10) keldi — [LockRevealView] bilan.
  bool _coldPanel = false;
  _Exit? _exitKind;
  bool _holdTickers = false;
  bool _signOutHold = false;
  bool _wasLocking = false;
  bool _layerHeld = false;
  bool? _lastCanPop;
  bool? _dispatchedCanPop;
  AuthStatus? _session;
  List<Color>? _colors;

  late final AnimationController _enter = AnimationController(vsync: this);
  late final AnimationController _exit = AnimationController(vsync: this);
  final _forgot = ValueNotifier<bool>(false);
  final _screenKey = GlobalKey(debugLabel: 'LockScreen');
  _LockPopEntry? _popEntry;

  Timer? _holdTimer;
  Timer? _signOutTimer;
  Timer? _revealTimer;

  /// iOS: fondan qaytishda native parda hali ustida — M11 u olinguncha kutadi.
  Timer? _enterDelay;

  bool get _covering => _layer != _Layer.none;
  bool get _locking => _layer == _Layer.replica || _layer == _Layer.panel;
  bool get _exiting => _exitKind != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _forgot.addListener(_onForgot);
    ref.listenManual(appLockProvider, (_, _) => _sync());
    ref.listenManual(introDoneProvider, (_, _) => _sync());
    ref.listenManual(sessionProvider.select((s) => s.status), (_, _) => _sync());
    _sync(initial: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _forgot.removeListener(_onForgot);
    _unregisterPopEntry();
    _holdTimer?.cancel();
    _signOutTimer?.cancel();
    _revealTimer?.cancel();
    _enterDelay?.cancel();
    _enter.dispose();
    _exit.dispose();
    _forgot.dispose();
    super.dispose();
  }

  bool get _reduce {
    final f = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
    return f.disableAnimations || f.reduceMotion;
  }

  Duration _d(Duration d) => _reduce ? Duration.zero : d;

  // ── Qatlam holat mashinasi ──────────────────────────────────────────

  void _sync({bool initial = false}) {
    if (!mounted) return;
    final s = ref.read(appLockProvider);
    final intro = ref.read(introDoneProvider);
    _watchSignOut(ref.read(sessionProvider).status);
    final lockingPhase =
        s.terminal ||
        s.phase == AppLockPhase.checking ||
        s.phase == AppLockPhase.locked ||
        s.phase == AppLockPhase.error;
    final resolved = s.terminal || s.phase == AppLockPhase.locked || s.phase == AppLockPhase.error;
    final wantPanel = (intro && lockingPhase) || (_signOutHold && _locking);
    final wantCover = !wantPanel && s.cover && s.phase == AppLockPhase.open;
    final before = (_layer, _exitKind, _coldPanel);

    switch (_layer) {
      case _Layer.none || _Layer.cover:
        if (wantPanel) {
          _stopExit();
          final wasNone = _layer == _Layer.none;
          if (s.entryKind == LockEntryKind.cold && wasNone) {
            _startHoldTickers();
            if (resolved && _reduce) {
              _showPanel(cold: false);
            } else {
              _layer = _Layer.replica;
              if (resolved) _showPanel(cold: true);
            }
          } else {
            _showPanel(cold: false);
          }
        } else if (wantCover) {
          if (_layer == _Layer.none || _exitKind == _Exit.cover) {
            _stopExit();
            _layer = _Layer.cover;
          }
        } else if (_layer == _Layer.cover && _exitKind == null) {
          _startExit(_Exit.cover, LockMotion.coverOut);
        }
      case _Layer.replica:
        if (!wantPanel) {
          if (_exitKind == null) _startExit(_Exit.replica, const Duration(milliseconds: 220));
        } else {
          if (_exitKind != null) _stopExit();
          if (resolved) _showPanel(cold: !_reduce);
        }
      case _Layer.panel:
        if (!wantPanel) {
          if (_exitKind == null) {
            if (s.phase == AppLockPhase.open) {
              unawaited(HapticFeedback.mediumImpact());
              _startExit(_Exit.unlock, LockMotion.unlock);
            } else {
              _startExit(_Exit.fade, LockMotion.fadeOut);
            }
          }
        } else if (_exitKind != null) {
          _stopExit();
        }
    }

    _syncLayerHold();
    _syncNavigation();
    if (!initial && before != (_layer, _exitKind, _coldPanel)) setState(() {});
  }

  void _showPanel({required bool cold}) {
    _layer = _Layer.panel;
    _coldPanel = cold;
    _forgot.value = false;
    _enterDelay?.cancel();
    _enterDelay = null;
    _enter
      ..stop()
      ..duration = _d(cold ? LockMotion.revealTotal : LockMotion.resumeTotal)
      ..value = 0;
    if (_reduce) {
      _enter.value = 1;
      return;
    }
    // iOS, fondan qaytish: ilova ustida native parda bor (u Dart'dagi bilan bir
    // xil ko'rinishda) va ~2 kadr + 80 ms da olinadi. Panelning birinchi kadri
    // pardaning aynan o'zi — M11 parda olingach boshlanadi, aks holda belgining
    // suzishi parda ostida o'tib ketardi.
    final behindNative =
        !cold &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        ref.read(appLockProvider).entryKind == LockEntryKind.resume;
    if (behindNative) {
      _enterDelay = Timer(LockMotion.nativeRevealHold, () {
        _enterDelay = null;
        if (mounted && _layer == _Layer.panel) unawaited(_enter.forward().orCancel.catchError((_) {}));
      });
    } else {
      unawaited(_enter.forward().orCancel.catchError((_) {}));
    }
  }

  void _startExit(_Exit kind, Duration d) {
    _exitKind = kind;
    _exit
      ..stop()
      ..duration = _d(d)
      ..value = 0;
    if (_reduce || d == Duration.zero) {
      // Keyingi kadrda (holat yangilanib ulgursin).
      scheduleMicrotask(() {
        if (mounted && _exitKind == kind) _finishExit();
      });
      return;
    }
    unawaited(
      _exit.forward().orCancel.then((_) {
        if (mounted && _exitKind == kind) _finishExit();
      }, onError: (_) {}),
    );
  }

  void _stopExit() {
    if (_exitKind == null) return;
    _exitKind = null;
    _exit
      ..stop()
      ..value = 0;
  }

  void _finishExit() {
    _exitKind = null;
    _exit.value = 0;
    _layer = _Layer.none;
    _coldPanel = false;
    _forgot.value = false;
    setState(() {});
    _syncNavigation();
    // Qulf qatlami ko'rsatilgan va hali "ochildi" deyilmagan bo'lsa — qaysi
    // chiqish tugaganidan qat'i nazar (qulf ochilishi ustiga parda tushib, u
    // so'ngan bo'lsa ham) 100 ms dan keyin.
    if (_layerHeld) _scheduleReveal();
    // Shu orada yana qulflangan bo'lishi mumkin.
    _sync();
  }

  /// Qulf qatlami butunlay olib tashlandi: tashqi ochishlar ushlab turilmaydi,
  /// [AppLockGate.onRevealed]. Parda (ilova bir lahza fonga) qulf emas —
  /// kutilmaydi; faqat yana qulflansa bekor bo'ladi.
  void _scheduleReveal() {
    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 100), () {
      _revealTimer = null;
      if (!mounted || _locking || !_layerHeld) return;
      _releaseLayerHold();
      widget.onRevealed?.call();
    });
  }

  void _startHoldTickers() {
    _holdTickers = true;
    _holdTimer?.cancel();
    _holdTimer = Timer(kTransitionHold, () {
      _holdTimer = null;
      if (!mounted) return;
      setState(() => _holdTickers = false);
    });
  }

  /// Panel ostida hisobdan chiqildi: yo'naltirish (xush kelibsiz sahifasi)
  /// panel ostida tugashi uchun 600 ms kutiladi, so'ng panel so'nadi (M18).
  void _watchSignOut(AuthStatus status) {
    final was = _session;
    _session = status;
    if (status != AuthStatus.signedOut || was == null || was == AuthStatus.signedOut || !_locking) return;
    _signOutHold = true;
    _startHoldTickers();
    _signOutTimer?.cancel();
    _signOutTimer = Timer(kTransitionHold, () {
      _signOutTimer = null;
      _signOutHold = false;
      _sync();
    });
  }

  // ── Tashqi ochishlar ────────────────────────────────────────────────

  void _syncLayerHold() {
    if (_locking && !_layerHeld) {
      _layerHeld = true;
      _revealTimer?.cancel();
      _revealTimer = null;
      scheduleMicrotask(() {
        if (mounted && _layerHeld) ref.read(launchHoldProvider.notifier).hold(appLockLayerHold);
      });
    }
  }

  void _releaseLayerHold() {
    if (!_layerHeld) return;
    _layerHeld = false;
    ref.read(launchHoldProvider.notifier).release(appLockLayerHold);
  }

  // ── Orqaga tugmasi ──────────────────────────────────────────────────

  void _onForgot() {
    if (_forgot.value && _locking) {
      _registerPopEntry();
    } else {
      _unregisterPopEntry();
    }
    _syncNavigation();
  }

  /// Tizimga kim "orqaga"ni boshqarishini aytish: qulf klaviaturasida — tizim
  /// (ilova fonga o'tadi), "unutdingizmi"da — biz (klaviaturaga qaytadi),
  /// qulf ochilgach — router.
  void _syncNavigation() {
    if (!_locking && !_wasLocking) return;
    _wasLocking = _locking;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final value = _locking ? _forgot.value : (_lastCanPop ?? true);
      if (!_locking && _dispatchedCanPop == null) return;
      if (value == _dispatchedCanPop && _locking) return;
      _dispatchedCanPop = _locking ? value : null;
      NavigationNotification(canHandlePop: value).dispatch(context);
    });
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_locking) return false;
    if (_forgot.value) {
      _forgot.value = false;
      return true;
    }
    // Android: qulfda "orqaga" — ilova fonga (sahifa yopilmaydi).
    if (defaultTargetPlatform == TargetPlatform.android) unawaited(SystemNavigator.pop());
    return true;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => _locking;

  @override
  void handleCommitBackGesture() {
    if (_locking && _forgot.value) _forgot.value = false;
  }

  /// "Unutdingizmi" ochiq turganda ostidagi sahifa orqaga surish bilan
  /// yopilmasin (Android predictive back).
  void _registerPopEntry() {
    if (_popEntry != null) return;
    final nav = rootNavigatorKey.currentState;
    if (nav == null) return;
    Route<Object?>? top;
    nav.popUntil((route) {
      top = route;
      return true;
    });
    final route = top;
    if (route is! ModalRoute<Object?>) return;
    final entry = _LockPopEntry(route);
    route.registerPopEntry(entry);
    _popEntry = entry;
  }

  void _unregisterPopEntry() {
    final entry = _popEntry;
    if (entry == null) return;
    _popEntry = null;
    entry.route.unregisterPopEntry(entry);
    entry.dispose();
  }

  // ── Qurish ──────────────────────────────────────────────────────────

  void _syncColors(ColorScheme cs) {
    final colors = AppColors.menuGradient(cs);
    if (listEquals(colors, _colors)) return;
    _colors = colors;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(appLockProvider.notifier).updateShieldColors(colors);
    });
  }

  Widget _layerWidget(BuildContext context) {
    final mq = MediaQuery.of(context);
    switch (_layer) {
      case _Layer.none:
        return const SizedBox.shrink();
      case _Layer.cover:
        return _fade(_exitKind == _Exit.cover ? Curves.easeOutCubic : null, const PrivacyCover());
      case _Layer.replica:
        return _fade(
          _exitKind == _Exit.replica ? Curves.easeOut : null,
          const AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.dark, child: IntroReplica()),
        );
      case _Layer.panel:
        final call = widget.callLayer;
        final screen = LockScreen(
          key: _screenKey,
          entrance: _coldPanel ? LockEntrance.cold(_enter, mq) : LockEntrance.resume(_enter, mq),
          forgotOpen: _forgot,
          incomingCall: widget.incomingCall,
          callBanner: widget.callBanner,
          callOnTop: call != null,
          exit: _exitKind == _Exit.unlock ? _exit : null,
        );
        final panel = _coldPanel ? LockRevealView(progress: _enter, child: screen) : screen;
        // Qo'ng'iroq qatlami panel ustida; panel ostida qoladi (holati saqlanadi).
        final body = Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: call != null,
              child: ExcludeSemantics(excluding: call != null, child: panel),
            ),
            AnimatedSwitcher(
              duration: _d(const Duration(milliseconds: 220)),
              child: call == null
                  ? const SizedBox.shrink(key: ValueKey('no-call'))
                  : KeyedSubtree(key: const ValueKey('call'), child: call),
            ),
          ],
        );
        return AnimatedBuilder(
          animation: _exit,
          child: body,
          builder: (context, child) {
            final t = _exit.value;
            switch (_exitKind) {
              case _Exit.unlock:
                final v = const Interval(0.2, 1, curve: Curves.easeOutCubic).transform(t);
                return Opacity(
                  opacity: 1 - v,
                  child: Transform.scale(scale: 1 + 0.06 * v, child: child),
                );
              case _Exit.fade:
                return Opacity(opacity: 1 - Curves.easeOutCubic.transform(t), child: child);
              case _Exit.cover || _Exit.replica || null:
                return Opacity(opacity: 1, child: child);
            }
          },
        );
    }
  }

  Widget _fade(Curve? curve, Widget child) {
    if (curve == null) return child;
    return AnimatedBuilder(
      animation: _exit,
      child: child,
      builder: (context, child) => Opacity(opacity: 1 - curve.transform(_exit.value), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    _syncColors(Theme.of(context).colorScheme);
    final covering = _covering;
    final locking = _locking;
    final exiting = _exiting;
    return NotificationListener<NavigationNotification>(
      onNotification: (n) {
        _lastCanPop = n.canHandlePop;
        // Qulf turganda ostidagi router tizimga "orqaga"ni boshqaraman demasin.
        return _locking;
      },
      child: AppLockScope(
        // Qulf ochilayotganda (M12) native menyu kontent bilan birga chiqadi:
        // panel dastlabki ~110 ms da hali shaffof emas, keyin u bilan so'nadi.
        covering: covering && _exitKind != _Exit.unlock,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: covering,
              child: TickerMode(
                enabled: !locking || exiting || _holdTickers,
                child: ExcludeFocus(
                  excluding: locking,
                  child: ExcludeSemantics(
                    excluding: locking,
                    child: Offstage(
                      offstage: covering && !exiting,
                      child: _ContentScale(
                        exit: _exit,
                        active: _exitKind == _Exit.unlock,
                        child: RepaintBoundary(child: widget.child),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (covering)
              Positioned.fill(
                child: Material(type: MaterialType.transparency, child: _layerWidget(context)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Qulf ochilganda kontent 1,02 → 1 masshtabda "joyiga tushadi" (M12).
class _ContentScale extends StatelessWidget {
  const _ContentScale({required this.exit, required this.active, required this.child});

  final Animation<double> exit;
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: exit,
    child: child,
    builder: (context, child) {
      final v = active ? const Interval(120 / 540, 1, curve: Curves.easeOutCubic).transform(exit.value) : 1.0;
      return Transform.scale(scale: active ? 1.02 - 0.02 * v : 1, child: child);
    },
  );
}

/// "Unutdingizmi" ochiqligida ostidagi sahifa orqaga yopilmaydi.
class _LockPopEntry extends PopEntry<Object?> {
  _LockPopEntry(this.route);

  final ModalRoute<Object?> route;
  final _canPop = ValueNotifier<bool>(false);

  @override
  ValueListenable<bool> get canPopNotifier => _canPop;

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {}

  void dispose() => _canPop.dispose();
}
