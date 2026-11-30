import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/lock_policy.dart';
import 'package:tezkor_himoya_app/core/security/pbkdf2.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/bio_labels.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_notice_view.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_dots.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_entry_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_keypad.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_step_switcher.dart';

enum _Step { create, repeat, current, fresh, again, off, verify, done, forgot }

/// Ilova qulfi PIN-kodi sahifasi (`Routes.appLockPin`, to'liq ekran, qulf
/// paneli bilan bir xil ko'k panel):
///
/// - `create` — PIN-kod o'ylab topish, takrorlash, "Tayyor" (biometrikani
///   yoqish taklifi bilan);
/// - `change` — joriy kod, yangi kod, takrorlash, "Tayyor";
/// - `off` — qulfni o'chirish uchun joriy kod;
/// - `verify` — qo'shimcha ruxsat (biometrikani yoqish, kechikishni uzaytirish).
///
/// Sozlamada biometrik tugma yo'q (sozlamani faqat PIN-kod o'zgartiradi).
/// Natija: `true` — bajarildi, `null` — bekor qilindi. Ilova fonga o'tsa
/// kiritilganlar o'chadi va birinchi qadamga qaytadi.
class AppLockPinScreen extends ConsumerStatefulWidget {
  const AppLockPinScreen({super.key, required this.mode});

  /// `create` | `change` | `off` | `verify`.
  final String mode;

  /// Ochiq (yoki hali yopilayotgan) PIN-kod sahifalari.
  static final _routes = <TransitionRoute<Object?>>{};

  /// PIN-kod sahifalari yopilish animatsiyasi tugaguncha: go_router `push`
  /// natijasini yopilish BOSHIDA beradi (sahifa hali ustida sirpanmoqda) —
  /// sozlama qatorlari (M17) va Face ID oynasi shundan keyin.
  static Future<void> settled() async {
    await Future.wait([for (final r in _routes) r.completed]);
  }

  @override
  ConsumerState<AppLockPinScreen> createState() => _AppLockPinScreenState();
}

class _AppLockPinScreenState extends ConsumerState<AppLockPinScreen> {
  late final PinEntryController _entry = PinEntryController(length: kPinLength);
  late final AppLifecycleListener _life;
  late _Step _step = _first;
  bool _reverse = false;
  bool _shaking = false;
  bool _working = false;

  /// To'rtinchi raqam kiritildi: nuqtalar bir lahza to'la ko'rinib turadi
  /// (keyingi qadamga o'tishdan oldin), bu paytda raqam qabul qilinmaydi.
  bool _holding = false;
  bool _wasCooldown = false;

  /// Birinchi kiritilgan yangi kod (takrorlash bilan solishtirish uchun).
  Uint8List? _held;

  /// Mahalliy xabar (oddiy kod, mos kelmadi, saqlanmadi) — keyingi raqamgacha.
  String? _local;
  int _dismissedSeq = -1;
  bool _bioBusy = false;
  String? _bioError;
  Timer? _timer;
  Timer? _tick;

  _Step get _first => switch (widget.mode) {
    'create' => _Step.create,
    'change' => _Step.current,
    'off' => _Step.off,
    _ => _Step.verify,
  };

  bool get _isFirst => _step == _first;

