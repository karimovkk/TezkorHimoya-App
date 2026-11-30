/// Backend qiymatlarining tarjima qilingan nomlari (tur, hudud, til,
/// mutaxassislik, kategoriya, muddat, reyting omillari).
///
/// Web: `components/marketplace/bits.tsx` (`sellerTypeLabel`, `specLabel`,
/// `categoryLabel`, `langLabel`, `deliveryLabel`), `law/lib/labels.ts`
/// (`regionLabel`), `law/lib/categoryNames.ts`.
library;

import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/regions/region_label.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/languages.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/seller_filter.dart';

String sellerTypeLabel(AppLocalizations l, String type) => switch (type) {
  'advokat' => l.lawyersRoleAdvokat,
  'yurist' => l.lawyersRoleYurist,
  'advokat_tashkiloti' => l.lawyersRoleOrganization,
  _ => humanizeSlug(type),
};

/// Hudud nomi (14 ta hududdan biri, `regions.dart` → `regionKeys`) — yadrodagi
/// [regionLabelOf] (bugun qisqa nom; egasi qarori 4 — backend nomi).
String regionName(AppLocalizations l, String key) => regionLabelOf(l, key);

/// Mantiq qatlami uchun nomlar.
SellerLabels sellerLabels(AppLocalizations l) =>
    SellerLabels(regionName: (k) => regionName(l, k), specName: (raw) => specLabel(l, raw));

/// Hudud nomi — kalit yoki eski erkin matn (kalitga mos kelsa — uning nomi,
/// aks holda o'zi — ilova yozuvida, [serverTextIn]).
String regionLabel(AppLocalizations l, String raw) => regionLabelOf(l, raw);

/// `enums.areas.*`: eski yo'nalish kalitlari va kategoriya slug'lari.
String? areaName(AppLocalizations l, String key) => switch (key) {
  'criminal' => l.lawyersSpecCriminal,
  'economic' => l.lawyersSpecEconomic,
  'civil' => l.lawyersSpecCivil,
  'family' => l.lawyersSpecFamily,
  'labor' => l.lawyersSpecLabor,
  'administrative' => l.lawyersSpecAdministrative,
  'tax' => l.lawyersSpecTax,
  'ip' => l.lawyersSpecIp,
  'migration' => l.lawyersSpecMigration,
  'realEstate' => l.lawyersSpecRealEstate,
  'oila-va-nikoh' => l.lawyersCatOilaVaNikoh,
  'uy-joy-va-kochmas-mulk' => l.lawyersCatUyJoyVaKochmasMulk,
  'qarz-pul-va-undirish' => l.lawyersCatQarzPulVaUndirish,
  'sud-va-nizolar' => l.lawyersCatSudVaNizolar,
  'jinoyat-ishlari' => l.lawyersCatJinoyatIshlari,
  'mamuriy-ishlar' => l.lawyersCatMamuriyIshlar,
  'mehnat-qonunchiligi' => l.lawyersCatMehnatQonunchiligi,
  'biznes-ochish-va-kompaniya' => l.lawyersCatBiznesOchishVaKompaniya,
  'shartnomalar' => l.lawyersCatShartnomalar,
  'soliq-va-bojxona' => l.lawyersCatSoliqVaBojxona,
  'hujjat-va-arizalar' => l.lawyersCatHujjatVaArizalar,
  'davlat-organlari-bilan-nizolar' => l.lawyersCatDavlatOrganlariBilanNizolar,
  'meros' => l.lawyersCatMeros,
  'zarar-va-istemolchi-huquqlari' => l.lawyersCatZararVaIstemolchiHuquqlari,
  'tadbirkorlik-va-biznes-himoyasi' => l.lawyersCatTadbirkorlikVaBiznesHimoyasi,
  'brend-intellektual-mulk-va-internet' => l.lawyersCatBrendIntellektualMulkVaInternet,
  'xorij-viza-va-migratsiya' => l.lawyersCatXorijVizaVaMigratsiya,
  'iqtisod-biznes-va-qardorilika-oid-ishlar' => l.lawyersCatIqtisodBiznesVaQardorilikaOidIshlar,
  'legal-doc-criminal' => l.lawyersCatLegalDocCriminal,
  'legal-doc-administrative' => l.lawyersCatLegalDocAdministrative,
  _ => null,
};

