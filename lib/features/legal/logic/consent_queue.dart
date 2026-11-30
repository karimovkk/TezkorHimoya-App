import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/pending_consent.dart';

/// Qurilmada qabul qilingan, lekin serverda hali yo'q roziliklar
/// (`Prefs.pendingConsents`, `"<id>|<version>"`).
///
/// - Ro'yxatdan o'tishda belgilangan hujjatlar kod tasdiqlangach shu yerga
///   yoziladi va token paydo bo'lgach (darhol yoki 2FA rollari uchun birinchi
///   kirishda) yuboriladi.
/// - Darvozada qabul qilingan, lekin tarmoq sababli yetib bormaganlari ham
///   shu yerda kutadi.
/// - Server butunlay rad etganlari ([PendingConsent.refused]) qayta
///   yuborilmaydi, lekin foydalanuvchidan qayta so'ralmasin deb shu yerda qoladi.
///
/// Navbat egasi (telefonning oxirgi 9 raqami) va saqlangan vaqti ham `Prefs`
/// da turadi, shuning uchun ilova qayta ochilgandan keyin ham navbat faqat
/// o'z egasi kirganda ishlatiladi. Egasi noma'lum navbat hech kimniki emas,
/// 30 kundan eskisi tashlanadi (web `claimPendingRegistration`). Chiqishda
/// navbat tozalanadi (`ConsentGateController`).
class ConsentQueue {
  ConsentQueue(this._prefs);

  /// Web `PENDING_TTL_MS`.
  static const ttl = Duration(days: 30);

  final Prefs _prefs;

  /// Navbatdagi yozuvlar (30 kundan eski yoki vaqti noma'lum navbat — bo'sh).
  List<PendingConsent> read() {
    if (_stale) return const [];
    final out = <PendingConsent>[];
    for (final raw in _prefs.pendingConsents) {
      final p = PendingConsent.parse(raw);
      if (p != null && !out.any((x) => x.id == p.id)) out.add(p);
    }
    return out;
  }

  /// Qurilmada hech qanday yozuv yo'q (eskirgani ham hisobga olinadi).
  bool get isEmpty => _prefs.pendingConsents.isEmpty;

  /// Ro'yxatdan o'tishda belgilangan hujjatlar (faqat haqiqiy ID'lilar).
  /// Har safar oldingi navbatni almashtiradi.
  Future<void> saveRegistration(List<ConsentDoc> docs, {required String phone}) => _write(
        [
          for (final d in docs)
            if (d.id.isNotEmpty) PendingConsent(d.id, d.version),
        ],
        owner: phoneKey(phone),
      );

  /// Shu egasining navbatiga qo'shadi (shu ID bo'lsa yozuv almashadi).
  /// Boshqa egasining (yoki egasi noma'lum) yozuvlari olib qolinmaydi.
  Future<void> add(List<PendingConsent> items, {required String ownerPhone}) {
    if (items.isEmpty) return Future.value();
    final mine = belongsTo(ownerPhone) ? read() : const <PendingConsent>[];
    return _write(
      [
        for (final p in mine)
          if (!items.any((x) => x.id == p.id)) p,
        ...items,
      ],
      owner: phoneKey(ownerPhone),
    );
  }

  /// Navbatni [items] bilan almashtiradi (yuborilganlari olib tashlangan).
  /// Egasi va saqlangan vaqti o'zgarmaydi.
  Future<void> replace(List<PendingConsent> items) => _write(items);

  Future<void> clear() => _write(const []);

  /// Navbat shu telefon egasinikimi. Egasi noma'lum bo'lsa — yo'q: bunday
  /// navbat hech kimning nomidan yuborilmaydi.
  bool belongsTo(String phone) {
    final owner = _prefs.pendingConsentsOwner ?? '';
    return owner.isNotEmpty && owner == phoneKey(phone);
  }

  /// Oxirgi 9 raqam: `+998 90…` va `99890…` bir xil raqam.
  static String phoneKey(String phone) {
    final d = phone.replaceAll(RegExp(r'\D'), '');
    return d.length > 9 ? d.substring(d.length - 9) : d;
  }

  bool get _stale {
    final at = _prefs.pendingConsentsSavedAt;
    return at == null || DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(at)) > ttl;
  }

  /// [owner] berilsa, egasi va saqlangan vaqti yangilanadi. Bo'sh navbat
  /// egasi va vaqti bilan birga o'chadi. Hamma qiymat kesh'ga birdaniga
  /// yoziladi (oraliq holat o'qilmaydi).
  Future<void> _write(List<PendingConsent> items, {String? owner}) async {
    if (items.isEmpty) {
      await Future.wait([
        _prefs.setPendingConsents(const []),
        _prefs.setPendingConsentsOwner(null),
        _prefs.setPendingConsentsSavedAt(null),
      ]);
      return;
    }
    await Future.wait([
      _prefs.setPendingConsents([for (final p in items) p.encode()]),
      if (owner != null) ...[
        _prefs.setPendingConsentsOwner(owner),
        _prefs.setPendingConsentsSavedAt(DateTime.now().millisecondsSinceEpoch),
      ],
    ]);
  }
}

/// Ilova davomida bitta navbat (holati `Prefs` da).
final consentQueueProvider = Provider<ConsentQueue>((ref) => ConsentQueue(ref.watch(prefsProvider)));
