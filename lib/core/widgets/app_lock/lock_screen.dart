import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/lock_policy.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/bio_labels.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/incoming_call_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/intro_replica.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_notice_view.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_dots.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_entry_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_keypad.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/privacy_cover.dart';

/// Qulf ekraniga kirish animatsiyasi: sovuq ochilish (M10 — belgi splash'dagi
/// joyidan suzib keladi) yoki fondan qaytish (M11 — parda belgisidan).
@immutable
class LockEntrance {
  const LockEntrance._({
    required this.progress,
    required this.markFrom,
    required this.total,
    required this.glideStart,
    required this.glideEnd,
    required this.delays,
    required this.item,
  });

  /// Sovuq ochilish (M10, 1100 ms): belgi 180 ms dan 520 ms davomida
  /// 132 → 52 pt, elementlar +420 ms dan.
  LockEntrance.cold(Animation<double> progress, MediaQueryData mq)
    : this._(
        progress: progress,
        markFrom: introMarkRect(mq),
        total: LockMotion.revealTotal,
        glideStart: LockMotion.revealGlideDelay,
        glideEnd: LockMotion.revealGlideDelay + LockMotion.revealGlide,
        delays: PinEntrance.coldDelays,
        item: const Duration(milliseconds: 380),
      );

  /// Fondan qaytish (M11, 620 ms): belgi pardadagi joyidan 300 ms da.
  LockEntrance.resume(Animation<double> progress, MediaQueryData mq)
    : this._(
        progress: progress,
        markFrom: coverMarkRect(mq),
        total: LockMotion.resumeTotal,
        glideStart: Duration.zero,
        glideEnd: LockMotion.resumeGlide,
        delays: PinEntrance.resumeDelays,
        item: const Duration(milliseconds: 300),
      );

  final Animation<double> progress;
  final Rect markFrom;
  final Duration total;
  final Duration glideStart;
  final Duration glideEnd;
  final Map<PinSlot, Duration> delays;
  final Duration item;

  double get _start => glideStart.inMicroseconds / total.inMicroseconds;
  double get _end => glideEnd.inMicroseconds / total.inMicroseconds;

  /// Belgi suzishi (0..1).
  double glide(double t) => Curves.easeInOutCubic.transform(((t - _start) / (_end - _start)).clamp(0.0, 1.0));

  /// Belgi hali joyiga tushmagan.
  bool gliding(double t) => t < _end;
}

