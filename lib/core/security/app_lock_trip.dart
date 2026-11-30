import 'package:flutter/foundation.dart';

/// Ilovaning o'zi tashqariga chiqaradigan amallar (havola, fayl, ulashish,
/// galereya) oldidan: "hozir fonga o'tsak — bu safar".
///
/// Safar 5 s ichida boshlansa ([kTripArmWindow]) va max(kechikish, 3 daqiqa)
/// dan qisqa bo'lsa — qaytganda qulflanmaydi, chiqishda parda chaqnamaydi.
/// Qulf yo'q (yoki controller yaratilmagan) bo'lsa — hech narsa qilmaydi.
///
/// [blocking] — qulf kontentni yopib turibdi: tizim oynalari (fayl ko'ruvchi,
/// ulashish, galereya) ochilmaydi — ular qulf panelining
/// USTIDA chiqib qolardi (native oynani Flutter qatlami yopa olmaydi). Masalan,
/// sekin yuklangan hujjat qulf o'rnatilgandan keyin tugasa.
abstract final class AppLockTrip {
  static void Function()? _hook;
  static bool Function()? _blocking;

  /// Tashqariga chiqishdan oldin chaqiriladi.
  static void expectReturn() => _hook?.call();

  /// Qulf kontentni yopib turibdi (qulflangan, tekshirilmoqda, xato yoki
  /// majburiy chiqish paneli) — tizim oynasi ochilmasin.
  static bool get blocking => _blocking?.call() ?? false;

  /// Controller ro'yxatdan o'tadi; qaytgan funksiya — bekor qilish (faqat o'zinikini).
  static VoidCallback register(void Function() hook) {
    _hook = hook;
    return () {
      if (identical(_hook, hook)) _hook = null;
    };
  }

  /// [blocking] manbai (controller); qaytgan funksiya — bekor qilish (faqat o'zinikini).
  static VoidCallback registerBlocking(bool Function() probe) {
    _blocking = probe;
    return () {
      if (identical(_blocking, probe)) _blocking = null;
    };
  }
}
