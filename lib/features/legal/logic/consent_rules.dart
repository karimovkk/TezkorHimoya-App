import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_ref.dart';

/// Rozilik qoidalari (sof funksiyalar).
///
/// Web manbasi: `cmpVersion`, `currentConsents`, `CONSENT_AUDIENCE`,
/// `consentsFor` (`law/lib/services/backend.ts`), `sameVersion`,
/// `consentStatus` (`law/lib/consents.ts`).
abstract final class ConsentRules {
  /// Mobil ilovada umuman ko'rsatilmaydigan va qabul qilinmaydigan hujjatlar.
  /// 2026-11-18, foydalanuvchi qarori: mobil ilovada yosh cheklovi yo'q —
  /// "18 yoshdan katta foydalanuvchi tasdig'i" (`age_18`) ro'yxatdan o'tishda,
  /// rozilik oynasida va hujjatlar ro'yxatida chiqmaydi.
  ///
  /// App Store nashri: ilovada xarid yo'q, shuning uchun qaytarish va kafolat
  /// qoidalari (`payment_refund_warranty`) ham ko'rsatilmaydi va qabul
  /// qilinmaydi.
  static const hiddenSlugs = {'age_18', 'payment_refund_warranty'};

  /// "Foydalanish shartlari" (2026-11-18, foydalanuvchi qarori): bu hujjatlar
  /// ro'yxatlarda bitta band bo'lib turadi, bosilsa ichida shu tartibda
  /// ochiladi. Faqat ko'rinish — qabul qilish avvalgidek har hujjat uchun
  /// alohida (`POST /legal/consents/{id}/accept`).
  ///
  /// 2026-11-20 (foydalanuvchi: "mijozda hujjatlar kamaytirilib, tartibli
  /// ichiga joylangan — advokat/yuristda ham shu yechimni qil"): advokat va
  /// yuristning hamkorlik ofertasi va advokatlik tuzilmasi bilan shartnoma
  /// ham shu guruhda (ofertadan keyin) — ro'yxatdan o'tishda ular ham mijozdagi
  /// kabi to'rtta havolani ko'radi. Mijozga bu ikkisi umuman berilmaydi.
  static const termsSlugs = [
    'user_offer',
    'lawyer_partnership_offer',
    'advocate_partnership',
    'organization_agreement',
    'cookie',
    'remote_assistance_consent',
  ];

  /// Backendning eski nomi: `terms` — `user_offer` taxallusi.
  static const _termsAliases = {'terms'};

  /// Hujjat "Foydalanish shartlari" guruhidanmi.
  static bool isTerms(ConsentDoc doc) => termsSlugs.contains(doc.slug) || _termsAliases.contains(doc.slug);

  /// Guruh ichidagi o'rni (taxallus — oferta o'rnida).
  static int termsRank(ConsentDoc doc) => _termsAliases.contains(doc.slug) ? 0 : termsSlugs.indexOf(doc.slug);

  /// Hujjatlar yuklanmaguncha (yoki yuklab bo'lmasa) ro'yxatdan o'tishda
  /// ko'rsatiladigan qatorlar — production'dagi mijoz hujjatlari, o'qish
  /// tartibida ("Foydalanish shartlari" guruhi ham to'liq chiqadi).
  static const placeholderSlugs = [
    'user_offer',
    'privacy',
    'platform_rules',
    'cookie',
    'personal_data_consent',
    'remote_assistance_consent',
  ];

  /// O'qish tartibi: oferta (oldin "terms"), maxfiylik, qoidalar (oldin
  /// "legal_disclaimer"), keyin qolganlari alifbo bo'yicha.
  static const _order = ['user_offer', 'terms', 'privacy', 'platform_rules', 'legal_disclaimer'];

