/// Hududlar: O'zbekistonning 14 ta hududi (2026-11-18, foydalanuvchi qarori:
/// hamma ro'yxatda to'liq 14 ta) va backenddagi eski erkin matnni kalitga
/// moslash. Hammasi yadroda (`core/regions/region_keys.dart`) — bu fayl
/// mavjud nomlarni saqlaydi.
///
/// Backend 2026-11-21 dan `region` ni faqat kalit sifatida beradi va qabul
/// qiladi (MOBILE §4); erkin matnni moslash eski yozuvlar va keshdagi
/// javoblar uchun qoladi. Moslik interfeys tiliga BOG'LIQ EMAS.
///
/// Web: `law/lib/lawyers.ts` (`REGION_KEYS`), `law/lib/labels.ts` (`regionKeyOf`).
library;

import 'package:tezkor_himoya_app/core/regions/region_keys.dart';

/// Kalitlar foydalanuvchi bergan tartibda: Toshkent shahri, keyin alifbo
/// bo'yicha, Toshkent viloyati — "T" harfida.
const regionKeys = regionKeyOrder;

/// Hudud kaliti ([regionKeys] dan biri). Topilmasa ''.
///
/// Toshkent: "viloyat", "region", "oblast" (qisqartmasi bilan) bo'lsa —
/// viloyat, aks holda — shahar.
String regionKeyOf(String? value) => regionKeyFrom(value);
