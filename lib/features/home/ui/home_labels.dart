/// Bosh sahifa uchun nomlar: hududlar, huquqiy yo'nalishlar, mutaxassis turi,
/// mutaxassisliklar va buyurtma holatlari.
///
/// Matnlar faqat `home` ARB qismida (`lawyers` qismining kalitlari
/// ishlatilmaydi — bo'limlar bir-biriga bog'lanmasin); kalit → matn moslash
/// shu yerda.
/// Web: `law/lib/labels.ts` (`regionKeyOf`), `components/marketplace/bits.tsx`
/// (`sellerTypeLabel`, `specLabel`), `law/lib/orderStatus.ts`.
library;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/case_step.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_text.dart';

/// Hududlar — 14 ta (2026-11-18, foydalanuvchi qarori), shu tartibda: Toshkent
/// shahri, keyin o'zbekcha alifbo bo'yicha. Kalitlar ro'yxatdan o'tishdagi
/// (`UzRegion`) bilan bir xil.
///
/// Diqqat (2026-11-23): bosh sahifa ekranlari hudud nomini ko'rsatmaydi —
/// [homeRegions], [homeRegionName] va [homeRegionLabel] faqat
/// `test/features/home/home_screen_test.dart` da ishlatiladi. Hudud nomlari
/// endi yadroda (`core/regions/region_label.dart` — `GET /regions`). O'chirish
/// shu test bilan birga.
const homeRegions = [
  'tashkent',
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

/// 8 ta huquqiy yo'nalish (web `legalAreas.ts` tartibida).
const homeLegalAreas = ['labor', 'traffic', 'family', 'property', 'business', 'inheritance', 'criminal', 'consumer'];

String homeRegionName(AppLocalizations l, String key) => switch (key) {
  'tashkent' => l.homeRegionTashkent,
  'andijan' => l.homeRegionAndijan,
  'bukhara' => l.homeRegionBukhara,
  'fergana' => l.homeRegionFergana,
  'jizzakh' => l.homeRegionJizzakh,
  'namangan' => l.homeRegionNamangan,
  'navoi' => l.homeRegionNavoi,
  'kashkadarya' => l.homeRegionKashkadarya,
  'karakalpakstan' => l.homeRegionKarakalpakstan,
  'samarkand' => l.homeRegionSamarkand,
  'syrdarya' => l.homeRegionSyrdarya,
  'surkhandarya' => l.homeRegionSurkhandarya,
  'tashkent_region' => l.homeRegionTashkentRegion,
  'khorezm' => l.homeRegionKhorezm,
  _ => key,
};

/// Erkin matnli hudud → joriy tildagi nom (kalitga mos kelmasa — o'zi).
/// Avval aniq nom, keyin nom prefiksi, oxirida kalit (uzunrog'i oldin:
/// "Tashkent region" — viloyat, shahar emas).
String homeRegionLabel(AppLocalizations l, String raw) {
  final s = raw.trim();
  if (s.isEmpty) return '';
  if (homeRegions.contains(s)) return homeRegionName(l, s);
  final low = s.toLowerCase();
  for (final r in homeRegions) {
    if (homeRegionName(l, r).toLowerCase() == low) return homeRegionName(l, r);
  }
  for (final r in homeRegions) {
    final name = homeRegionName(l, r).toLowerCase();
    if (name.startsWith(low) || low.startsWith(name)) return homeRegionName(l, r);
  }
  final byLength = [...homeRegions]..sort((a, b) => b.length - a.length);
  for (final r in byLength) {
    if (low.contains(r) || low.contains(r.replaceAll('_', ' '))) return homeRegionName(l, r);
  }
  return s;
}

String homeAreaTitle(AppLocalizations l, String key) => switch (key) {
  'labor' => l.homeLegalLabor,
  'family' => l.homeLegalFamily,
  'property' => l.homeLegalProperty,
  'traffic' => l.homeLegalTraffic,
  'business' => l.homeLegalBusiness,
  'inheritance' => l.homeLegalInheritance,
  'criminal' => l.homeLegalCriminal,
  'consumer' => l.homeLegalConsumer,
  _ => key,
};

String homeAreaSub(AppLocalizations l, String key) => switch (key) {
  'labor' => l.homeAreaLaborSub,
  'family' => l.homeAreaFamilySub,
  'property' => l.homeAreaPropertySub,
  'traffic' => l.homeAreaTrafficSub,
  'business' => l.homeAreaBusinessSub,
  'inheritance' => l.homeAreaInheritanceSub,
  'criminal' => l.homeAreaCriminalSub,
  'consumer' => l.homeAreaConsumerSub,
  _ => '',
};

String homeSellerType(AppLocalizations l, String type) => switch (type) {
  'advokat' => l.homeRoleAdvokat,
  'yurist' => l.homeRoleYurist,
  'advokat_tashkiloti' => l.homeRoleOrganization,
  _ => humanizeSlug(type),
};

String? _area(AppLocalizations l, String key) => switch (key) {
  'criminal' => l.homeSpecCriminal,
  'economic' => l.homeSpecEconomic,
  'civil' => l.homeSpecCivil,
  'family' => l.homeSpecFamily,
  'labor' => l.homeSpecLabor,
  'administrative' => l.homeSpecAdministrative,
  'tax' => l.homeSpecTax,
  'ip' => l.homeSpecIp,
  'migration' => l.homeSpecMigration,
  'realEstate' => l.homeSpecRealEstate,
  'meros' => l.homeCatMeros,
  'zarar-va-istemolchi-huquqlari' => l.homeCatZararVaIstemolchiHuquqlari,
  'oila-va-nikoh' => l.homeCatOilaVaNikoh,
  'uy-joy-va-kochmas-mulk' => l.homeCatUyJoyVaKochmasMulk,
  'qarz-pul-va-undirish' => l.homeCatQarzPulVaUndirish,
  'sud-va-nizolar' => l.homeCatSudVaNizolar,
  'jinoyat-ishlari' => l.homeCatJinoyatIshlari,
  'mamuriy-ishlar' => l.homeCatMamuriyIshlar,
  'mehnat-qonunchiligi' => l.homeCatMehnatQonunchiligi,
  'biznes-ochish-va-kompaniya' => l.homeCatBiznesOchishVaKompaniya,
  'shartnomalar' => l.homeCatShartnomalar,
  'soliq-va-bojxona' => l.homeCatSoliqVaBojxona,
  'hujjat-va-arizalar' => l.homeCatHujjatVaArizalar,
  'davlat-organlari-bilan-nizolar' => l.homeCatDavlatOrganlariBilanNizolar,
  'tadbirkorlik-va-biznes-himoyasi' => l.homeCatTadbirkorlikVaBiznesHimoyasi,
  'brend-intellektual-mulk-va-internet' => l.homeCatBrendIntellektualMulkVaInternet,
  'xorij-viza-va-migratsiya' => l.homeCatXorijVizaVaMigratsiya,
  'iqtisod-biznes-va-qardorilika-oid-ishlar' => l.homeCatIqtisodBiznesVaQardorilikaOidIshlar,
  'legal-doc-criminal' => l.homeCatLegalDocCriminal,
  'legal-doc-administrative' => l.homeCatLegalDocAdministrative,
  _ => null,
};

const _specAreas = <(String, String)>[
  (r'^(labou?r|employ|mehnat)', 'labor'),
  (r'^(family|oila|marriage|divorce|aliment)', 'family'),
  (r'^(civil|fuqarolik)', 'civil'),
  (r'^(criminal|jinoy)', 'criminal'),
  (r'^(real-?estate|property|housing|ko.?chmas|uy-joy)', 'realEstate'),
  (r'^(tax|soliq)', 'tax'),
  (r'^(admin|ma.?muriy)', 'administrative'),
  (r'^(ip|intellectual|brand|patent)([-_]|$)', 'ip'),
  (r'^(migration|immigration|visa)', 'migration'),
  (r'^(econom|business|corporate|biznes|iqtisod)', 'economic'),
  (r'^(inherit|meros)', 'meros'),
  (r'^(consumer|iste.?molchi)', 'zarar-va-istemolchi-huquqlari'),
];

/// Mutaxassislik slug'i → yo'nalish nomi (web `specLabel`).
String homeSpecLabel(AppLocalizations l, String value) {
  final k = value.trim().toLowerCase();
  final direct = _area(l, k);
  if (direct != null) return direct;
  for (final (re, area) in _specAreas) {
    if (RegExp(re).hasMatch(k)) {
      final name = _area(l, area);
      if (name != null) return name;
      break;
    }
  }
  return humanizeSlug(value);
}

/// Kuzatuv qadamining matni (ekran o'quvchi uchun; backend matni emas).
/// Mutaxassis hali qabul qilmagan yoki tanlanayotgan ish — "Mutaxassis
/// tanlanmoqda".
String homeStageText(AppLocalizations l, HomeOrder o) {
  final stage = caseStageOf(o.status);
  final choosing = stage == CaseStage.request || stage == CaseStage.matching || stage == CaseStage.accept;
  return switch (o.step) {
    1 => stage == CaseStage.matching ? l.homeStageMatching : l.homeStageRequest,
    2 => o.awaitingSeller ? l.homeStageMatching : l.homeStageAccept,
    3 => o.awaitingSeller || choosing ? l.homeStageMatching : l.homeStageWork,
    _ => l.homeStageDone,
  };
}