  /// Kim uchun — ZAXIRA (eski backend: `audience` bo'sh `[]`): web kabi slug
  /// bo'yicha aniqlanadi; ro'yxatda yo'q slug — hamma uchun.
  /// `client_provider_contract` har buyurtmada alohida imzolanadi, ro'yxatdan
  /// o'tishda emas. 2026-11-23 dan backend `audience` va `acceptance_required`
  /// ni to'ldiradi — ro'yxatda kamida bitta hujjatda `audience` bo'lsa, shu
  /// maydonlar ishlatiladi ([serverAudience]).
  ///
  /// Backend hujjatlarni qayta nomlagan (web admin `REQUIRED_SLUGS`, backend
  /// eecebb9): `lawyer_partnership_offer` = hamkorlik ofertasi,
  /// `client_advocate_contract_template` = mijoz-advokat shartnoma shabloni.
  /// Web `CONSENT_AUDIENCE` da faqat eski nomlar bor, shuning uchun bu ikkisi
  /// web'da mijozga ham chiqib qoladi. Bu yerda web izohidagi maqsadga ko'ra
  /// (va eski mobil ilova `signupDocs.ts` dagidek) yangi nomlar ham qo'shilgan.
  static const _audience = <String, List<ConsentAudience>>{
    'advocate_partnership': [ConsentAudience.lawyer, ConsentAudience.advocate],
    'lawyer_partnership_offer': [ConsentAudience.lawyer, ConsentAudience.advocate],
    'organization_agreement': [ConsentAudience.advocate],
    'client_provider_contract': [],
    'client_advocate_contract_template': [],
  };