/// Mutaxassislik slug'ining boshlanishi bo'yicha yo'nalish.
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

/// Sotuvchining erkin mutaxassislik slug'i ("labor-disputes") → yo'nalish nomi.
String specLabel(AppLocalizations l, String value) {
  final k = value.trim().toLowerCase();
  final direct = areaName(l, k);
  if (direct != null) return direct;
  for (final (re, area) in _specAreas) {
    if (RegExp(re).hasMatch(k)) {
      final name = areaName(l, area);
      if (name != null) return name;
      break;
    }
  }
  return humanizeSlug(value);
}

/// Backend kategoriya nomlari (asosan o'zbek kirill) → slug. Faqat
/// solishtirish uchun, ko'rsatilmaydi (ko'rsatish — ARB orqali).
const _titlesBySlug = <String, List<String>>{
  'oila-va-nikoh': ['Оила ва никоҳ', 'Oila va nikoh', 'Семья и брак', 'Family and marriage'],
  'uy-joy-va-kochmas-mulk': [
    'Уй-жой ва кўчмас мулк',
    'Uy-joy va ko‘chmas mulk',
    'Жильё и недвижимость',
    'Housing and real estate',
  ],
  'qarz-pul-va-undirish': [
    'Қарз, пул ва ундириш',
    'Qarz, pul va undirish',
    'Долги, деньги и взыскание',
    'Debts, money and recovery',
  ],
  'sud-va-nizolar': ['Суд ва низолар', 'Sud va nizolar', 'Суды и споры', 'Courts and disputes'],
  'jinoyat-ishlari': ['Жиноят ишлари', 'Jinoyat ishlari', 'Уголовные дела', 'Criminal cases'],
  'mamuriy-ishlar': ['Маъмурий ишлар', 'Ma’muriy ishlar', 'Административные дела', 'Administrative cases'],
  'mehnat-qonunchiligi': ['Меҳнат қонунчилиги', 'Mehnat qonunchiligi', 'Трудовое право', 'Employment law'],
  'biznes-ochish-va-kompaniya': [
    'Бизнес очиш ва компания',
    'Biznes ochish va kompaniya',
    'Открытие бизнеса и компании',
    'Starting a business',
  ],
  'shartnomalar': ['Шартномалар', 'Shartnomalar', 'Договоры', 'Contracts'],
  'soliq-va-bojxona': ['Солиқ ва божхона', 'Soliq va bojxona', 'Налоги и таможня', 'Tax and customs'],
  'hujjat-va-arizalar': [
    'Ҳужжат ва аризалар',
    'Hujjat va arizalar',
    'Документы и заявления',
    'Documents and applications',
  ],
  'davlat-organlari-bilan-nizolar': [
    'Давлат органлари билан низолар',
    'Davlat organlari bilan nizolar',
    'Споры с госорганами',
    'Disputes with state bodies',
  ],
  'meros': ['Мерос', 'Meros', 'Наследство', 'Inheritance'],
  'zarar-va-istemolchi-huquqlari': [
    'Зарар ва истеъмолчи ҳуқуқлари',
    'Zarar va iste’molchi huquqlari',
    'Ущерб и права потребителей',
    'Damages and consumer rights',
  ],
  'tadbirkorlik-va-biznes-himoyasi': [
    'Тадбиркорлик ва бизнес ҳимояси',
    'Tadbirkorlik va biznes himoyasi',
    'Защита предпринимателей и бизнеса',
    'Business protection',
  ],
  'brend-intellektual-mulk-va-internet': [
    'Бренд, интеллектуал мулк ва интернет',
    'Brend, intellektual mulk va internet',
    'Бренд, интеллектуальная собственность и интернет',
    'Brands, IP and the internet',
  ],
  'xorij-viza-va-migratsiya': [
    'Хориж, виза ва миграция',
    'Xorij, viza va migratsiya',
    'Зарубежье, визы и миграция',
    'Abroad, visas and migration',
  ],
  'iqtisod-biznes-va-qardorilika-oid-ishlar': [
    'Iqtisod, biznes va qardorilika oid ishlar',
    'Iqtisod, biznes va qarzdorlikka oid ishlar',
    'Экономика, бизнес и задолженность',
    'Economy, business and debt',
  ],
  'legal-doc-criminal': ['Jinoiy', 'Уголовные', 'Criminal'],
  'legal-doc-administrative': ['Ma’muriy', 'Административные', 'Administrative'],
};