/// Qulf ekrani (panel ichida): sarlavha, nuqtalar, xabar, klaviatura va
/// "PIN-kodni unutdingizmi?"; xato, majburiy chiqish va tasdiq ko'rinishlari.
/// Ism, telefon, avatar yoki SOS yo'q.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({
    super.key,
    this.entrance,
    this.forgotOpen,
    this.incomingCall = false,
    this.callBanner,
    this.callOnTop = false,
    this.exit,
  });

  final LockEntrance? entrance;

  /// "Unutdingizmi" ko'rinishi ochiqmi (gate orqaga tugmasi uchun kuzatadi).
  final ValueNotifier<bool>? forgotOpen;

  /// Kiruvchi qo'ng'iroq jiringlamoqda.
  final bool incomingCall;

  /// Tepadagi qo'ng'iroq yozuvi (bo'lsa — [incomingCall] yozuvi o'rnida):
  /// «Qo'ng'iroqqa qaytish · 03:12».
  final Widget? callBanner;

  /// Panel ustida qo'ng'iroq qatlami turibdi: biometrik so'rov o'zi
  /// ochilmaydi (qo'ng'iroq tugmalarini yopmasin); qatlam yig'ilganda —
  /// qaytishdagidek so'raladi.
  final bool callOnTop;

  /// Qulf ochilishi (M12, 0..1): belgi muhrlanadi, sarlavha va tugmalar so'nadi.
  final Animation<double>? exit;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  late PinEntryController _entry = PinEntryController(length: ref.read(appLockProvider).pinLength);
  late final ValueNotifier<bool> _forgot = widget.forgotOpen ?? ValueNotifier(false);
  late final AppLifecycleListener _life;
  final _markKey = GlobalKey();
  final _stackKey = GlobalKey();

  Timer? _resetTimer;
  Timer? _tick;
  Timer? _auto;
  bool _shaking = false;

  /// Shu xabar raqam bosilgach yashiriladi.
  int _dismissedSeq = -1;
  bool _wasCooldown = false;
  int _scheduledEntry = -1;

  /// Belgi joyi (suzib keluvchi belgi uchun), kadrdan keyin o'lchanadi.
  Rect? _slot;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onHide: _onHide, onResume: _onResume);
    _forgot.addListener(_onForgot);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measureSlot();
      if (ref.read(appLockProvider).phase == AppLockPhase.locked) _scheduleEntryAuto();
    });
  }

  @override
  void didUpdateWidget(LockScreen old) {
    super.didUpdateWidget(old);
    // Qo'ng'iroq qatlami yig'ildi ("Qulfni ochish") — biometrik so'rov.
    if (old.callOnTop && !widget.callOnTop && ref.read(appLockProvider).phase == AppLockPhase.locked) {
      _scheduleAuto(const Duration(milliseconds: 300));
    }
  }

  @override
  void dispose() {
    _life.dispose();
    _forgot.removeListener(_onForgot);
    if (widget.forgotOpen == null) _forgot.dispose();
    _resetTimer?.cancel();
    _tick?.cancel();
    _auto?.cancel();
    _entry.dispose();
    super.dispose();
  }

  void _onForgot() {
    if (mounted) setState(() {});
  }

  void _onHide() {
    _auto?.cancel();
    _resetTimer?.cancel();
    _shaking = false;
    _entry.clear();
    if (_forgot.value) _forgot.value = false;
  }

  void _onResume() => _scheduleAuto(const Duration(milliseconds: 300));

  /// Yangi kirish: sovuq ochilishda 600 ms, qaytishda 300 ms ("harakatni
  /// kamaytirish"da 300 ms) dan keyin; qaytishda `resumed` dan keyin yana rejalanadi.
  void _scheduleEntryAuto() {
    final cold = ref.read(appLockProvider).entryKind == LockEntryKind.cold;
    final reduce = lockReduceMotion(context);
    _scheduleAuto(Duration(milliseconds: cold && !reduce ? 600 : 300));
  }

  /// Biometrik avtomatik so'rov (bir kirishda bir marta, controller tekshiradi).
  void _scheduleAuto(Duration delay) {
    _auto?.cancel();
    final entry = ref.read(appLockProvider).entry;
    _scheduledEntry = entry;
    _auto = Timer(delay, () {
      _auto = null;
      if (!mounted || _forgot.value || widget.callOnTop) return;
      final s = ref.read(appLockProvider);
      if (s.entry != _scheduledEntry) return;
      unawaited(
        ref
            .read(appLockProvider.notifier)
            .unlockWithBiometrics(bioUnlockTexts(AppLocalizations.of(context), s.bio.kind), auto: true),
      );
    });
  }

  void _measureSlot() {
    final slot = _markKey.currentContext?.findRenderObject();
    final stack = _stackKey.currentContext?.findRenderObject();
    if (slot is! RenderBox || stack is! RenderBox || !slot.hasSize || !stack.hasSize || !slot.attached) {
      if (_slot != null) setState(() => _slot = null);
      return;
    }
    final rect = slot.localToGlobal(Offset.zero, ancestor: stack) & slot.size;
    if (rect != _slot) setState(() => _slot = rect);
  }

  bool _canType(AppLockState s, Duration cooldown) =>
      s.phase == AppLockPhase.locked && !s.terminal && !s.verifying && !_shaking && cooldown == Duration.zero;

  void _onDigit(int d) {
    final s = ref.read(appLockProvider);
    final ctrl = ref.read(appLockProvider.notifier);
    if (!_canType(s, ctrl.cooldownRemaining())) return;
    if (_dismissedSeq != s.noticeSeq) setState(() => _dismissedSeq = s.noticeSeq);
    if (_entry.add(d)) unawaited(_submit());
  }

  Future<void> _submit() async {
    final pin = _entry.take();
    _entry.verifying = true;
    final r = await ref.read(appLockProvider.notifier).submitPin(pin);
    if (!mounted) return;
    switch (r) {
      case PinOk():
        _entry.verifying = false;
      case PinWrong() || PinSignedOut():
        unawaited(HapticFeedback.heavyImpact());
        _fail();
      case PinBlocked() || PinBusy() || PinError():
        _entry.clear();
    }
  }

  /// Noto'g'ri: silkinish (M6), so'ng 180 ms kutib asl holat (M7).
  void _fail() {
    _entry.fail();
    final reduce = lockReduceMotion(context);
    setState(() => _shaking = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(reduce ? Duration.zero : LockMotion.shake + LockMotion.resetHold, () {
      _resetTimer = null;
      if (!mounted) return;
      _entry.reset();
      setState(() => _shaking = false);
    });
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

  void _announceCooldown(String time) {
    if (!MediaQuery.supportsAnnounceOf(context)) return;
    final l = AppLocalizations.of(context);
    unawaited(
      SemanticsService.sendAnnouncement(View.of(context), l.securityLockCooldownA11y(time), Directionality.of(context)),
    );
  }

  String? _messageLine1(AppLocalizations l, AppLockState s, bool cooldown) {
    final kind = s.bio.kind;
    final notice = s.noticeSeq == _dismissedSeq ? null : s.notice;
    if (notice != null) {
      return switch (notice) {
        LockNotice.wrong => cooldown ? l.securityLockCooldown : l.securityLockWrong,
        LockNotice.verifyFailed => l.securityVerifyFailed,
        LockNotice.bioFailed => l.securityBioFailed,
        LockNotice.bioLocked => l.securityBioLocked(bioName(l, kind)),
        LockNotice.bioGone => l.securityBioGone(bioName(l, kind)),
        LockNotice.bioChanged => l.securityBioChanged(bioName(l, kind)),
      };
    }
    if (cooldown) return l.securityLockCooldown;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(appLockProvider);
    final ctrl = ref.read(appLockProvider.notifier);
    if (s.pinLength != _entry.length) {
      final old = _entry;
      _entry = PinEntryController(length: s.pinLength);
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    // Yangi kirish (fondan qaytdi): avtomatik so'rov qayta yoqiladi.
    ref.listen(appLockProvider.select((x) => x.entry), (_, next) {
      _entry.clear();
      if (_forgot.value) _forgot.value = false;
      if (ref.read(appLockProvider).phase == AppLockPhase.locked) _scheduleEntryAuto();
    });
    final left = ctrl.cooldownRemaining();
    final cooldown = s.inCooldown && left > Duration.zero;
    _syncTick(cooldown);
    final time = cooldown ? formatCountdown((left.inMilliseconds / 1000).ceil()) : null;
    if (cooldown && !_wasCooldown && time != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _announceCooldown(time);
      });
    }
    // Kutish boshlanganda va tugaganda oldingi xabar ("Noto'g'ri PIN-kod")
    // yopiladi: kutishdan keyin hech narsa kiritilmagan bo'lsa, u qaytib chiqmaydi.
    if (cooldown != _wasCooldown) _dismissedSeq = s.noticeSeq;
    _wasCooldown = cooldown;

    final line1 = _messageLine1(l, s, cooldown);
    final warn = s.failed >= 5 && s.failed < kMaxFailures ? l.securityLockWarnSignOut(kMaxFailures - s.failed) : null;
    final message = PinMessageLine(
      line1: line1,
      line2: warn,
      // Oxirgi ikki urinish — ogohlantirish urg'uli (qalin, oq, belgi bilan).
      strongLine2: warn != null && s.attemptsLeft <= 2,
      verifying: s.verifying ? l.securityLockVerifying : null,
    );

    final bioReady = s.bioEnabled && s.bio.ready && !s.bioHidden;
    final busy = s.busy;
    final Widget? view;
    final Object? viewKey;
    if (s.terminal) {
      viewKey = 'terminal';
      view = LockNoticeView(
        icon: AppIcons.duoLock,
        title: l.securitySignedOutTitle,
        text: l.securitySignedOutText(kMaxFailures),
        primaryLabel: l.securityGotIt,
        onPrimary: ctrl.dismissTerminal,
      );
    } else if (s.phase == AppLockPhase.error || s.phase == AppLockPhase.checking) {
      // Tekshiruv faqat xatodan keyin ko'rinadi ("Qayta urinish") — o'sha ko'rinishda aylanuvchi belgi.
      viewKey = 'error';
      final checking = s.phase == AppLockPhase.checking;
      view = LockNoticeView(
        icon: AppIcons.duoWarning,
        title: l.securityReadErrorTitle,
        text: l.securityReadErrorText,
        primaryLabel: l.securityForgotConfirm,
        onPrimary: busy || checking ? null : () => unawaited(ctrl.forgotPin()),
        primaryBusy: busy,
        secondaryLabel: l.commonRetry,
        onSecondary: busy || checking ? null : () => unawaited(ctrl.retryLoad()),
        secondaryBusy: checking,
      );
    } else if (_forgot.value) {
      viewKey = 'forgot';
      view = LockNoticeView(
        title: l.securityForgotTitle,
        text: l.securityForgotText,
        primaryLabel: l.securityForgotConfirm,
        onPrimary: busy ? null : () => unawaited(ctrl.forgotPin()),
        primaryBusy: busy,
        secondaryLabel: l.commonCancel,
        onSecondary: busy ? null : () => _forgot.value = false,
      );
    } else {
      viewKey = null;
      view = null;
    }

    final canType = _canType(s, left);
    final entrance = widget.entrance;
    final exit = widget.exit;
    Widget panel(double markOpacity) {
      final e = exit?.value ?? 0;
      final seal = Curves.easeOut.transform((e / (160 / 540)).clamp(0.0, 1.0));
      final pop = 1 + 0.06 * math.sin(math.pi * seal);
      final fade = 1 - Curves.easeOut.transform(((e - 120 / 540) / (140 / 540)).clamp(0.0, 1.0));
      return PinPanel(
        titleText: l.securityLockTitle,
        status: PinDots(controller: _entry, cooldown: time),
        message: message,
        markKey: _markKey,
        markOpacity: markOpacity,
        markSeal: seal,
        markScale: pop,
        contentOpacity: fade,
        banner: _PillSlot(
          show: (widget.incomingCall || widget.callBanner != null) && s.phase == AppLockPhase.locked,
          call: widget.callBanner,
        ),
        keypad: (m) => ListenableBuilder(
          listenable: _entry,
          builder: (context, _) => PinKeypad(
            metrics: m,
            enabled: canType,
            dim: cooldown ? 0.35 : (s.verifying ? 0.6 : 1),
            showBackspace: _entry.count > 0 && !_entry.error && !s.verifying,
            onDigit: _onDigit,
            onBackspace: _entry.backspace,
            onClear: _entry.clear,
            bioIcon: bioReady ? bioIcon(s.bio.kind) : null,
            bioLabel: bioReady ? bioTitle(l, s.bio.kind) : null,
            bioEnabled: !s.bioBlocked && !s.verifying,
            onBio: bioReady && !s.bioBlocked
                ? () => unawaited(ctrl.unlockWithBiometrics(bioUnlockTexts(l, s.bio.kind)))
                : null,
          ),
        ),
        footer: _ForgotLink(
          label: l.securityLockForgot,
          onTap: s.phase == AppLockPhase.locked && !s.verifying ? () => _forgot.value = true : null,
        ),
        view: view,
        viewKey: viewKey,
        viewHidesMark: view is LockNoticeView && view.hasIcon,
      );
    }

    // Bir xil tuzilma (kirish, oddiy holat va chiqishda) — holat yo'qolmaydi.
    final body = AnimatedBuilder(
      animation: Listenable.merge([entrance?.progress, exit]),
      builder: (context, _) {
        final t = entrance?.progress.value ?? 1;
        final gliding = entrance != null && entrance.gliding(t);
        if (gliding && _slot == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _measureSlot();
          });
        }
        return Stack(
          children: [
            Positioned.fill(
              child: PinEntrance(
                progress: entrance?.progress,
                delays: entrance?.delays ?? const {},
                total: entrance?.total ?? LockMotion.resumeTotal,
                item: entrance?.item ?? Duration.zero,
                child: panel(gliding ? 0 : 1),
              ),
            ),
            if (gliding) _FlyingMark(entrance: entrance, t: t, slot: _slot),
          ],
        );
      },
    );

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: l.securityLockA11y,
      child: KeyedSubtree(key: _stackKey, child: body),
    );
  }
}