  /// `"1.10" > "1.9"`: raqamli bo'laklar solishtiriladi.
  static int compareVersions(String a, String b) {
    List<int> parts(String v) =>
        v.split(RegExp(r'[^0-9]+')).where((s) => s.isNotEmpty).map((s) => int.tryParse(s) ?? 0).toList();
    final pa = parts(a);
    final pb = parts(b);
    final n = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < n; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x - y;
    }
    return 0;
  }

  /// `"1"`, `"1.0"` va `"v1.0"` bir xil; raqamsiz versiyalar matn sifatida.
  static bool sameVersion(String a, String b) {
    final x = a.trim();
    final y = b.trim();
    if (x == y) return true;
    final digit = RegExp(r'\d');
    if (!digit.hasMatch(x) || !digit.hasMatch(y)) return false;
    return compareVersions(x, y) == 0;
  }

  /// Hozir qabul qilinishi kerak bo'lganlar: faqat faol, har slug uchun eng
  /// yangi versiya (teng bo'lsa — keyinroq yaratilgani), o'qish tartibida.
  /// [hiddenSlugs] (yosh tasdig'i) bu yerdan o'tmaydi — ro'yxatdan o'tish,
  /// rozilik oynasi va sozlamalardagi ro'yxat shu funksiyadan oladi.
  static List<ConsentDoc> currentConsents(List<ConsentDoc> docs) {
    final best = <String, ConsentDoc>{};
    for (final d in docs) {
      if (!d.active || hiddenSlugs.contains(d.slug)) continue;
      final cur = best[d.slug];
      if (cur == null) {
        best[d.slug] = d;
        continue;
      }
      final c = compareVersions(d.version, cur.version);
      if (c > 0 || (c == 0 && _isLater(d, cur))) best[d.slug] = d;
    }
    int rank(String slug) {
      final i = _order.indexOf(slug);
      return i < 0 ? _order.length : i;
    }

    final out = best.values.toList()
      ..sort((a, b) {
        final r = rank(a.slug) - rank(b.slug);
        return r != 0 ? r : a.slug.compareTo(b.slug);
      });
    return out;
  }

  /// Sozlamalardagi "Huquqiy hujjatlar" ro'yxati (2026-11-20): "Foydalanish
  /// shartlari" guruhidagi rolga tegishli hujjatlar (advokat va yuristning
  /// hamkorlik ofertasi, tashkilot shartnomasi) faqat o'z auditoriyasiga —
  /// mijoz guruh ichida o'ziga tegishli bo'lmagan ofertalarni ko'rmaydi.
  /// Guruhdan tashqari hujjatlar o'zgarmaydi; [audience] noma'lum — hammasi.
  ///
  /// [role] — backend roli (`advokat` va `advokat_tashkiloti` bir xil
  /// [ConsentAudience.advocate], lekin backend ularni ajratadi).
  static List<ConsentDoc> listFor(List<ConsentDoc> docs, ConsentAudience? audience, {String role = ''}) {
    final server = serverAudience(docs);
    return [
      for (final d in docs)
        if (audience == null || !isTerms(d) || _appliesTo(d, audience, server: server, role: role)) d,
    ];
  }

  /// [audience] uchun hujjatlar ([hiddenSlugs] hech kimga emas). Backend
  /// `audience` ni to'ldirgan bo'lsa — u ([role] — backend roli), bo'lmasa slug
  /// bo'yicha zaxira.
  static List<ConsentDoc> consentsFor(List<ConsentDoc> docs, ConsentAudience audience, {String role = ''}) {
    final server = serverAudience(docs);
    return [
      for (final d in docs)
        if (!hiddenSlugs.contains(d.slug) && _appliesTo(d, audience, server: server, role: role)) d,
    ];
  }

  /// Qabul qilinishi SHART bo'lganlar (rozilik darvozasi): [consentsFor], backend
  /// ixtiyoriy degan (`acceptance_required: false` — cookie, masofaviy yordam)
  /// hujjatlarsiz. Eski backend bu maydonni hammasiga `false` berardi — u
  /// `audience` to'ldirilgandagina hisobga olinadi.
  static List<ConsentDoc> requiredFor(List<ConsentDoc> docs, ConsentAudience audience, {String role = ''}) {
    final server = serverAudience(docs);
    return [
      for (final d in consentsFor(docs, audience, role: role))
        if (!server || d.acceptanceRequired != false) d,
    ];
  }

  /// Backend `audience` ni to'ldirganmi (kamida bitta hujjatda bor).
  static bool serverAudience(Iterable<ConsentDoc> docs) => docs.any((d) => d.audience.isNotEmpty);

  /// Backend rollari (`audience` qiymatlari).
  static const backendRoles = {'client', 'yurist', 'advokat', 'advokat_tashkiloti'};

  /// `audience` dagi kalit: [role] ma'lum backend roli bo'lsa — o'zi, aks holda
  /// [audience] dan (ro'yxatdan o'tishda: mijoz, yurist, advokat).
  static String roleKey(ConsentAudience audience, {String role = ''}) {
    final r = role.trim().toLowerCase();
    if (backendRoles.contains(r)) return r;
    return switch (audience) {
      ConsentAudience.client => 'client',
      ConsentAudience.lawyer => 'yurist',
      ConsentAudience.advocate => 'advokat',
      ConsentAudience.staff => 'staff',
    };
  }

  static bool _appliesTo(ConsentDoc d, ConsentAudience audience, {required bool server, String role = ''}) =>
      server ? d.audience.contains(roleKey(audience, role: role)) : (_audience[d.slug]?.contains(audience) ?? true);

  /// Hujjat qabul qilinganmi: shu ID va bir xil versiya (biri noma'lum bo'lsa
  /// ham mos), yoki shu slug va bir xil (bo'sh bo'lmagan) versiya.
  static bool isCovered(ConsentDoc doc, Iterable<ConsentRef> accepted) => accepted.any(
    (r) =>
        (r.id == doc.id && (r.version.isEmpty || doc.version.isEmpty || sameVersion(r.version, doc.version))) ||
        (r.slug.isNotEmpty &&
            r.slug == doc.slug &&
            r.version.isNotEmpty &&
            doc.version.isNotEmpty &&
            sameVersion(r.version, doc.version)),
  );

  /// Hali qabul qilinmaganlar.
  static List<ConsentDoc> missing(List<ConsentDoc> required, Iterable<ConsentRef> accepted) => [
    for (final d in required)
      if (!isCovered(d, accepted)) d,
  ];

  static bool _isLater(ConsentDoc a, ConsentDoc b) {
    final x = a.createdAtDate;
    final y = b.createdAtDate;
    if (x != null && y != null) return x.isAfter(y);
    return a.createdAt.compareTo(b.createdAt) > 0;
  }
}
