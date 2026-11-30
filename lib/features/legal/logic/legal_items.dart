import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';

/// Hujjatlar ro'yxatidagi band: bitta hujjat yoki "Foydalanish shartlari"
/// guruhi (2026-11-18, foydalanuvchi qarori — oferta, cookie va masofaviy
/// yordam bitta bo'lim bo'lib turadi; 2026-11-20 dan
/// advokat/yuristning hamkorlik hujjatlari ham shu guruhda —
/// [ConsentRules.termsSlugs]). Guruh bosilsa — alohida sahifada ro'yxat
/// (`LegalTermsScreen`), har hujjat — hujjat ko'ruvchisida.
///
/// Faqat ko'rinish uchun: qabul qilinadigan hujjatlar ro'yxati o'zgarmaydi.
sealed class LegalItem {
  const LegalItem();

  /// Bandga kiradigan hujjatlar.
  List<ConsentDoc> get docs;

  /// [docs] tartibida bandlar: guruh birinchi a'zosi turgan joyda, a'zolari
  /// guruh tartibida ([ConsentRules.termsSlugs]). Guruh a'zosi bo'lmasa —
  /// guruh yo'q.
  static List<LegalItem> of(List<ConsentDoc> docs) {
    final terms = [
      for (final d in docs)
        if (ConsentRules.isTerms(d)) d,
    ]..sort((a, b) => ConsentRules.termsRank(a) - ConsentRules.termsRank(b));
    final out = <LegalItem>[];
    var grouped = false;
    for (final d in docs) {
      if (!ConsentRules.isTerms(d)) {
        out.add(LegalDocItem(d));
      } else if (!grouped) {
        grouped = true;
        out.add(LegalTermsItem(terms));
      }
    }
    return out;
  }
}

/// Bitta hujjat.
final class LegalDocItem extends LegalItem {
  const LegalDocItem(this.doc);

  final ConsentDoc doc;

  @override
  List<ConsentDoc> get docs => [doc];
}

/// "Foydalanish shartlari": guruhdagi hujjatlar (kamida bittasi).
final class LegalTermsItem extends LegalItem {
  const LegalTermsItem(this.docs);

  @override
  final List<ConsentDoc> docs;
}