String _normTitle(String s) =>
    s.toLowerCase().replaceAll(RegExp("[’'ʻʼ‘`]"), "'").replaceAll(RegExp(r'\s+'), ' ').trim();

final Map<String, String> _slugByTitle = {
  for (final e in _titlesBySlug.entries)
    for (final t in e.value) _normTitle(t): e.key,
};

/// Kategoriya nomi o'quvchi tilida: ma'lum bo'lsa tarjima, aks holda backend nomi.
String categoryName(AppLocalizations l, {String slug = '', String title = ''}) {
  final s = slug.trim().toLowerCase();
  if (s.isNotEmpty && _titlesBySlug.containsKey(s)) return areaName(l, s) ?? title.trim();
  final bySlug = _slugByTitle[_normTitle(title)];
  return bySlug != null ? (areaName(l, bySlug) ?? title.trim()) : title.trim();
}

/// Xizmat kategoriyasi (slug yoki backend nomi) → nom.
String categoryLabel(AppLocalizations l, String value) {
  final k = value.trim().toLowerCase();
  final direct = areaName(l, k);
  if (direct != null) return direct;
  final named = categoryName(l, slug: k, title: value);
  if (named.isNotEmpty && named != value.trim()) return named;
  return RegExp(r'^[a-z0-9_-]+$').hasMatch(k) ? humanizeSlug(value) : value.trim();
}

/// Kategoriya filtri varianti nomi: daraxt yo'li ("A › B") yoki bitta nom.
String categoryOptionLabel(AppLocalizations l, CategoryOption c) {
  if (c.path.isNotEmpty) return c.path.map((t) => categoryName(l, title: t)).join(' › ');
  if (c.title.isEmpty && c.slug.isEmpty) return '';
  final named = categoryName(l, slug: c.slug, title: c.title);
  return named.isNotEmpty ? named : specLabel(l, c.slug);
}

/// Profil teglari: o'quvchi tilida o'qiladigan kategoriya va mutaxassislik
/// nomlari (inglizcha slug ko'rsatilmaydi), 4 tagacha.
List<String> sellerTags(AppLocalizations l, MarketSeller s) {
  final out = <String>{};
  final slugLike = RegExp(r'^[a-z0-9_-]+$');
  for (final c in s.categories) {
    final title = c.title.trim();
    final slug = c.slug.trim().toLowerCase();
    if (title.isNotEmpty && !slugLike.hasMatch(title)) {
      out.add(categoryLabel(l, title));
    } else if (slug.isNotEmpty) {
      final name = areaName(l, slug);
      if (name != null) out.add(name);
    }
  }
  for (final sp in s.specializations) {
    final name = areaName(l, sp.trim().toLowerCase());
    if (name != null) out.add(name);
  }
  return out.take(4).toList();
}

/// Kichik kartalar uchun teglar: kategoriyalar bo'lsa ularning nomlari,
/// bo'lmasa mutaxassisliklar (web `ClientSpecialists`/`ClientHome`).
/// Nomlar o'quvchi tilida (ma'lum kategoriya — tarjima), takrorlarsiz.
List<String> cardTags(AppLocalizations l, MarketSeller s, {int max = 3}) {
  final list = s.categories.isNotEmpty
      ? s.categories.map((c) => c.title.trim().isNotEmpty ? categoryLabel(l, c.title) : (areaName(l, c.slug) ?? ''))
      : s.specializations.map((x) => specLabel(l, x));
  final seen = <String>{};
  return [
    for (final t in list.map((x) => x.trim()))
      if (t.isNotEmpty && seen.add(t.toLowerCase())) t,
  ].take(max).toList();
}

