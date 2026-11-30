import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_document_screen.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_terms_screen.dart';

// Huquqiy hujjatlarni ochish (2026-11-20): pastdan chiqadigan oynalar o'rnida
// alohida to'liq sahifalar — ildiz navigatorida (pastki menyu ustida),
// kirmagan foydalanuvchiga ham (ro'yxatdan o'tish, rozilik oynasi). Sahifa
// ochilgan joyning ustida turadi: "orqaga" (tugma, tizim, iOS surishi) —
// forma, ro'yxat yoki rozilik oynasiga, yozilganlar joyida.

/// Bitta hujjat — hujjat ko'ruvchisida ([LegalDocumentScreen], "O'qish").
/// [doc] ning nomi, versiyasi va sanasi matn yuklanguncha sarlavhada turadi.
Future<void> openLegalDoc(BuildContext context, ConsentDoc doc) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LegalDocumentScreen(slug: doc.slug, doc: doc),
      ),
    );

/// "Foydalanish shartlari" sahifasi ([LegalTermsScreen]): guruh hujjatlari
/// qatorlarda, har biri ko'ruvchida ochiladi.
Future<void> openLegalTerms(BuildContext context, List<ConsentDoc> docs) => Navigator.of(
  context,
  rootNavigator: true,
).push<void>(MaterialPageRoute<void>(builder: (_) => LegalTermsScreen(docs: docs)));
