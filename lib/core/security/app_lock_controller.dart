/// Ilova qulfi (PIN-kod va Face ID / Touch ID / barmoq izi) — holat mashinasi.
///
/// **Tahdid modeli.** Himoya qilinadigan holat: telefon ochiq holda (yoki
/// parolini biladigan) boshqa odam qo'lida — ilovadagi huquqiy ma'lumotlar
/// (buyurtmalar, chatlar, hujjatlar) ko'rinmasin. Qulf faqat kirilgan hisobda
/// ishlaydi va hisobga bog'langan; har chiqishda (sessiya tugashi ham) o'chadi.
///
/// Qoldiq xavflar (`docs/OCHIQ_SAVOLLAR.md` da ham):
/// 1. Root/jailbreak qilingan qurilmadan xotira nusxasi olinsa, 4 xonali
///    PIN-kodni oflayn topish mumkin — asosiy himoya Keychain/Keystore,
///    10 urinish chegarasi va yozuvni o'chirish.
/// 2. Telefon parolini biladigan va SMS/Telegram'ni o'qiy oladigan odam
///    "PIN-kodni unutdingizmi?" orqali chiqib, qayta kira oladi (ataylab).
/// 3. Android: parda `inactive` (onPause) da chiziladi — 13 dan past
///    versiyada so'nggi ilovalar rasmi undan oldin olinsa, kontent ko'rinishi
///    mumkin; tashqi ko'ruvchilar va Custom Tabs yopilguncha vazifamizda
///    turadi. Biometrik kirish faqat kuchli (Class 3) usul bilan va Keystore
///    kaliti orqali (native oyna) — kuchsiz yuz qulfni ochmaydi, yangi barmoq
///    yoki yuz qo'shilsa kalit yaroqsiz bo'ladi.
/// 4. Soat: oldinga surilsa kutish qisqaradi (10 urinish chegarasi baribir
///    ishlaydi); orqaga surish va qurilma uyqusi birga fonda o'tgan vaqtni
///    qisqartirishi mumkin.
/// 5. Live Activity (ekran qulfi, Dynamic Island) ilova qulflanganda ham
///    ish holatini ko'rsatadi.
/// 6. iOS boshqaruv markazi, bildirishnomalar pardasi (Android'da ham) va
///    ekranni bo'lishda fokus yo'qolganda ko'k parda chaqnaydi (ilovalar
///    almashtirgichi maxfiyligi uchun qabul qilingan).
/// 7. Har chiqishda (sessiya tugashi ham) qulf o'chadi — backend bilan
///    moslashguncha foydalanuvchi uni qayta yoqadi.
/// 8. Kiruvchi qo'ng'iroq qulf ostida jiringlaydi; javob berish uchun qulfni ochish kerak.
///
/// PIN-kod, uning xeshi, tuzi va biometrik natijalar hech qayerga yozilmaydi
/// (log, `print`, xato hisobotlari).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/launch/launch_hold.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_state.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_store.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/security/lock_clock.dart';
import 'package:tezkor_himoya_app/core/security/lock_config.dart';
import 'package:tezkor_himoya_app/core/security/lock_policy.dart';
import 'package:tezkor_himoya_app/core/security/pin_hasher.dart';
import 'package:tezkor_himoya_app/core/security/privacy_shield.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

export 'package:tezkor_himoya_app/core/security/app_lock_state.dart';

/// Tashqaridan ochish so'rovlari (`launchHoldProvider`) qulf ochilguncha kutadi.
const appLockHold = #appLock;

/// Ilova qulfi — ilova bo'yi tirik (`autoDispose` emas).
final appLockProvider = NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

class AppLockController extends Notifier<AppLockState> {
  AppLockStore get _store => ref.read(appLockStoreProvider);
  PinHasher get _hasher => ref.read(pinHasherProvider);
  BiometricAuthenticator get _bio => ref.read(biometricAuthenticatorProvider);
  PrivacyShield get _shield => ref.read(privacyShieldProvider);
  LockClock get _clock => ref.read(lockClockProvider);

  /// Har sessiya o'zgarishida oshadi: eski asinxron natijalar tashlanadi.
  int _epoch = 0;

  // ── Ombordagi yozuv ─────────────────────────────────────────────────
  Future<void>? _loading;
  bool _loaded = false;
  Object? _loadError;
  LockConfig? _config;
  LockAttempts? _attempts;
  bool _attemptsInvalid = false;

  // ── Sessiya ─────────────────────────────────────────────────────────
  String? _uid;
  AuthStatus? _seenStatus;
  String? _seenUid;

  // ── Kutish (noto'g'ri urinishlardan keyin) ──────────────────────────
  DateTime? _untilWall;
  Duration? _untilMono;
  DateTime? _lastAtWall;

  // ── Hayot sikli ─────────────────────────────────────────────────────
  AppLifecycleListener? _life;
  AppLifecycleState? _lifeState;
  DateTime? _hiddenWall;
  Duration? _hiddenMono;
  Duration? _tripArmedAt;
  bool _tripAtHide = false;
  bool _promptAtHide = false;
  bool _promptRunning = false;

  // ── Sozlama ruxsatlari ──────────────────────────────────────────────
  Duration? _sudoUntil;
  Duration? _changeProofUntil;

  // ── Biometrik avtomatik so'rov (bir kirishda bir marta) ─────────────
  int _autoEntry = -1;
  int _suppressEntry = -1;
  Duration? _resumedAtMono;

  bool _pinChecking = false;
  bool _opRunning = false;

  Timer? _checkingTimer;
  Timer? _cooldownTimer;
  VoidCallback? _unregisterTrip;
  VoidCallback? _unregisterBlocking;

  bool _armed = false;

  /// Panel ranglari ma'lum bo'lguncha (gate birinchi kadrda beradi) — yorug' temaniki.
  List<Color> _colors = AppColors.menuGradient(AppColors.light);
  bool _holding = false;

