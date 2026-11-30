/// O'zbekistonning 14 ta hududi kalitlari va eski erkin matnni kalitga
/// moslash.
///
/// Backend (2026-11-21, MOBILE §4) `region` maydonida faqat shu 14 kalitni
/// qabul qiladi (ro'yxatdan o'tish, advokat profili, xarid). Boshqa qiymat —
/// 422 `region_invalid`. Javoblardagi `region` ham endi kalit (eski yozuvlar
/// kalitga ko'chirilgan); nomi `GET /regions` dan (`region_label.dart`).
///
/// Tartib — egasi qarori (2026-11-18): Toshkent shahri birinchi, qolganlari
/// o'zbekcha alifbo bo'yicha (Toshkent viloyati — "T" harfida). Backend
/// tartibi boshqacha — ro'yxatlar shu tartibda chiziladi.
///
/// Web: `law/lib/lawyers.ts` (`REGION_KEYS`), `law/lib/labels.ts` (`regionKeyOf`).
library;

import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

/// 14 ta hudud kaliti — egasi tartibida.
const regionKeyOrder = <String>[
  'tashkent', // Toshkent shahri
  'andijan',
  'bukhara',
  'fergana',
  'jizzakh',
  'namangan',
  'navoi',
  'kashkadarya',
  'karakalpakstan',
  'samarkand',
  'syrdarya',
  'surkhandarya',
  'tashkent_region',
  'khorezm',
];

/// [value] — 14 kalitdan biri (aynan shu ko'rinishda).
bool isRegionKey(String value) => regionKeyOrder.contains(value);

/// Boshqa tizimlardagi kalitlar (web call-center: `tashkent_city` va h.k.).
const _keyAliases = {
  'tashkent_city': 'tashkent',
  'toshkent_shahri': 'tashkent',
  'toshkent_viloyati': 'tashkent_region',
  'tashkent_oblast': 'tashkent_region',
  'qoraqalpogiston': 'karakalpakstan',
  'sirdaryo': 'syrdarya',
  'surxondaryo': 'surkhandarya',
};

/// Hudud nomi o'zaklari (lotinlashtirilgan, apostrofsiz, kichik harfda) va
/// markaz shaharlari.
const _stems = <(String, List<String>)>[
  ('andijan', ['andij']),
  ('bukhara', ['buxor', 'buxar', 'bukhar', 'buhar']),
  ('fergana', ['fargon', 'fergan', 'qoqon', 'kokand', 'margilon', 'margilan']),
  ('jizzakh', ['jizza', 'jizak', 'djizak', 'dzhizak']),
  ('namangan', ['namangan']),
  ('navoi', ['navoi', 'navoy', 'zarafshon', 'zarafshan']),
  ('kashkadarya', ['qashqadar', 'kashkadar', 'qarshi', 'karshi']),
  ('karakalpakstan', ['qoraqalpo', 'qaraqalpa', 'karakalpa', 'nukus']),
  ('samarkand', ['samarq', 'samark']),
  ('syrdarya', ['sirdar', 'syrdar', 'guliston', 'gulistan']),
  ('surkhandarya', ['surxon', 'surxan', 'surkhan', 'termiz', 'termez']),
  ('khorezm', ['xorazm', 'xorezm', 'khorezm', 'khorazm', 'urganch', 'urgench', 'xiva', 'khiva']),
  ('tashkent_region', ['chirchiq', 'chirchik', 'olmaliq', 'almalyk', 'angren', 'bekobod', 'bekabad', 'nurafshon']),
];

final _apostrophes = RegExp("[’'ʻʼ`‘]");
final _nonLetters = RegExp(r'[^a-z0-9]+');

String _norm(String s) =>
    ' ${UzTranslit.cyrToLat(s.toLowerCase()).toLowerCase().replaceAll(_apostrophes, '').replaceAll(_nonLetters, ' ').trim()} ';

/// Faqat kalit yoki boshqa tizimdagi kalit nomi (`tashkent_city`, katta-kichik
/// harf farqisiz) → 14 kalitdan biri; erkin matn — ''. Odam yozgan matn
/// (manzil, tuman) kalitga "taxmin" qilinmasligi kerak bo'lgan joylar uchun.
String regionKeyExact(String? value) {
  final s = (value ?? '').trim();
  if (isRegionKey(s)) return s;
  final low = s.toLowerCase();
  if (isRegionKey(low)) return low;
  return _keyAliases[low] ?? '';
}

/// Eski erkin matnli hudud ("Toshkent shahri", "г. Ташкент", "Samarqand
/// viloyati", "Chirchiq") yoki kalit → 14 kalitdan biri. Topilmasa ''.
///
/// Moslik interfeys tiliga bog'liq emas: matn lotinga o'giriladi va hudud
/// nomi o'zagi (o'zbek, rus, ingliz yozuvida) hamda markaz shahri bo'yicha
/// topiladi. Toshkent: "viloyat", "region", "oblast" (qisqartmasi bilan)
/// bo'lsa — viloyat, aks holda — shahar.
String regionKeyFrom(String? value) {
  final s = (value ?? '').trim();
  if (s.isEmpty) return '';
  final exact = regionKeyExact(s);
  if (exact.isNotEmpty) return exact;
  final n = _norm(s);
  if (n.trim().isEmpty) return '';
  if (n.contains('toshkent') || n.contains('tashkent')) {
    return n.contains('viloyat') || n.contains(' vil ') || n.contains('region') || n.contains('obl')
        ? 'tashkent_region'
        : 'tashkent';
  }
  for (final (key, stems) in _stems) {
    if (stems.any(n.contains)) return key;
  }
  return '';
}