/// Suzib keluvchi belgi: boshlang'ich joyidan panel joyiga (joy yo'q bo'lsa —
/// joyida so'nadi, 160 ms).
class _FlyingMark extends StatelessWidget {
  const _FlyingMark({required this.entrance, required this.t, required this.slot});

  final LockEntrance entrance;
  final double t;
  final Rect? slot;

  @override
  Widget build(BuildContext context) {
    final from = entrance.markFrom;
    final target = slot;
    if (target == null) {
      // Belgi uchun joy yo'q (kichik ekran): joyida so'nadi.
      final total = entrance.total.inMicroseconds;
      final start = entrance.glideStart.inMicroseconds / total;
      final fade = ((t - start) / (160000 / total)).clamp(0.0, 1.0);
      return Positioned.fromRect(
        rect: from,
        child: Opacity(
          opacity: 1 - fade,
          child: LockMark(height: from.height),
        ),
      );
    }
    final g = entrance.glide(t);
    final rect = Rect.lerp(from, target, g)!;
    return Positioned.fromRect(
      rect: rect,
      child: LockMark(height: rect.height),
    );
  }
}

/// Kiruvchi qo'ng'iroq yozuvi joyi: paydo bo'lishi (−8 pt, 240 ms) va so'nishi
/// (160 ms). Joy balandligi silliq o'zgaradi (240 ms) — sarlavha bo'lagi pastga
/// suriladi, klaviatura esa joyidan siljimaydi (tugmalar o'lchami yozuvsiz hisoblanadi).
class _PillSlot extends StatelessWidget {
  const _PillSlot({required this.show, this.call});

