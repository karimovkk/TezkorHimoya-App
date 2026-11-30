import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_open.dart';

/// "Foydalanish shartlari" — eski nom: ro'yxatdan o'tish shu nom bilan
/// chaqiradi. 2026-11-20 dan pastdan chiqadigan oyna (ichida ochiladigan
/// bo'limlar) yo'q — alohida to'liq sahifa ochiladi ([openLegalTerms] →
/// `LegalTermsScreen`), har hujjat hujjat ko'ruvchisida.
Future<void> showTermsSheet(BuildContext context, List<ConsentDoc> docs) => openLegalTerms(context, docs);
