/// Xizmat kategoriyalarining nomlari (web `law/lib/categoryNames.ts`).
///
/// Backend har kategoriyaga bitta (asosan kirillcha o'zbek) nom beradi va
/// tarjimasi yo'q. Ma'lum kategoriyalar nomi slug bo'yicha ARB'dan olinadi;
/// noma'lum (admin keyin qo'shgan) kategoriya backend nomi bilan qoladi —
/// ilova yozuvida (`serverTextIn`: lotin, yangi lotin yoki kirill).
library;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/uz_latin.dart';

/// Ma'lum kategoriyalar slug'lari.
const knownCategorySlugs = {
  'oila-va-nikoh',
  'uy-joy-va-kochmas-mulk',
  'qarz-pul-va-undirish',
  'sud-va-nizolar',
  'jinoyat-ishlari',
  'mamuriy-ishlar',
  'mehnat-qonunchiligi',
  'biznes-ochish-va-kompaniya',
  'shartnomalar',
  'soliq-va-bojxona',
  'hujjat-va-arizalar',
  'davlat-organlari-bilan-nizolar',
  'meros',
  'zarar-va-istemolchi-huquqlari',
  'tadbirkorlik-va-biznes-himoyasi',
  'brend-intellektual-mulk-va-internet',
  'xorij-viza-va-migratsiya',
  'iqtisod-biznes-va-qardorilika-oid-ishlar',
  'legal-doc-criminal',
  'legal-doc-administrative',
};

/// Backend nomlari (ma'lumot qiymati, ekranga chiqmaydi) → slug. Ba'zi
/// ro'yxatlar faqat nomni beradi, shuning uchun kategoriya nomidan ham topiladi.
const _backendTitles = {
  'оила ва никоҳ': 'oila-va-nikoh',
  'уй-жой ва кўчмас мулк': 'uy-joy-va-kochmas-mulk',
  'қарз, пул ва ундириш': 'qarz-pul-va-undirish',
  'суд ва низолар': 'sud-va-nizolar',
  'жиноят ишлари': 'jinoyat-ishlari',
  'маъмурий ишлар': 'mamuriy-ishlar',
  'меҳнат қонунчилиги': 'mehnat-qonunchiligi',
  'бизнес очиш ва компания': 'biznes-ochish-va-kompaniya',
  'шартномалар': 'shartnomalar',
  'солиқ ва божхона': 'soliq-va-bojxona',
  'ҳужжат ва аризалар': 'hujjat-va-arizalar',
  'давлат органлари билан низолар': 'davlat-organlari-bilan-nizolar',
  'мерос': 'meros',
  'зарар ва истеъмолчи ҳуқуқлари': 'zarar-va-istemolchi-huquqlari',
  'тадбиркорлик ва бизнес ҳимояси': 'tadbirkorlik-va-biznes-himoyasi',
  'бренд, интеллектуал мулк ва интернет': 'brend-intellektual-mulk-va-internet',
  'хориж, виза ва миграция': 'xorij-viza-va-migratsiya',
  'iqtisod, biznes va qardorilika oid ishlar': 'iqtisod-biznes-va-qardorilika-oid-ishlar',
};

final _apostrophes = RegExp('[’\'ʻʼ‘`]');
final _spaces = RegExp(r'\s+');

String _norm(String s) => s.toLowerCase().replaceAll(_apostrophes, "'").replaceAll(_spaces, ' ').trim();

/// Kirillcha nomlar va ularning lotin yozuvi (`Oila va nikoh`) → slug.
final Map<String, String> _byTitle = {
  for (final e in _backendTitles.entries) ...{_norm(e.key): e.value, _norm(uzLatin(e.key)): e.value},
};

/// Ma'lum kategoriya slug'i: avval slug, keyin backend nomi bo'yicha; topilmasa null.
String? knownCategorySlug({String slug = '', String title = ''}) {
  final s = slug.trim().toLowerCase();
  if (knownCategorySlugs.contains(s)) return s;
  final t = _norm(title);
  return t.isEmpty ? null : _byTitle[t];
}

/// Katalog xizmati nomi ilova tili va yozuvida: kirill interfeysda backend
/// `title_uz_cyrl` bersa — u, aks holda joriy til nomi ([CatalogService.nameFor])
/// ilova yozuviga o'girilgan ([serverTextFor]).
String catalogServiceName(AppLocalizations l, CatalogService s) {
  final locale = localeOfName(l.localeName);
  if (uzScriptOf(locale) == UzScript.cyrillic && s.titleCyrl.isNotEmpty) return s.titleCyrl;
  return serverTextFor(locale, s.nameFor(locale.languageCode));
}

/// Kategoriyaning foydalanuvchiga ko'rsatiladigan nomi.
String categoryLabel(AppLocalizations l, String lang, {String slug = '', String title = ''}) {
  final known = knownCategorySlug(slug: slug, title: title);
  final name = known == null ? null : _knownName(l, known);
  return name ?? serverTextIn(l, title.trim());
}

String? _knownName(AppLocalizations l, String slug) => switch (slug) {
  'oila-va-nikoh' => l.sellerCabinetCatFamily,
  'uy-joy-va-kochmas-mulk' => l.sellerCabinetCatHousing,
  'qarz-pul-va-undirish' => l.sellerCabinetCatDebt,
  'sud-va-nizolar' => l.sellerCabinetCatCourts,
  'jinoyat-ishlari' => l.sellerCabinetCatCriminal,
  'mamuriy-ishlar' => l.sellerCabinetCatAdministrative,
  'mehnat-qonunchiligi' => l.sellerCabinetCatLabour,
  'biznes-ochish-va-kompaniya' => l.sellerCabinetCatBusinessStart,
  'shartnomalar' => l.sellerCabinetCatContracts,
  'soliq-va-bojxona' => l.sellerCabinetCatTax,
  'hujjat-va-arizalar' => l.sellerCabinetCatPapers,
  'davlat-organlari-bilan-nizolar' => l.sellerCabinetCatStateDisputes,
  'meros' => l.sellerCabinetCatInheritance,
  'zarar-va-istemolchi-huquqlari' => l.sellerCabinetCatConsumer,
  'tadbirkorlik-va-biznes-himoyasi' => l.sellerCabinetCatBusinessProtection,
  'brend-intellektual-mulk-va-internet' => l.sellerCabinetCatIntellectual,
  'xorij-viza-va-migratsiya' => l.sellerCabinetCatMigration,
  'iqtisod-biznes-va-qardorilika-oid-ishlar' => l.sellerCabinetCatEconomy,
  'legal-doc-criminal' => l.sellerCabinetCatDocCriminal,
  'legal-doc-administrative' => l.sellerCabinetCatDocAdministrative,
  _ => null,
};