  @override
  AppLockState build() {
    _unregisterTrip = AppLockTrip.register(_onTrip);
    // Qulf turganda tizim oynalari (fayl, ulashish) ochilmaydi.
    _unregisterBlocking = AppLockTrip.registerBlocking(() => ref.mounted && state.blocksContent);
    _lifeState = SchedulerBinding.instance.lifecycleState;
    _life = AppLifecycleListener(
      onInactive: _onInactive,
      onHide: _onHide,
      onShow: _onShow,
      onResume: _onResume,
      onStateChange: (s) => _lifeState = s,
    );
    _loading = _load();
    ref.listen(sessionProvider.select((s) => (s.status, s.user?.id)), (_, next) => _onSession(next));
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      final s = ref.read(sessionProvider);
      _onSession((s.status, s.user?.id));
    });
    listenSelf((_, next) => _afterChange(next));
    ref.onDispose(() {
      _epoch++;
      _checkingTimer?.cancel();
      _cooldownTimer?.cancel();
      _life?.dispose();
      _unregisterTrip?.call();
      _unregisterBlocking?.call();
    });
    return const AppLockState();
  }

  // ════════════════════════════════════════════════════════════════════
  // Ochiq API
  // ════════════════════════════════════════════════════════════════════

  /// Sozlamadagi qo'shimcha ruxsat (2 daqiqa) amal qilyaptimi.
  bool get hasSudo {
    final until = _sudoUntil;
    return until != null && _clock.monotonic() < until;
  }

  /// Kutish tugashiga qancha qoldi (0 — kutish yo'q). Soat orqaga surilgan
  /// bo'lsa kutish to'liq qaytadan boshlanadi (holat keyingi mikrovazifada).
  Duration cooldownRemaining() {
    final untilMono = _untilMono;
    final untilWall = _untilWall;
    if (untilMono == null || untilWall == null) return Duration.zero;
    final full = cooldownFor(state.failed);
    final nowWall = _clock.now();
    final nowMono = _clock.monotonic();
    final lastAt = _lastAtWall;
    if (lastAt != null && nowWall.isBefore(lastAt)) {
      // Soat orqaga surildi — kutish to'liq qaytadan.
      _untilWall = nowWall.add(full);
      _untilMono = nowMono + full;
      _lastAtWall = nowWall;
      final uid = _uid;
      if (uid != null) {
        final a = LockAttempts(
          uid: uid,
          failed: state.failed,
          until: _untilWall!.millisecondsSinceEpoch,
          at: nowWall.millisecondsSinceEpoch,
        );
        _attempts = a;
        unawaited(_store.writeAttempts(a).catchError((Object _) {}));
      }
      scheduleMicrotask(() => _scheduleCooldownEnd(_epoch));
      return full;
    }
    final byWall = untilWall.difference(nowWall);
    final byMono = untilMono - nowMono;
    var left = byWall < byMono ? byWall : byMono;
    if (left < Duration.zero) left = Duration.zero;
    if (left > full) left = full;
    return left;
  }

  /// Qulf ekranidagi PIN-kod. [d] — raqamlar; har holda nollanadi.
  Future<PinResult> submitPin(Uint8List d) async {
    try {
      if (state.phase != AppLockPhase.locked || state.terminal) return const PinBusy();
      return await _checkPin(d, forSettings: false);
    } finally {
      _zero(d);
    }
  }

  /// Sozlamadagi PIN-kod tekshiruvi ([purpose] bo'yicha). [d] nollanadi.
  Future<PinResult> verifyForSettings(Uint8List d, PinPurpose purpose) async {
    try {
      if (state.phase != AppLockPhase.open) return const PinError();
      final r = await _checkPin(d, forSettings: true);
      if (r is! PinOk) return r;
      final mono = _clock.monotonic();
      switch (purpose) {
        case PinPurpose.sudo:
          _sudoUntil = mono + kSudoWindow;
        case PinPurpose.change:
          _changeProofUntil = mono + kSudoWindow;
          _sudoUntil = mono + kSudoWindow;
        case PinPurpose.off:
          return await _turnOff();
      }
      return r;
    } finally {
      _zero(d);
    }
  }

  /// Qulfni yoqish (yangi PIN-kod). Faqat `off` da, kirilgan hisobda.
  Future<LockOpResult> enable(Uint8List pin) async {
    try {
      final uid = _uid;
      if (state.phase != AppLockPhase.off || uid == null || _opRunning) return LockOpResult.failed;
      if (pin.length != kPinLength || isWeakPin(pin)) return LockOpResult.failed;
      return await _op(() async {
        final epoch = _epoch;
        final PinRecord record;
        try {
          record = await _hasher.create(pin);
        } catch (_) {
          return LockOpResult.failed;
        }
        if (epoch != _epoch) return LockOpResult.failed;
        final now = _clock.now();
        final config = LockConfig(
          uid: uid,
          settings: LockSettings(enabled: true, biometric: false, delaySec: kDefaultDelaySec, updatedAt: _stamp(now)),
          pin: record,
        );
        final attempts = LockAttempts.zero(uid, now);
        try {
          await _store.writeAttempts(attempts);
          await _store.writeConfig(config);
        } catch (_) {
          return LockOpResult.failed;
        }
        if (epoch != _epoch) return LockOpResult.failed;
        _config = config;
        _attempts = attempts;
        _attemptsInvalid = false;
        _clearCooldown();
        _sudoUntil = _clock.monotonic() + kSudoWindow;
        state = state.copyWith(
          phase: AppLockPhase.open,
          settings: config.settings,
          pinLength: record.len,
          failed: 0,
          clearCooldown: true,
          clearNotice: true,
          cover: false,
        );
        return LockOpResult.ok;
      });
    } finally {
      _zero(pin);
    }
  }

  /// PIN-kodni almashtirish (joriy kod 2 daqiqa ichida tasdiqlangan bo'lishi shart).
  Future<LockOpResult> changePin(Uint8List pin) async {
    try {
      final cfg = _config;
      if (state.phase != AppLockPhase.open || cfg == null || _opRunning) return LockOpResult.failed;
      final proof = _changeProofUntil;
      if (proof == null || _clock.monotonic() >= proof) return LockOpResult.needsPin;
      if (pin.length != kPinLength || isWeakPin(pin)) return LockOpResult.failed;
      return await _op(() async {
        final epoch = _epoch;
        final PinRecord record;
        try {
          record = await _hasher.create(pin);
        } catch (_) {
          return LockOpResult.failed;
        }
        if (epoch != _epoch) return LockOpResult.failed;
        final now = _clock.now();
        final next = cfg.copyWith(
          pin: record,
          settings: cfg.settings.copyWith(updatedAt: _stamp(now)),
        );
        final attempts = LockAttempts.zero(cfg.uid, now);
        try {
          await _store.writeConfig(next);
        } catch (_) {
          return LockOpResult.failed;
        }
        unawaited(_store.writeAttempts(attempts).catchError((Object _) {}));
        if (epoch != _epoch) return LockOpResult.failed;
        _config = next;
        _attempts = attempts;
        _changeProofUntil = null;
        _clearCooldown();
        state = state.copyWith(settings: next.settings, pinLength: record.len, failed: 0, clearCooldown: true);
        return LockOpResult.ok;
      });
    } finally {
      _zero(pin);
    }
  }

  /// Biometrikani yoqish/o'chirish. Yoqish — qo'shimcha ruxsat va tizim oynasi.
  Future<LockOpResult> setBiometric(bool on, BioTexts texts) async {
    final cfg = _config;
    if (state.phase != AppLockPhase.open || cfg == null || _opRunning) return LockOpResult.failed;
    if (!on) {
      return _op(() async {
        final ok = await _writeSettings(cfg.settings.copyWith(biometric: false), clearToken: true);
        if (!ok) return LockOpResult.failed;
        unawaited(_bio.forgetEnrollment());
        return LockOpResult.ok;
      });
    }
    if (!hasSudo) return LockOpResult.needsPin;
    return _op(() async {
      final epoch = _epoch;
      final support = await _bio.probe();
      if (epoch != _epoch) return LockOpResult.failed;
      state = state.copyWith(bio: support);
      if (!support.ready) return LockOpResult.unavailable;
      _promptRunning = true;
      final BioOutcome outcome;
      try {
        outcome = await _bio.authenticate(texts);
      } finally {
        _promptRunning = false;
      }
      if (epoch != _epoch || state.phase != AppLockPhase.open) return LockOpResult.failed;
      switch (outcome) {
        case BioOutcome.success:
          final token = await _bio.captureEnrollment();
          final current = _config;
          if (epoch != _epoch || current == null) return LockOpResult.failed;
          // Biometrik ma'lumotlar holatini olib bo'lmadi — yoqilmaydi: aks holda
          // telefonga begona barmoq izi yoki yuz qo'shilsa sezilmay qolardi.
          if (token == null) return LockOpResult.unavailable;
          final ok = await _writeSettings(current.settings.copyWith(biometric: true), token: token);
          return ok ? LockOpResult.ok : LockOpResult.failed;
        case BioOutcome.userCanceled || BioOutcome.systemCanceled || BioOutcome.ignored:
          return LockOpResult.cancelled;
        case BioOutcome.lockedOut:
          return LockOpResult.lockedOut;
        case BioOutcome.notEnrolled || BioOutcome.unavailable:
          unawaited(refreshBiometrics());
          return LockOpResult.unavailable;
        case BioOutcome.failed || BioOutcome.error || BioOutcome.changed:
          return LockOpResult.failed;
      }
    });
  }

  /// Avtomatik qulflash kechikishi. Qisqartirish — darhol; uzaytirish —
  /// qo'shimcha ruxsat bilan.
  Future<LockOpResult> setDelay(int sec) async {
    final cfg = _config;
    if (state.phase != AppLockPhase.open || cfg == null || _opRunning) return LockOpResult.failed;
    if (!kLockDelays.contains(sec)) return LockOpResult.failed;
    if (sec == cfg.settings.delaySec) return LockOpResult.ok;
    if (sec > cfg.settings.delaySec && !hasSudo) return LockOpResult.needsPin;
    return _op(() async {
      final ok = await _writeSettings(cfg.settings.copyWith(delaySec: sec));
      return ok ? LockOpResult.ok : LockOpResult.failed;
    });
  }

  /// Biometrikani qayta tekshirish (sozlama sahifasi ochilganda va qaytganda).
  /// Qurilma holati hisobga bog'liq emas — istalgan bosqichda yangilanadi.
  Future<void> refreshBiometrics() => _probeBio(_epoch);

  /// Telefonning biometrik sozlamalari (ilova o'zi chiqaradi — safar).
  Future<bool> openSystemSettings() {
    AppLockTrip.expectReturn();
    return _shield.openSystemSettings();
  }

  /// Qulf ekranida biometrik tasdiq. [auto] — o'zi (kirishda bir marta).
  Future<void> unlockWithBiometrics(BioTexts texts, {bool auto = false}) async {
    final s = state;
    if (s.phase != AppLockPhase.locked || s.terminal || !s.bioEnabled) return;
    if (s.bioBlocked || s.bioHidden || _promptRunning) return;
    final entry = s.entry;
    if (auto) {
      if (s.bio.status != BioStatus.ready) return;
      if (_autoEntry == entry || _suppressEntry == entry) return;
      final life = _lifeState;
      if (life != null && life != AppLifecycleState.resumed) return;
    }
    // Shu kirishda biometrika ishlatildi (qo'lda ham): tizim oynasi yopilgach
    // keladigan `resumed` avtomatik so'rovni qayta ochmaydi (§6.4–6.5).
    _autoEntry = entry;
    final epoch = _epoch;
    _promptRunning = true;
    try {
      final support = await _bio.probe();
      if (!_still(epoch, entry)) return;
      state = state.copyWith(bio: support);
      if (support.status == BioStatus.lockedOut) {
        state = state.copyWith(bioBlocked: true, notice: LockNotice.bioLocked, noticeSeq: state.noticeSeq + 1);
        return;
      }
      if (!support.ready) {
        final gone = support.status == BioStatus.notEnrolled || support.status == BioStatus.noHardware;
        if (gone) {
          if (support.status == BioStatus.notEnrolled) await _persistBioOff();
          if (!_still(epoch, entry)) return;
          state = state.copyWith(bioHidden: true, notice: LockNotice.bioGone, noticeSeq: state.noticeSeq + 1);
        }
        return;
      }
      final token = _config?.bioToken;
      final check = await _bio.checkEnrollment(token);
      if (!_still(epoch, entry)) return;
      if (check == EnrollmentState.changed) {
        await _bioChanged(epoch, entry);
        return;
      }
      // Android: faqat kuchli (Class 3) usul, Keystore kaliti bilan bog'langan oyna.
      final outcome = await _bio.authenticate(texts, unlock: true);
      if (!_still(epoch, entry)) return;
      switch (outcome) {
        case BioOutcome.success:
          _unlock();
          // Belgisiz eski yozuv — birinchi muvaffaqiyatli kirishda belgi olinadi.
          if (check == EnrollmentState.unknown && token == null) unawaited(_recaptureToken(epoch));
        case BioOutcome.changed:
          await _bioChanged(epoch, entry);
        case BioOutcome.failed || BioOutcome.error:
          state = state.copyWith(notice: LockNotice.bioFailed, noticeSeq: state.noticeSeq + 1);
        case BioOutcome.userCanceled:
          _suppressEntry = entry;
        case BioOutcome.systemCanceled || BioOutcome.ignored:
          break;
        case BioOutcome.lockedOut:
          state = state.copyWith(bioBlocked: true, notice: LockNotice.bioLocked, noticeSeq: state.noticeSeq + 1);
        case BioOutcome.notEnrolled:
          await _persistBioOff();
          if (!_still(epoch, entry)) return;
          state = state.copyWith(bioHidden: true, notice: LockNotice.bioGone, noticeSeq: state.noticeSeq + 1);
        case BioOutcome.unavailable:
          state = state.copyWith(bioHidden: true, notice: LockNotice.bioGone, noticeSeq: state.noticeSeq + 1);
      }
    } finally {
      _promptRunning = false;
    }
  }

  /// Telefondagi biometrik ma'lumotlar o'zgargan: biometrika butunlay
  /// o'chiriladi, kalit unutiladi, tugma yashirinadi — PIN-kod bilan.
  Future<void> _bioChanged(int epoch, int entry) async {
    await _persistBioOff();
    unawaited(_bio.forgetEnrollment());
    if (!_still(epoch, entry)) return;
    state = state.copyWith(bioHidden: true, notice: LockNotice.bioChanged, noticeSeq: state.noticeSeq + 1);
  }

  /// "PIN-kodni unutdingizmi?" → hisobdan chiqish (qulf o'chadi).
  Future<void> forgotPin() async {
    if (_opRunning) return;
    state = state.copyWith(busy: true);
    _opRunning = true;
    try {
      await ref.read(sessionProvider.notifier).signOut();
    } catch (_) {
      state = state.copyWith(phase: AppLockPhase.error);
    } finally {
      _opRunning = false;
      state = state.copyWith(busy: false);
    }
  }

  /// Yozuvni qayta o'qish (xato holatidan).
  Future<void> retryLoad() async {
    if (_seenStatus != AuthStatus.signedIn) return;
    if (state.phase != AppLockPhase.error && state.phase != AppLockPhase.checking) return;
    final uid = _uid;
    _epoch++;
    final epoch = _epoch;
    _loaded = false;
    state = state.copyWith(phase: AppLockPhase.checking, clearNotice: true);
    _startCheckingTimer(epoch);
    _loading = _load();
    if (uid == null) {
      // Hisob ID siz sessiya (yoki ID sessiya ichida o'zgargan) — qayta chiqishga urinish.
      await _evaluateWithoutUid(epoch);
    } else {
      await _evaluate(uid, state.entryKind, epoch: epoch);
    }
  }

  /// Majburiy chiqish paneli yopiladi ("Tushunarli").
  void dismissTerminal() {
    if (state.terminal) state = state.copyWith(terminal: false);
  }

  /// Qulf paneli ranglari (gate har temada beradi) — native parda uchun.
  void updateShieldColors(List<Color> colors) {
    if (listEquals(colors, _colors)) return;
    _colors = List.unmodifiable(colors);
    if (_armed) unawaited(_shield.setArmed(true, _colors));
  }

  // ════════════════════════════════════════════════════════════════════
  // Sessiya va yozuv
  // ════════════════════════════════════════════════════════════════════

  void _onSession((AuthStatus, String?) next) {
    final (status, uid) = next;
    final prevStatus = _seenStatus;
    final prevUid = _seenUid;
    if (prevStatus == status && prevUid == uid) return;
    _seenStatus = status;
    _seenUid = uid;
    final id = uid != null && uid.isNotEmpty ? uid : null;
    switch (status) {
      case AuthStatus.signedIn when prevStatus == AuthStatus.signedIn:
        // Bir sessiya ichida hisob ID si o'zgardi yoki yo'qoldi (`/auth/me`
        // qayta o'qildi). Haqiqiy kirish doim `signedOut` orqali o'tadi — bu
        // g'alati holat: qulf ochilmaydi va yozuv shu yerda o'chirilmaydi.
        _onUserChangedInSession(id);
      case AuthStatus.signedIn when prevStatus == AuthStatus.signedOut:
        // Yangi kirish (chiqishdan keyin): eski yozuv yaroqsiz.
        _resetMemory();
        _uid = id;
        unawaited(_purge());
        state = _fresh(id == null ? AppLockPhase.idle : AppLockPhase.off);
      case AuthStatus.signedIn:
        // Ilova ochildi (sessiya tiklandi) — yozuv bo'yicha.
        _resetMemory();
        if (id != null) {
          unawaited(_evaluate(id, LockEntryKind.cold, epoch: _epoch));
        } else {
          _uid = null;
          unawaited(_evaluateWithoutUid(_epoch));
        }
      case AuthStatus.signedOut:
        // Ombor `SecureStore.clear()` da tozalandi (bo'lmasa — keyingi kirishda).
        _resetMemory();
        _config = null;
        _attempts = null;
        _attemptsInvalid = false;
        _uid = null;
        state = _fresh(AppLockPhase.idle);
      case AuthStatus.unknown:
        _resetMemory();
        _uid = null;
        state = _fresh(AppLockPhase.idle);
    }
  }

  /// Sessiya ichida hisob ID si o'zgardi ([uid]) yoki yo'qoldi (null).
  ///
  /// Qulf yozuvi bor (yoki hali o'qilmagan / o'qib bo'lmagan) yoki qulf
  /// kontentni yopib turibdi — "yopiq holda xato": kontent yopiq qoladi va
  /// hisobdan chiqiladi (yozuv chiqishda o'chadi). Yozuv yo'q — himoya
  /// qiladigan narsa yo'q, faqat ID yangilanadi.
  void _onUserChangedInSession(String? uid) {
    final guarded =
        !_loaded ||
        _loadError != null ||
        _attemptsInvalid ||
        _config != null ||
        state.blocksContent ||
        state.lockEnabled;
    if (guarded) {
      _failClosedSignOut();
      return;
    }
    _resetMemory();
    _uid = uid;
    state = _fresh(uid == null ? AppLockPhase.idle : AppLockPhase.off);
  }

  /// Sessiya tiklandi, lekin hisob ID si yo'q: qulfni hisobga bog'lab bo'lmaydi.
  /// Yozuv yo'q — qulf qo'llanmaydi; bor (yoki o'qib bo'lmadi) — hisobdan chiqiladi.
  Future<void> _evaluateWithoutUid(int epoch) async {
    if (!_loaded) {
      if (state.phase != AppLockPhase.checking) {
        state = state.copyWith(phase: AppLockPhase.checking, entryKind: LockEntryKind.cold, clearSettings: true);
        _startCheckingTimer(epoch);
      }
      await _loading;
      if (epoch != _epoch) return;
    }
    _checkingTimer?.cancel();
    _checkingTimer = null;
    if (_loadError == null && !_attemptsInvalid && _config == null) {
      state = _fresh(AppLockPhase.idle);
      return;
    }
    _failClosedSignOut();
  }

  /// Kontent yopiq qoladi (xato paneli) va hisobdan chiqiladi. Majburiy
  /// chiqish matni (10 urinish) ko'rsatilmaydi; panel chiqishdan keyin so'nadi.
  void _failClosedSignOut() {
    final covered = state.blocksContent;
    _resetMemory();
    _uid = null;
    state = state.copyWith(
      phase: AppLockPhase.error,
      // Kontent ko'rinib turgan bo'lsa — panel fondan qaytgandagidek chiqadi
      // (kirish animatsiyasi nusxasi emas).
      entryKind: covered ? null : LockEntryKind.resume,
      clearSettings: true,
      clearNotice: true,
      clearCooldown: true,
      verifying: false,
      cover: false,
      busy: true,
    );
    final epoch = _epoch;
    // Sessiya tinglovchisi ichida emas — keyingi mikrovazifada.
    scheduleMicrotask(() async {
      if (!ref.mounted || epoch != _epoch) return;
      try {
        await ref.read(sessionProvider.notifier).signOut();
      } catch (_) {
        // Chiqib bo'lmadi — xato paneli qoladi ("Chiqish va qayta kirish" bilan).
      }
      if (ref.mounted && state.busy) state = state.copyWith(busy: false);
    });
  }

  /// Yangi holat: majburiy chiqish paneli, biometrika va hisoblagichlar saqlanadi.
  AppLockState _fresh(AppLockPhase phase) => AppLockState(
    phase: phase,
    terminal: state.terminal,
    bio: state.bio,
    entry: state.entry,
    noticeSeq: state.noticeSeq,
  );

  /// Xotiradagi hamma narsa tozalanadi (ombor emas).
  void _resetMemory() {
    _epoch++;
    _sudoUntil = null;
    _changeProofUntil = null;
    _tripArmedAt = null;
    _tripAtHide = false;
    _promptAtHide = false;
    _hiddenWall = null;
    _hiddenMono = null;
    _resumedAtMono = null;
    _autoEntry = -1;
    _suppressEntry = -1;
    _checkingTimer?.cancel();
    _checkingTimer = null;
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    _clearCooldown();
    unawaited(_bio.cancel());
  }

  /// Ombordagi qulf yozuvi o'chiriladi (xatolar e'tiborsiz).
  Future<void> _purge() async {
    _config = null;
    _attempts = null;
    try {
      await _store.writeConfig(null);
    } catch (_) {}
    try {
      await _store.writeAttempts(null);
    } catch (_) {}
    try {
      await _bio.forgetEnrollment();
    } catch (_) {}
  }

  Future<void> _load() async {
    try {
      final config = await _store.readConfig();
      LockAttempts? attempts;
      var attemptsInvalid = false;
      try {
        attempts = await _store.readAttempts();
      } on LockStoreException catch (e) {
        if (e.kind == LockStoreErrorKind.io) rethrow;
        attemptsInvalid = true;
      }
      _config = config;
      _attempts = attempts;
      _attemptsInvalid = attemptsInvalid;
      _loadError = null;
    } catch (e) {
      _config = null;
      _attempts = null;
      _loadError = e;
    } finally {
      _loaded = true;
    }
  }

  void _startCheckingTimer(int epoch) {
    _checkingTimer?.cancel();
    _checkingTimer = Timer(kCheckingTimeout, () {
      _checkingTimer = null;
      if (epoch != _epoch || state.phase != AppLockPhase.checking) return;
      state = state.copyWith(phase: AppLockPhase.error);
    });
  }

  Future<void> _evaluate(String uid, LockEntryKind kind, {required int epoch}) async {
    _uid = uid;
    if (!_loaded) {
      if (state.phase != AppLockPhase.checking) {
        state = state.copyWith(phase: AppLockPhase.checking, entryKind: kind, clearSettings: true);
        _startCheckingTimer(epoch);
      }
      await _loading;
      if (epoch != _epoch) return;
      // Vaqt tugab xato ko'rsatilgan bo'lsa ham, yozuv o'qildi — davom etamiz.
    }
    _checkingTimer?.cancel();
    _checkingTimer = null;
    try {
      await _evaluateLoaded(uid, kind, epoch: epoch);
    } catch (_) {
      // Kutilmagan xato (buzilgan yozuv va h.k.) — yopiq holda xato:
      // "Qayta urinish" va "Chiqish" ishlaydi, "tekshirilmoqda" da qotib qolmaydi.
      if (epoch != _epoch) return;
      _cooldownTimer?.cancel();
      _cooldownTimer = null;
      _clearCooldown();
      state = state.copyWith(
        phase: AppLockPhase.error,
        entryKind: kind,
        clearSettings: true,
        clearCooldown: true,
        verifying: false,
      );
    }
  }

  /// Yozuv o'qilgandan keyingi qaror (§5.3).
  Future<void> _evaluateLoaded(String uid, LockEntryKind kind, {required int epoch}) async {
    if (_loadError != null) {
      state = state.copyWith(phase: AppLockPhase.error, entryKind: kind, clearSettings: true);
      return;
    }
    final config = _config;
    if (config == null) {
      if (_attempts != null || _attemptsInvalid) unawaited(_store.writeAttempts(null).catchError((Object _) {}));
      _attempts = null;
      state = state.copyWith(phase: AppLockPhase.off, clearSettings: true, failed: 0, clearCooldown: true);
      return;
    }
    if (config.uid != uid) {
      await _purge();
      if (epoch != _epoch) return;
      state = state.copyWith(phase: AppLockPhase.off, clearSettings: true, failed: 0, clearCooldown: true);
      return;
    }
    if (_attemptsInvalid) {
      state = state.copyWith(phase: AppLockPhase.error, entryKind: kind, clearSettings: true);
      return;
    }
    final attempts = _attempts;
    final own = attempts != null && attempts.uid == uid;
    final failed = own ? attempts.failed : 0;
    if (failed >= kMaxFailures) {
      await _forceSignOut();
      return;
    }
    if (!config.settings.enabled) {
      await _purge();
      if (epoch != _epoch) return;
      state = state.copyWith(phase: AppLockPhase.off, clearSettings: true, failed: 0, clearCooldown: true);
      return;
    }
    _restoreCooldown(own ? attempts : null, failed);
    state = state.copyWith(
      phase: AppLockPhase.locked,
      settings: config.settings,
      pinLength: config.pin.len,
      failed: failed,
      cooldownUntilMono: _untilMono,
      clearCooldown: _untilMono == null,
      entry: state.entry + 1,
      entryKind: kind,
      clearNotice: true,
      bioBlocked: false,
      bioHidden: false,
      verifying: false,
    );
    _scheduleCooldownEnd(epoch);
    unawaited(_probeBio(epoch));
  }

  /// Ombordagi kutishni monoton soatga o'tkazish.
  void _restoreCooldown(LockAttempts? a, int failed) {
    _clearCooldown();
    if (a == null) return;
    _lastAtWall = a.atTime;
    final untilWall = a.untilTime;
    final full = cooldownFor(failed);
    if (untilWall == null || full == Duration.zero) return;
    final now = _clock.now();
    if (now.isBefore(a.atTime)) {
      // Soat orqaga surilgan — to'liq kutish (cooldownRemaining yozib qo'yadi).
      _untilWall = untilWall;
      _untilMono = _clock.monotonic() + full;
      return;
    }
    var left = untilWall.difference(now);
    if (left <= Duration.zero) return;
    if (left > full) left = full;
    _untilWall = untilWall;
    _untilMono = _clock.monotonic() + left;
  }

  void _clearCooldown() {
    _untilWall = null;
    _untilMono = null;
    _lastAtWall = null;
  }

  /// Kutish tugaganda holat yangilanadi (klaviatura qayta yoqiladi).
  void _scheduleCooldownEnd(int epoch) {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    if (epoch != _epoch) return;
    final left = cooldownRemaining();
    if (left <= Duration.zero) {
      if (state.cooldownUntilMono != null) state = state.copyWith(clearCooldown: true);
      return;
    }
    if (state.cooldownUntilMono != _untilMono) state = state.copyWith(cooldownUntilMono: _untilMono);
    _cooldownTimer = Timer(left, () {
      _cooldownTimer = null;
      _scheduleCooldownEnd(epoch);
    });
  }

  // ════════════════════════════════════════════════════════════════════
  // PIN-kod tekshiruvi
  // ════════════════════════════════════════════════════════════════════

  Future<PinResult> _checkPin(Uint8List d, {required bool forSettings}) async {
    final cfg = _config;
    final uid = _uid;
    if (_pinChecking) return const PinBusy();
    final left = cooldownRemaining();
    if (left > Duration.zero) return PinBlocked(left);
    if (cfg == null || uid == null || d.length != cfg.pin.len) return const PinError();
    _pinChecking = true;
    final epoch = _epoch;
    try {
      // Urinish tekshiruvdan OLDIN yoziladi: ilovani o'chirib urinishni "yo'qotib" bo'lmaydi.
      final k = state.failed + 1;
      final cd = cooldownFor(k);
      final now = _clock.now();
      final pending = LockAttempts(
        uid: uid,
        failed: k,
        until: cd > Duration.zero ? now.add(cd).millisecondsSinceEpoch : null,
        at: now.millisecondsSinceEpoch,
      );
      try {
        await _store.writeAttempts(pending);
      } catch (_) {
        if (epoch == _epoch) {
          state = state.copyWith(notice: LockNotice.verifyFailed, noticeSeq: state.noticeSeq + 1);
        }
        return const PinError();
      }
      if (epoch != _epoch) return const PinError();
      _attempts = pending;
      state = state.copyWith(verifying: true);
      bool ok;
      try {
        ok = await _hasher.verify(d, cfg.pin);
      } on LockRecordException {
        if (epoch == _epoch) state = state.copyWith(phase: AppLockPhase.error, verifying: false);
        return const PinError();
      } catch (_) {
        if (epoch != _epoch) return const PinError();
        // Urinish sanalgan bo'lib qoladi (omborda k).
        _applyFailure(k, cd, now, notice: LockNotice.verifyFailed);
        if (k >= kMaxFailures) {
          unawaited(_forceSignOut());
          return const PinSignedOut();
        }
        return const PinError();
      }
      if (epoch != _epoch) return const PinError();
      if (ok) {
        final zero = LockAttempts.zero(uid, _clock.now());
        _attempts = zero;
        unawaited(_store.writeAttempts(zero).catchError((Object _) {}));
        _clearCooldown();
        _cooldownTimer?.cancel();
        _cooldownTimer = null;
        state = state.copyWith(failed: 0, clearCooldown: true, verifying: false, clearNotice: true);
        if (!forSettings) _unlock();
        return const PinOk();
      }
      _applyFailure(k, cd, now, notice: LockNotice.wrong);
      if (k >= kMaxFailures) {
        unawaited(_forceSignOut());
        return const PinSignedOut();
      }
      return PinWrong(k, cd);
    } finally {
      _pinChecking = false;
      if (epoch == _epoch && state.verifying) state = state.copyWith(verifying: false);
    }
  }

  void _applyFailure(int k, Duration cd, DateTime now, {required LockNotice notice}) {
    _lastAtWall = now;
    if (cd > Duration.zero) {
      _untilWall = now.add(cd);
      _untilMono = _clock.monotonic() + cd;
    } else {
      _untilWall = null;
      _untilMono = null;
    }
    state = state.copyWith(
      failed: k,
      cooldownUntilMono: _untilMono,
      clearCooldown: _untilMono == null,
      verifying: false,
      notice: notice,
      noticeSeq: state.noticeSeq + 1,
    );
    _scheduleCooldownEnd(_epoch);
  }

  void _unlock() {
    final uid = _uid;
    if (state.failed != 0 && uid != null) {
      final zero = LockAttempts.zero(uid, _clock.now());
      _attempts = zero;
      unawaited(_store.writeAttempts(zero).catchError((Object _) {}));
    }
    _clearCooldown();
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    state = state.copyWith(
      phase: AppLockPhase.open,
      cover: false,
      failed: 0,
      clearCooldown: true,
      clearNotice: true,
      verifying: false,
      bioBlocked: false,
      bioHidden: false,
    );
  }

  Future<PinResult> _turnOff() async {
    final epoch = _epoch;
    try {
      await _store.writeConfig(null);
    } catch (_) {
      return const PinError(saveFailed: true);
    }
    unawaited(_store.writeAttempts(null).catchError((Object _) {}));
    unawaited(_bio.forgetEnrollment());
    if (epoch != _epoch) return const PinError();
    _config = null;
    _attempts = null;
    _sudoUntil = null;
    _changeProofUntil = null;
    _clearCooldown();
    state = _fresh(AppLockPhase.off).copyWith(terminal: false);
    return const PinOk();
  }

  Future<void> _forceSignOut() async {
    state = state.copyWith(terminal: true);
    try {
      await ref.read(sessionProvider.notifier).signOut();
    } catch (_) {
      state = state.copyWith(terminal: false, phase: AppLockPhase.error);
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // Biometrika
  // ════════════════════════════════════════════════════════════════════

  Future<void> _probeBio(int epoch) async {
    final BiometricSupport support;
    try {
      support = await _bio.probe();
    } catch (_) {
      return;
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      bio: support,
      bioBlocked: support.status == BioStatus.lockedOut && state.phase == AppLockPhase.locked ? true : null,
    );
    // Yozuvni o'zgartirish — faqat shu sessiyada.
    if (epoch != _epoch) return;
    const unusable = {BioStatus.notEnrolled, BioStatus.noHardware, BioStatus.permissionDenied, BioStatus.weakOnly};
    if (state.bioEnabled && unusable.contains(support.status)) await _persistBioOff();
  }

  /// Biometrika omborda o'chiriladi (belgi bilan).
  Future<void> _persistBioOff() async {
    final cfg = _config;
    if (cfg == null || !cfg.settings.biometric) return;
    await _writeSettings(cfg.settings.copyWith(biometric: false), clearToken: true);
  }

  Future<void> _recaptureToken(int epoch) async {
    final token = await _bio.captureEnrollment();
    final cfg = _config;
    if (token == null || cfg == null || epoch != _epoch) return;
    final next = cfg.copyWith(bioToken: token);
    try {
      await _store.writeConfig(next);
      if (epoch == _epoch) _config = next;
    } catch (_) {}
  }

  /// Sozlamani yozadi (vaqt belgisi yangilanadi). Xato — false, holat o'zgarmaydi.
  Future<bool> _writeSettings(LockSettings settings, {String? token, bool clearToken = false}) async {
    final cfg = _config;
    if (cfg == null) return false;
    final epoch = _epoch;
    final next = cfg.copyWith(
      settings: settings.copyWith(updatedAt: _stamp(_clock.now())),
      bioToken: token,
      clearBioToken: clearToken,
    );
    try {
      await _store.writeConfig(next);
    } catch (_) {
      return false;
    }
    if (epoch != _epoch) return false;
    _config = next;
    if (state.phase == AppLockPhase.open || state.phase == AppLockPhase.locked) {
      state = state.copyWith(settings: next.settings);
    }
    return true;
  }

  bool _still(int epoch, int entry) =>
      epoch == _epoch && state.phase == AppLockPhase.locked && state.entry == entry && !state.terminal;

  // ════════════════════════════════════════════════════════════════════
  // Hayot sikli
  // ════════════════════════════════════════════════════════════════════

  void _onTrip() => _tripArmedAt = _clock.monotonic();

  bool _tripArmedNow() {
    final at = _tripArmedAt;
    return at != null && _clock.monotonic() - at <= kTripArmWindow;
  }

  bool get _signedIn => _uid != null;

  bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  /// Parda `inactive` da: iOS — ilovalar almashtirgichi rasmi shu paytda
  /// olinadi; Android — `onPause` da kadrlar hali chiziladi (`hidden`/`paused`
  /// da esa yo'q), shuning uchun "So'nggi ilovalar" rasmi va qaytishdagi oxirgi
  /// kadr kontent emas, parda bo'ladi.
  void _onInactive() {
    if (!_signedIn) return;
    if (state.phase == AppLockPhase.open && state.lockEnabled && !_promptRunning && !_tripArmedNow()) {
      state = state.copyWith(cover: true);
    }
  }

  void _onHide() {
    if (!_signedIn) return;
    _hiddenWall = _clock.now();
    _hiddenMono = _clock.monotonic();
    _tripAtHide = _tripArmedNow();
    _tripArmedAt = null;
    _promptAtHide = _promptRunning;
    _sudoUntil = null;
    _changeProofUntil = null;
    // Zaxira (`inactive` o'tkazib yuborilgan bo'lsa).
    if (!_ios && state.phase == AppLockPhase.open && state.lockEnabled && !_promptRunning && !_tripAtHide) {
      state = state.copyWith(cover: true);
    }
  }

  void _onShow() {
    if (!_signedIn) {
      _revealSoon();
      _resetTrip();
      return;
    }
    switch (state.phase) {
      case AppLockPhase.open:
        final hw = _hiddenWall;
        final hm = _hiddenMono;
        final lock =
            hw == null ||
            hm == null ||
            shouldLockOnShow(
              delaySec: state.settings?.delaySec ?? 0,
              wall: _clock.now().difference(hw),
              mono: _clock.monotonic() - hm,
              trip: _tripAtHide,
              promptTrip: _promptAtHide,
            );
        if (lock && state.lockEnabled) {
          unawaited(_shield.dismissPresented());
          _autoEntry = -1;
          _suppressEntry = -1;
          state = state.copyWith(
            phase: AppLockPhase.locked,
            entry: state.entry + 1,
            entryKind: LockEntryKind.resume,
            clearNotice: true,
            bioBlocked: false,
            bioHidden: false,
          );
          unawaited(_probeBio(_epoch));
        }
      case AppLockPhase.locked:
        state = state.copyWith(
          entry: state.entry + 1,
          entryKind: LockEntryKind.resume,
          clearNotice: true,
          bioBlocked: false,
          bioHidden: false,
        );
        unawaited(_probeBio(_epoch));
      case AppLockPhase.error:
        unawaited(retryLoad());
      case AppLockPhase.idle || AppLockPhase.checking || AppLockPhase.off:
        break;
    }
    _revealSoon();
    _resetTrip();
  }

  void _resetTrip() {
    _tripAtHide = false;
    _promptAtHide = false;
    _hiddenWall = null;
    _hiddenMono = null;
  }

  void _onResume() {
    if (!_signedIn) return;
    if (state.phase == AppLockPhase.open && state.cover) {
      state = state.copyWith(cover: false);
    } else if (state.phase == AppLockPhase.locked) {
      _resumedAtMono = _clock.monotonic();
    }
  }

  /// Native parda ikki kadrdan keyin olinadi (qulf paneli chizilib ulgursin).
  void _revealSoon() {
    final binding = SchedulerBinding.instance;
    unawaited(() async {
      await binding.endOfFrame;
      await binding.endOfFrame;
      if (!ref.mounted) return;
      final features = binding.platformDispatcher.accessibilityFeatures;
      await _shield.reveal(animated: !(features.disableAnimations || features.reduceMotion));
    }());
  }

  /// Fondan qaytgan payt (qulf ekranidagi avtomatik so'rov uchun).
  Duration? get resumedAtMono => _resumedAtMono;

  // ════════════════════════════════════════════════════════════════════
  // Yordamchilar
  // ════════════════════════════════════════════════════════════════════

  Future<LockOpResult> _op(Future<LockOpResult> Function() body) async {
    _opRunning = true;
    state = state.copyWith(busy: true);
    try {
      return await body();
    } finally {
      _opRunning = false;
      state = state.copyWith(busy: false);
    }
  }

  void _afterChange(AppLockState next) {
    final armed =
        next.phase == AppLockPhase.checking ||
        next.phase == AppLockPhase.open ||
        next.phase == AppLockPhase.locked ||
        next.phase == AppLockPhase.error;
    if (armed != _armed) {
      _armed = armed;
      unawaited(_shield.setArmed(armed, _colors));
    }
    final hold = next.blocksContent;
    if (hold != _holding) {
      _holding = hold;
      final launch = ref.read(launchHoldProvider.notifier);
      if (hold) {
        launch.hold(appLockHold);
      } else {
        launch.release(appLockHold);
      }
    }
  }

  static String _stamp(DateTime now) => now.toUtc().toIso8601String();

  static void _zero(Uint8List d) => d.fillRange(0, d.length, 0);
}