  /// Joriy kod tekshiriladigan qadamlar (urinishlar sanaladi).
  bool get _verifyStep => _step == _Step.current || _step == _Step.off || _step == _Step.verify;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onHide: _onHide);
    // "Tayyor" qadamida Face ID / barmoq izini taklif qilish uchun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(appLockProvider.notifier).refreshBiometrics());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && AppLockPinScreen._routes.add(route)) {
      unawaited(route.completed.whenComplete(() => AppLockPinScreen._routes.remove(route)));
    }
  }

  @override
  void dispose() {
    _life.dispose();
    _timer?.cancel();
    _tick?.cancel();
    _zeroHeld();
    _entry.dispose();
    super.dispose();
  }

  void _zeroHeld() {
    final h = _held;
    if (h != null) h.fillRange(0, h.length, 0);
    _held = null;
  }

  /// Fonga o'tdi: kiritilganlar o'chadi, birinchi qadamga (xabarsiz).
  void _onHide() {
    if (!mounted || _step == _Step.done) return;
    _timer?.cancel();
    _zeroHeld();
    _entry.clear();
    setState(() {
      _shaking = false;
      _holding = false;
      _local = null;
      _reverse = true;
      _step = _first;
    });
  }

  void _go(_Step next, {bool reverse = false}) {
    setState(() {
      _reverse = reverse;
      _step = next;
    });
  }

  void _close([bool? result]) {
    if (mounted) Navigator.of(context).pop(result);
  }

  Future<void> _onDigit(int d) async {
    if (_working || _shaking || _holding || _step == _Step.done || _step == _Step.forgot) return;
    final s = ref.read(appLockProvider);
    final ctrl = ref.read(appLockProvider.notifier);
    if (_verifyStep && ctrl.cooldownRemaining() > Duration.zero) return;
    if (_local != null || _dismissedSeq != s.noticeSeq) {
      setState(() {
        _local = null;
        _dismissedSeq = s.noticeSeq;
      });
    }
    if (_entry.add(d)) await _complete();
  }

  Future<void> _complete() async {
    final l = AppLocalizations.of(context);
    final pin = _entry.take();
    switch (_step) {
      case _Step.create || _Step.fresh:
        if (isWeakPin(pin)) {
          pin.fillRange(0, pin.length, 0);
          _fail(l.securityPinWeak);
          return;
        }
        _zeroHeld();
        _held = pin;
        _advanceAfterHold(_step == _Step.create ? _Step.repeat : _Step.again);
      case _Step.repeat || _Step.again:
        final first = _held;
        final same = first != null && constantTimeEquals(first, pin);
        if (!same) {
          pin.fillRange(0, pin.length, 0);
          _zeroHeld();
          final back = _step == _Step.repeat ? _Step.create : _Step.fresh;
          _fail(l.securityPinMismatch, then: () => _go(back, reverse: true), after: const Duration(milliseconds: 700));
          return;
        }
        _zeroHeld();
        await _save(pin);
      case _Step.current || _Step.off || _Step.verify:
        await _verify(pin);
      case _Step.done || _Step.forgot:
        pin.fillRange(0, pin.length, 0);
    }
  }

  /// To'rtinchi nuqta ham to'lib ko'rinsin (M2): ~200 ms ushlab, so'ng
  /// tozalab keyingi qadamga ("harakatni kamaytirish"da darhol).
  void _advanceAfterHold(_Step next) {
    setState(() => _holding = true);
    _timer?.cancel();
    _timer = Timer(lockReduceMotion(context) ? Duration.zero : const Duration(milliseconds: 200), () {
      _timer = null;
      if (!mounted) return;
      _entry.clear();
      setState(() => _holding = false);
      _go(next);
    });
  }

  /// Yangi kodni saqlash (yoqish yoki almashtirish).
  Future<void> _save(Uint8List pin) async {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(appLockProvider.notifier);
    setState(() => _working = true);
    _entry.verifying = true;
    final create = widget.mode == 'create';
    final r = create ? await ctrl.enable(pin) : await ctrl.changePin(pin);
    if (!mounted) return;
    _entry.verifying = false;
    setState(() => _working = false);
    switch (r) {
      case LockOpResult.ok:
        unawaited(HapticFeedback.mediumImpact());
        _entry.clear();
        _go(_Step.done);
      case LockOpResult.needsPin:
        _entry.clear();
        _go(_first, reverse: true);
      case LockOpResult.failed || LockOpResult.cancelled || LockOpResult.lockedOut || LockOpResult.unavailable:
        _entry.clear();
        setState(() => _local = l.securitySaveFailed);
        _go(create ? _Step.create : _Step.fresh, reverse: true);
    }
  }

  Future<void> _verify(Uint8List pin) async {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(appLockProvider.notifier);
    final purpose = switch (_step) {
      _Step.current => PinPurpose.change,
      _Step.off => PinPurpose.off,
      _ => PinPurpose.sudo,
    };
    setState(() => _working = true);
    _entry.verifying = true;
    final r = await ctrl.verifyForSettings(pin, purpose);
    if (!mounted) return;
    _entry.verifying = false;
    setState(() => _working = false);
    switch (r) {
      case PinOk():
        _entry.clear();
        if (_step == _Step.current) {
          _go(_Step.fresh);
        } else {
          if (_step == _Step.off) unawaited(HapticFeedback.mediumImpact());
          _close(true);
        }
      case PinWrong() || PinSignedOut():
        unawaited(HapticFeedback.heavyImpact());
        _fail(null);
      case PinError(:final saveFailed):
        _entry.clear();
        if (saveFailed) setState(() => _local = l.securitySaveFailed);
      case PinBlocked() || PinBusy():
        _entry.clear();
    }
  }

  /// Silkinish (M6); [message] — mahalliy xabar; [then] — keyin.
  void _fail(String? message, {VoidCallback? then, Duration? after}) {
    _entry.fail();
    final reduce = lockReduceMotion(context);
    setState(() {
      _shaking = true;
      _local = message;
    });
    _timer?.cancel();
    _timer = Timer(reduce ? Duration.zero : (after ?? LockMotion.shake + LockMotion.resetHold), () {
      _timer = null;
      if (!mounted) return;
      _entry.reset();
      setState(() => _shaking = false);
      then?.call();
    });
  }

  Future<void> _enableBio() async {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(appLockProvider.notifier);
    final kind = ref.read(appLockProvider).bio.kind;
    setState(() {
      _bioBusy = true;
      _bioError = null;
    });
    var r = await ctrl.setBiometric(true, bioEnableTexts(l, kind));
    if (r == LockOpResult.needsPin && mounted) {
      // 2 daqiqalik ruxsat tugagan (ilova fonga o'tgan) — avval PIN-kod, keyin tizim oynasi.
      setState(() => _bioBusy = false);
      final ok = await context.push<bool>(Routes.appLockPin('verify'));
      if (ok != true || !mounted) return;
      setState(() => _bioBusy = true);
      r = await ctrl.setBiometric(true, bioEnableTexts(l, kind));
    }
    if (!mounted) return;
    setState(() => _bioBusy = false);
    switch (r) {
      case LockOpResult.ok:
        _close(true);
      case LockOpResult.cancelled || LockOpResult.needsPin:
        break;
      case LockOpResult.lockedOut:
        setState(() => _bioError = l.securityBioLocked(bioName(l, ref.read(appLockProvider).bio.kind)));
      case LockOpResult.failed || LockOpResult.unavailable:
        setState(() => _bioError = l.securityBioEnableFailed);
    }
  }

  void _syncTick(bool cooldown) {
    if (cooldown && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!cooldown && _tick != null) {
      _tick?.cancel();
      _tick = null;
    }
  }

  PinHeaderText _textsOf(AppLocalizations l, _Step step) => switch (step) {
    _Step.create => (title: l.securityPinCreateTitle, body: l.securityPinCreateText),
    _Step.repeat || _Step.again => (title: l.securityPinRepeatTitle, body: l.securityPinRepeatText),
    _Step.current => (title: l.securityPinCurrentTitle, body: null),
    _Step.fresh => (title: l.securityPinNewTitle, body: l.securityPinCreateText),
    _Step.off => (title: l.securityPinOffTitle, body: null),
    _Step.verify => (title: l.securityPinVerifyTitle, body: null),
    // Ichki ko'rinishlar — birinchi qadam matni bilan (joy o'zgarmasin).
    _Step.done || _Step.forgot => _textsOf(l, _first),
  };

  /// Shu rejimdagi hamma qadamlar matni — sarlavha joyi eng balandi bo'yicha
  /// (belgi, nuqtalar va klaviatura qadam almashganda siljimaydi).
  List<PinHeaderText> _reserve(AppLocalizations l) => [
    for (final step in switch (widget.mode) {
      'create' => const [_Step.create, _Step.repeat],
      'change' => const [_Step.current, _Step.fresh, _Step.again],
      'off' => const [_Step.off],
      _ => const [_Step.verify],
    })
      _textsOf(l, step),
  ];

  String? _noticeText(AppLocalizations l, AppLockState s, bool cooldown) {
    if (_local != null) return _local;
    if (!_verifyStep) return null;
    final notice = s.noticeSeq == _dismissedSeq ? null : s.notice;
    if (notice == LockNotice.wrong) return cooldown ? l.securityLockCooldown : l.securityLockWrong;
    if (notice == LockNotice.verifyFailed) return l.securityVerifyFailed;
    if (cooldown) return l.securityLockCooldown;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(appLockProvider);
    final ctrl = ref.read(appLockProvider.notifier);
    final left = _verifyStep ? ctrl.cooldownRemaining() : Duration.zero;
    final cooldown = _verifyStep && s.inCooldown && left > Duration.zero;
    _syncTick(cooldown);
    final time = cooldown ? formatCountdown((left.inMilliseconds / 1000).ceil()) : null;
    // Kutish boshlanganda va tugaganda eski "Noto'g'ri PIN-kod" yopiladi.
    if (cooldown != _wasCooldown) _dismissedSeq = s.noticeSeq;
    _wasCooldown = cooldown;
    final texts = _textsOf(l, _step);
    final warn = _verifyStep && s.failed >= 5 && s.failed < kMaxFailures
        ? l.securityLockWarnSignOut(kMaxFailures - s.failed)
        : null;
    final verifying = s.verifying || _working;
    final canType = !verifying && !_shaking && !_holding && !cooldown && !s.busy;

    Widget? view;
    if (_step == _Step.done) view = _doneView(l, s);
    if (_step == _Step.forgot) {
      view = LockNoticeView(
        title: l.securityForgotTitle,
        text: l.securityForgotText,
        primaryLabel: l.securityForgotConfirm,
        primaryBusy: s.busy,
        onPrimary: s.busy ? null : () => unawaited(ctrl.forgotPin()),
        secondaryLabel: l.commonCancel,
        onSecondary: s.busy ? null : () => _go(_first, reverse: true),
      );
    }

    final done = _step == _Step.done;
    final first = _isFirst || done;
    // "Tayyor" qadamida yopish tugmasi yo'q (qulf allaqachon yoqilgan — "Tayyor"/"Keyinroq"
    // o'zi yopadi); joy saqlanadi — panel siljimaydi.
    final topBar = Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 4),
        child: AnimatedOpacity(
          opacity: done ? 0 : 1,
          duration: lockDur(context, const Duration(milliseconds: 200)),
          child: IgnorePointer(
            ignoring: done,
            child: ExcludeSemantics(
              excluding: done,
              child: _PanelIconButton(
                icon: first ? AppIcons.close : AppIcons.back,
                label: first ? l.commonClose : l.commonBack,
                onTap: verifying ? null : () => _back(first),
              ),
            ),
          ),
        ),
      ),
    );

    return PopScope<bool>(
      canPop: first && !verifying && !done,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || verifying) return;
        // "Tayyor": qulf yoqilgan — orqaga ham "bajarildi".
        if (done) return _close(true);
        _back(first);
      },
      child: Material(
        type: MaterialType.transparency,
        child: PinPanel(
          topBar: topBar,
          titleText: texts.title,
          bodyText: texts.body,
          headerReserve: _reserve(l),
          titleBlock: PinStepSwitcher(
            stepKey: _step,
            reverse: _reverse,
            child: PinTitleBlock(title: texts.title, body: texts.body),
          ),
          status: PinDots(controller: _entry, cooldown: time),
          message: PinMessageLine(
            line1: _noticeText(l, s, cooldown),
            line2: warn,
            strongLine2: warn != null && s.attemptsLeft <= 2,
            verifying: verifying ? l.securityLockVerifying : null,
          ),
          keypad: (m) => ListenableBuilder(
            listenable: _entry,
            builder: (context, _) => PinKeypad(
              metrics: m,
              enabled: canType,
              dim: cooldown ? 0.35 : (verifying ? 0.6 : 1),
              showBackspace: _entry.count > 0 && !_entry.error && !verifying,
              onDigit: (d) => unawaited(_onDigit(d)),
              onBackspace: _entry.backspace,
              onClear: _entry.clear,
            ),
          ),
          footer: _verifyStep
              ? PanelTextButton(
                  label: l.securityLockForgot,
                  singleLine: true,
                  onPressed: verifying ? null : () => _go(_Step.forgot),
                )
              : null,
          view: view,
          viewKey: _step,
          viewHidesMark: done,
        ),
      ),
    );
  }

  void _back(bool first) {
    if (first) return _close();
    _timer?.cancel();
    _zeroHeld();
    _entry.clear();
    setState(() {
      _local = null;
      _shaking = false;
      _holding = false;
    });
    final prev = switch (_step) {
      _Step.repeat => _Step.create,
      _Step.fresh => _Step.current,
      _Step.again => _Step.fresh,
      _ => _first,
    };
    _go(prev, reverse: true);
  }

  Widget _doneView(AppLocalizations l, AppLockState s) {
    if (widget.mode != 'create') {
      return LockNoticeView(
        icon: AppIcons.duoCheckCircle,
        iconSize: 96,
        doneStyle: true,
        title: l.securityPinChangedTitle,
        text: l.securityPinChangedText,
        primaryLabel: l.commonDone,
        onPrimary: () => _close(true),
      );
    }
    final bio = s.bio;
    if (bio.ready) {
      return LockNoticeView(
        icon: AppIcons.duoCheckCircle,
        iconSize: 96,
        doneStyle: true,
        title: l.securityPinDoneTitle,
        text: l.securityPinDoneText,
        extra: _bioError ?? l.securityBioOfferText,
        primaryLabel: bioEnableCta(l, bio.kind),
        primaryBusy: _bioBusy,
        onPrimary: _bioBusy ? null : () => unawaited(_enableBio()),
        secondaryLabel: l.securityLater,
        onSecondary: _bioBusy ? null : () => _close(true),
      );
    }
    return LockNoticeView(
      icon: AppIcons.duoCheckCircle,
      iconSize: 96,
      doneStyle: true,
      title: l.securityPinDoneTitle,
      text: l.securityPinDoneText,
      primaryLabel: l.commonDone,
      onPrimary: () => _close(true),
    );
  }
}

/// Paneldagi yopish / orqaga tugmasi (48 × 48, oq belgi).
class _PanelIconButton extends StatelessWidget {
  const _PanelIconButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox.square(
          dimension: 48,
          child: Icon(icon, size: 24, color: cs.onPrimary.withValues(alpha: onTap == null ? 0.5 : 1)),
        ),
      ),
    );
  }
}
