import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_config.dart';
import 'package:tezkor_himoya_app/core/security/lock_policy.dart';

/// Ilova qulfi bosqichi.
enum AppLockPhase {
  /// Kirilmagan yoki sessiya hali noma'lum — qulf qo'llanmaydi.
  idle,

  /// Yozuv o'qilmoqda (kontent yopiq turadi).
  checking,

  /// Qulf o'rnatilmagan.
  off,

  /// Qulf o'rnatilgan, hozir ochiq.
  open,

  /// Qulflangan — PIN-kod (yoki biometrika) kutilmoqda.
  locked,

  /// Yozuvni o'qib bo'lmadi — yopiq turadi ("Qayta urinish" yoki chiqish).
  error,
}

/// Qulf ekraniga qanday kirildi: ilova ochilishi yoki fondan qaytish.
enum LockEntryKind { cold, resume }

/// Qulf ekranidagi qisqa xabar.
enum LockNotice {
  /// Noto'g'ri PIN-kod.
  wrong,

  /// Tekshirib bo'lmadi (xotira yoki hisoblash xatosi) — urinish sanaladi.
  verifyFailed,

  /// Biometrika tasdiqlamadi.
  bioFailed,

  /// Biometrika vaqtincha bloklangan.
  bioLocked,

  /// Biometrika mavjud emas.
  bioGone,

  /// Telefondagi biometrik ma'lumotlar o'zgargan — biometrika o'chirildi.
  bioChanged,
}

/// Sozlamadagi PIN-kod tekshiruvi maqsadi.
enum PinPurpose {
  /// Qo'shimcha ruxsat (2 daqiqa): biometrikani yoqish, kechikishni uzaytirish.
  sudo,

  /// Qulfni o'chirish.
  off,

  /// PIN-kodni o'zgartirish (joriy kod).
  change,
}

/// PIN-kod tekshiruvi natijasi.
@immutable
sealed class PinResult {
  const PinResult();
}

final class PinOk extends PinResult {
  const PinOk();
}

/// Noto'g'ri: [failed] — ketma-ket xatolar, [cooldown] — endi kutish (0 — yo'q).
final class PinWrong extends PinResult {
  const PinWrong(this.failed, this.cooldown);

  final int failed;
  final Duration cooldown;
}

/// Kutish tugamagan — urinish sanalmadi.
final class PinBlocked extends PinResult {
  const PinBlocked(this.remaining);

  final Duration remaining;
}

/// Boshqa tekshiruv ketmoqda — urinish sanalmadi.
final class PinBusy extends PinResult {
  const PinBusy();
}

/// 10-xato: hisobdan chiqildi.
final class PinSignedOut extends PinResult {
  const PinSignedOut();
}

/// Tekshirib bo'lmadi. [saveFailed] — kod to'g'ri, lekin sozlamani saqlab bo'lmadi.
final class PinError extends PinResult {
  const PinError({this.saveFailed = false});

  final bool saveFailed;
}

/// Sozlama amali natijasi.
enum LockOpResult {
  ok,

  /// Avval PIN-kod kerak (qo'shimcha ruxsat yoki joriy kod).
  needsPin,

  /// Foydalanuvchi bekor qildi.
  cancelled,

  /// Bajarilmadi (saqlab bo'lmadi, tasdiqlanmadi).
  failed,

  /// Biometrika vaqtincha bloklangan.
  lockedOut,

  /// Biometrika mavjud emas.
  unavailable,
}

/// Ilova qulfi holati (`appLockProvider`).
@immutable
class AppLockState {
  const AppLockState({
    this.phase = AppLockPhase.idle,
    this.terminal = false,
    this.settings,
    this.pinLength = kPinLength,
    this.failed = 0,
    this.cooldownUntilMono,
    this.verifying = false,
    this.bio = BiometricSupport.unknown,
    this.bioBlocked = false,
    this.bioHidden = false,
    this.notice,
    this.noticeSeq = 0,
    this.entry = 0,
    this.entryKind = LockEntryKind.cold,
    this.cover = false,
    this.busy = false,
  });

  final AppLockPhase phase;

  /// Majburiy chiqish paneli ("Tushunarli" kutilmoqda).
  final bool terminal;

  /// Faqat `open` va `locked` da.
  final LockSettings? settings;
  final int pinLength;

  /// Ketma-ket xatolar (ombordagi bilan bir xil).
  final int failed;

  /// Kutish tugaydigan payt (monoton soat); null — kutish yo'q.
  final Duration? cooldownUntilMono;
  final bool verifying;

  /// Oxirgi tekshiruv.
  final BiometricSupport bio;

  /// Shu kirishda: biometrika bloklangan (tugma 35 %) / yashirin.
  final bool bioBlocked;
  final bool bioHidden;
  final LockNotice? notice;
  final int noticeSeq;

  /// Har qulflanishda oshadi (avtomatik so'rov — bir kirishda bir marta).
  final int entry;
  final LockEntryKind entryKind;

  /// Maxfiylik pardasi so'ralgan (ilovalar almashtirgichi uchun).
  final bool cover;

  /// Sozlama amali bajarilmoqda.
  final bool busy;

  /// Kontent ko'rinmasligi kerak.
  bool get blocksContent =>
      terminal || phase == AppLockPhase.checking || phase == AppLockPhase.locked || phase == AppLockPhase.error;

  /// Qulf o'rnatilgan (ochiq yoki qulflangan).
  bool get lockEnabled => (phase == AppLockPhase.open || phase == AppLockPhase.locked) && (settings?.enabled ?? false);

  bool get bioEnabled => lockEnabled && settings!.biometric;

  int get attemptsLeft => kMaxFailures - failed;

  bool get inCooldown => cooldownUntilMono != null;

  AppLockState copyWith({
    AppLockPhase? phase,
    bool? terminal,
    LockSettings? settings,
    bool clearSettings = false,
    int? pinLength,
    int? failed,
    Duration? cooldownUntilMono,
    bool clearCooldown = false,
    bool? verifying,
    BiometricSupport? bio,
    bool? bioBlocked,
    bool? bioHidden,
    LockNotice? notice,
    bool clearNotice = false,
    int? noticeSeq,
    int? entry,
    LockEntryKind? entryKind,
    bool? cover,
    bool? busy,
  }) => AppLockState(
    phase: phase ?? this.phase,
    terminal: terminal ?? this.terminal,
    settings: clearSettings ? null : (settings ?? this.settings),
    pinLength: pinLength ?? this.pinLength,
    failed: failed ?? this.failed,
    cooldownUntilMono: clearCooldown ? null : (cooldownUntilMono ?? this.cooldownUntilMono),
    verifying: verifying ?? this.verifying,
    bio: bio ?? this.bio,
    bioBlocked: bioBlocked ?? this.bioBlocked,
    bioHidden: bioHidden ?? this.bioHidden,
    notice: clearNotice ? null : (notice ?? this.notice),
    noticeSeq: noticeSeq ?? this.noticeSeq,
    entry: entry ?? this.entry,
    entryKind: entryKind ?? this.entryKind,
    cover: cover ?? this.cover,
    busy: busy ?? this.busy,
  );

  @override
  String toString() =>
      'AppLockState(${phase.name}${terminal ? ', terminal' : ''}, failed: $failed, entry: $entry, cover: $cover)';
}