  final bool show;

  /// Qo'ng'iroq yozuvi ([LockScreen.callBanner]); null — "javob berish uchun
  /// qulfni oching" ([IncomingCallPill]).
  final Widget? call;

  @override
  Widget build(BuildContext context) {
    final reduce = lockReduceMotion(context);
    final switcher = AnimatedSwitcher(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 240),
      reverseDuration: reduce ? Duration.zero : const Duration(milliseconds: 160),
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, -0.15), end: Offset.zero).animate(a),
          child: child,
        ),
      ),
      child: !show
          ? const SizedBox(key: ValueKey('none'), width: double.infinity)
          : call != null
          ? KeyedSubtree(key: const ValueKey('call'), child: call!)
          : const IncomingCallPill(key: ValueKey('pill')),
    );
    // "Harakatni kamaytirish": nol muddatli AnimatedSize o'lchami o'zgarganda o'z
    // joylashuvi ichida o'zini qayta "iflos" qiladi (Flutter xatosi) — kerak emas.
    if (reduce) return switcher;
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: switcher,
    );
  }
}

/// "PIN-kodni unutdingizmi?" havolasi (kamida 48 pt).
class _ForgotLink extends StatelessWidget {
  const _ForgotLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => PanelTextButton(label: label, onPressed: onTap, singleLine: true);
}
