import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';

/// Skaner (VisionKit / ML Kit) — testlarda soxtasi bilan almashtiriladi.
final docScannerProvider = Provider<DocScanner>((ref) => DocScanner.instance);

/// Bu telefonda hujjat skaneri bormi (sarlavhadagi kamera, "Skanerlarim").
/// Simulyatorda, kamerasiz yoki Play xizmatlarisiz telefonda — false; widget
/// testlarida ham false (kanal chaqirilmaydi). `unavailable` xatosidan keyin
/// qayta o'qiladi (`ref.invalidate`).
final scannerAvailableProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.read(docScannerProvider).isAvailable();
  } catch (_) {
    return false;
  }
});

/// Skanerlash turi (CamScanner'dagi rejimlar, 2026-11-24):
///
/// - [document] — oddiy hujjat (bir yoki bir nechta sahifa, "Aqlli skaner");
/// - [idCard] — ID karta: old va orqa tomoni bitta A4 varaqqa haqiqiy o'lchamda;
/// - [book] — kitob: ochiq ikki bet (yoyilma) ikki sahifaga bo'linadi;
/// - [text] — matn: rasmdagi yozuv darhol o'qiladi (nusxa, TXT, Word);
/// - [idPhoto] — hujjat uchun surat (3×4 va boshqa o'lchamlar, oq fon).
enum ScanMode {
  document,
  idCard,
  book,
  text,
  idPhoto;

  /// Havoladagi qiymat (`?mode=`); noma'lum yoki yo'q — null.
  static ScanMode? parse(String? raw) {
    for (final m in values) {
      if (m.name == raw) return m;
    }
    return null;
  }
}

/// Skanerdan ko'rib chiqish sahifasiga uzatiladigan ish: kamera yopilganda
/// ([expected] ta varaq yozilmoqda — sahifa skelet bilan ochiladi) varaqlarning
/// o'zi hali kelmagan bo'lishi mumkin ([result]). null — bekor qilindi.
/// [mode] — qaysi rejimdan (kitob va matn varaqlari avval o'z sahifasiga boradi).
class ScanJob {
  ScanJob({required this.expected, required this.result, this.mode = ScanMode.document});

  final int expected;
  final Future<DocScanPages?> result;
  final ScanMode mode;
}

/// Ko'rib chiqish sahifasi uchun kutilayotgan ish ([ScanJob]). Yo'l (`/scans/review`)
/// `extra` siz ochiladi (router yangilanganda `extra` yo'qolib, bo'sh sahifa
/// qolardi) — sahifa ishni shu yerdan bir marta oladi ([ScanJobHolder.take]).
final scanJobProvider = NotifierProvider<ScanJobHolder, ScanJob?>(ScanJobHolder.new);

class ScanJobHolder extends Notifier<ScanJob?> {
  @override
  ScanJob? build() => null;

  void put(ScanJob job) => state = job;

  /// Ishni oladi va bo'shatadi (ikkinchi marta — null).
  ScanJob? take() {
    final job = state;
    state = null;
    return job;
  }
}