/// Til nomi: kod yoki backend yozgan nom ("O‘zbekcha", "ru") — bitta kodga
/// keltirilib ([languageKeyOf]) tarjima qilinadi; noma'lum til — bosh harf bilan.
String langLabel(AppLocalizations l, String value) {
  final key = languageKeyOf(value);
  return switch (key) {
    'uz' => l.lawyersLangUz,
    'ru' => l.lawyersLangRu,
    'en' => l.lawyersLangEn,
    'kaa' => l.lawyersLangKaa,
    'tr' => l.lawyersLangTr,
    'ar' => l.lawyersLangAr,
    _ => key.isEmpty ? value : key[0].toUpperCase() + key.substring(1),
  };
}

String legalAreaTitle(AppLocalizations l, String key) => switch (key) {
  'labor' => l.lawyersLegalLabor,
  'family' => l.lawyersLegalFamily,
  'property' => l.lawyersLegalProperty,
  'traffic' => l.lawyersLegalTraffic,
  'business' => l.lawyersLegalBusiness,
  'inheritance' => l.lawyersLegalInheritance,
  'criminal' => l.lawyersLegalCriminal,
  'consumer' => l.lawyersLegalConsumer,
  _ => humanizeSlug(key),
};

/// Pasportdagi muddat (kunlar: "10", "3-5") — [deliveryLabel] bilan bir xil
/// shaklda: "10 kun ichida", "3-5 kun ichida". Birligi bilan kelgan matn
/// ("3 kun", "1-2 иш куни") — o'zicha (ilova yozuvida); '' yoki "0" — ''.
/// Web: `ServicePassport.tsx` → `days`.
String passportDays(AppLocalizations l, String raw) {
  final v = raw.trim();
  if (v.isEmpty) return '';
  if (RegExp(r'[^\d\s.,–-]').hasMatch(v)) return serverTextIn(l, v);
  // Butun son — ko'plik shakli bilan ("1 day", "2 дня").
  final n = int.tryParse(v);
  if (n != null) return n > 0 ? l.lawyersDeliveryDays(n) : '';
  return l.lawyersServiceDays(v);
}

/// Pasport qiymati kaliti: katalogda kalit ("online") yoki kirillda ("Онлайн").
String _passportKey(String raw) => raw.trim().toLowerCase();

/// Xizmat formati (onlayn / oflayn / aralash); noma'lumi — katalog matni.
/// Web: `ServicePassport.tsx` → `VALUE_KEYS`.
String passportFormatLabel(AppLocalizations l, String raw) => switch (_passportKey(raw)) {
  '' => '',
  'online' || 'онлайн' => l.lawyersServiceFormatOnline,
  'offline' || 'офлайн' => l.lawyersServiceFormatOffline,
  'hybrid' || 'аралаш' || 'онлайн/офлайн' => l.lawyersServiceFormatHybrid,
  _ => serverTextIn(l, raw.trim()),
};

/// Ijrochi turining kaliti: katalog kodi (Studio `executor_types`: advokat,
/// yurist, yurist_advokat, call_center_lawyer, ai_lawyer,
/// document_constructor, client; pasportdagi `multi`), web qiymati yoki
/// katalogning kirillcha yozuvi. '' — bo'sh, null — noma'lum.
/// Web: `ServicePassport.tsx` → `VALUE_KEYS`, Studio `EXECUTOR_CHOICES`.
String? _executorKey(String raw) => switch (_passportKey(raw)) {
  '' || 'none' || 'null' => '',
  'yurist' || 'lawyer' || 'юрист' => 'lawyer',
  'advokat' || 'advocate' || 'адвокат' => 'advocate',
  'yurist_advokat' ||
  'lawyer_advocate' ||
  'any' ||
  'юрист/адвокат' ||
  'юрист ёки адвокат' ||
  'юрист/advokat' ||
  'yurist/advokat' ||
  'yurist yoki advokat' => 'any',
  'call_center_lawyer' => 'callCenter',
  'ai_lawyer' => 'ai',
  'document_constructor' => 'constructor',
  'client' => 'client',
  'multi' => 'multi',
  _ => null,
};

