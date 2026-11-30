import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_open.dart';

/// Ro'yxatdan o'tishdagi rozilik matnidagi hujjat havolasi (eski nom).
///
/// 2026-11-20 (foydalanuvchi: "g'alati modalkalarni olib tashla, hujjat
/// to'liq original formatda ochilsin"): pastdan chiqadigan oyna o'rnida hujjat
/// alohida to'liq sahifada — hujjat ko'ruvchisida ("O'qish"; "Varaq" — asl
/// ko'rinish). Forma o'z joyida qoladi: "orqaga" — to'xtagan joyga.
/// "Foydalanish shartlari" guruhi — `showTermsSheet` (guruh sahifasi).
Future<void> showLegalDocSheet(BuildContext context, ConsentDoc doc) => openLegalDoc(context, doc);