String _executorName(AppLocalizations l, String key) => switch (key) {
  'lawyer' => l.lawyersServiceExecLawyer,
  'advocate' => l.lawyersServiceExecAdvocate,
  'any' => l.lawyersServiceExecAny,
  'callCenter' => l.lawyersServiceExecCallCenter,
  'ai' => l.lawyersServiceExecAi,
  'constructor' => l.lawyersServiceExecConstructor,
  'client' => l.lawyersServiceExecClient,
  'multi' => l.lawyersServiceExecMulti,
  _ => '',
};

/// Kod ko'rinishidagi qiymat ("multi", "group_lawyer") — odamga ko'rsatilmaydi.
final _executorCode = RegExp(r'^[a-z0-9_\-]+$');

/// Kim bajaradi (yurist, advokat, ...). Noma'lum kod — '' (qator
/// ko'rsatilmaydi, xom kod chiqmasin — GM, 2026-11-23); katalogning odam
/// yozgan noma'lum matni ("Нотариус") — ilova yozuvida.
String passportExecutorLabel(AppLocalizations l, String raw) {
  final key = _executorKey(raw);
  if (key != null) return _executorName(l, key);
  final text = raw.trim();
  return _executorCode.hasMatch(_passportKey(text)) ? '' : serverTextIn(l, text);
}

/// "Ijrochi" qatorining qiymati ('' — qator ko'rsatilmaydi): turlar nomi
/// takrorlarsiz; yurist va advokat birga — "Yurist yoki advokat"; aniq tur
/// bo'lsa "bir nechta" (`multi`) qo'shilmaydi; noma'lum kodlar tashlanadi.
String passportExecutorsLabel(AppLocalizations l, List<String> raw) {
  final keys = <String>[];
  final texts = <String>[];
  for (final r in raw) {
    final key = _executorKey(r);
    if (key == null) {
      final text = passportExecutorLabel(l, r);
      if (text.isNotEmpty && !texts.contains(text)) texts.add(text);
    } else if (key.isNotEmpty && !keys.contains(key)) {
      keys.add(key);
    }
  }
  if (keys.contains('any') || (keys.contains('lawyer') && keys.contains('advocate'))) {
    final at = [
      keys.indexOf('any'),
      keys.indexOf('lawyer'),
      keys.indexOf('advocate'),
    ].where((i) => i >= 0).reduce(math.min);
    keys
      ..removeWhere((k) => k == 'any' || k == 'lawyer' || k == 'advocate')
      ..insert(math.min(at, keys.length), 'any');
  }
  if (keys.length + texts.length > 1) keys.remove('multi');
  return [for (final k in keys) _executorName(l, k), ...texts].join(', ');
}

/// Xizmat bajarilish muddati ('' — ko'rsatilmaydi).
String deliveryLabel(AppLocalizations l, num minutes) {
  if (minutes <= 0) return '';
  if (minutes >= 1440) {
    final days = (minutes / 1440).round();
    return l.lawyersDeliveryDays(days < 1 ? 1 : days);
  }
  final hours = (minutes / 60).round();
  return l.lawyersDeliveryHours(hours < 1 ? 1 : hours);
}

String ratingFactorLabel(AppLocalizations l, String key) => switch (key) {
  'client_reviews' => l.lawyersRatingFactorClientReviews,
  'completion_rate' => l.lawyersRatingFactorCompletion,
  'acceptance_rate' => l.lawyersRatingFactorAcceptance,
  'response_score' => l.lawyersRatingFactorResponse,
  'verified_experience' => l.lawyersRatingFactorExperience,
  'verified_achievements' => l.lawyersRatingFactorAchievements,
  _ => l.lawyersRatingFactorOther,
};

/// Reyting: bitta kasr xonasi, `en` dan boshqa tillarda vergul bilan.
String formatRating(num rating, String lang) {
  final s = rating.toStringAsFixed(1);
  return lang == 'en' ? s : s.replaceAll('.', ',');
}
