import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/reference_data.dart';

/// Xizmat belgisi — mijozning "Xizmatlar" sahifasidagi kategoriya belgisi
/// (`assets/images/categories/<kalit>.png`, ChatGPT'da "Xizmatlar" uslubida
/// yasalgan bir rangli PNG'lar). Kalit — kategoriya slug'idan (mijozdagi
/// `ServiceCategory.keyOf` qoidasi: `cat-` va oxirgi xesh olib tashlanadi,
/// harf/raqam bo'lmagan belgilar — `_`), slug bo'lmasa — kategoriya nomidan
/// (backend nomi kirillda; slug ham shu nomdan yasalgan). Rasmi yo'q kalit —
/// null (do'kon belgisi chiziladi).
abstract final class ServiceGlyphKeys {
  /// `assets/images/categories/` dagi rasmlar.
  static const known = {
    'avtomobil_va_avariya',
    'bank_kredit_va_sug_urta',
    'biznes_shartnomalari_va_tenderlar',
    'biznes_yoki_tashkilot_ochish_va_yopish',
    'brend_va_intellektual_mulk',
    'davlat_organlari_va_jarimalar',
    'er_uchastkalari',
    'harbiy_xizmat',
    'hujjat_tayyorlash_va_apostil',
    'it_startap_va_onlayn_biznes',
    'jinoyat_ishlari',
    'korxonalar_uchun_doimiy_yuridik_xizmat',
    'lisenziya_ruxsatnoma_va_tekshiruvlar',
    'mehnat_va_ish_haqi',
    'meros',
    'mib_va_majburiy_ijro',
    'oila_nikoh_va_ajrashish',
    'pasport_propiska_va_migrasiya',
    'pensiya_va_nafaqa',
    'qarz_va_pul_undirish',
    'shan_tuhmat_va_shaxsiy_malumotlar',
    'sheriklar_ulush_va_korporativ_masalalar',
    'shoshilinch_yordam_sos',
    'soliq_masalalari',
    'sud_va_nizolarni_hal_qilish',
    'talim_va_talabalar',
    'tashqi_savdo_va_bojxona',
    'tibbiyot_va_bemor_huquqlari',
    'uy_buzilishi_va_kompensasiya',
    'uy_joy_va_kochmas_mulk',
    'xaridor_va_istemolchi_huquqlari',
    'xodimlar_va_kadrlar_ish_beruvchi_uchun',
    'yuridik_maslahat',
  };

  /// Eski toifalar (web `law/lib/categoryNames.ts` slug'lari) → hozirgi belgi.
  static const _aliases = {
    'oila_va_nikoh': 'oila_nikoh_va_ajrashish',
    'qarz_pul_va_undirish': 'qarz_va_pul_undirish',
    'sud_va_nizolar': 'sud_va_nizolarni_hal_qilish',
    'mehnat_qonunchiligi': 'mehnat_va_ish_haqi',
    'biznes_ochish_va_kompaniya': 'biznes_yoki_tashkilot_ochish_va_yopish',
    'soliq_va_bojxona': 'soliq_masalalari',
    'hujjat_va_arizalar': 'hujjat_tayyorlash_va_apostil',
    'davlat_organlari_bilan_nizolar': 'davlat_organlari_va_jarimalar',
    'zarar_va_istemolchi_huquqlari': 'xaridor_va_istemolchi_huquqlari',
    'brend_intellektual_mulk_va_internet': 'brend_va_intellektual_mulk',
    'xorij_viza_va_migratsiya': 'pasport_propiska_va_migrasiya',
    'legal_doc_criminal': 'jinoyat_ishlari',
  };

  static final _prefix = RegExp('^cat-');
  static final _hash = RegExp(r'-[0-9a-f]{10}$');
  static final _separators = RegExp('[^a-z0-9]+');
  static final _edges = RegExp(r'^_+|_+$');

  /// Slug'dan kalit: `cat-bank-kredit-va-sug'urta-fd4e0e04dd` →
  /// `bank_kredit_va_sug_urta`.
  static String ofSlug(String slug) => slug
      .trim()
      .toLowerCase()
      .replaceFirst(_prefix, '')
      .replaceFirst(_hash, '')
      .replaceAll(_separators, '_')
      .replaceAll(_edges, '');

  /// Kirill harflari — slug yasovchidagidek (ў → o, ғ → g', ц → s, ъ/ь tashlanadi).
  static const _cyr = {
    'а': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'ғ': "g'", 'д': 'd', 'е': 'e', 'ё': 'yo', //
    'ж': 'j', 'з': 'z', 'и': 'i', 'й': 'y', 'к': 'k', 'қ': 'q', 'л': 'l', 'м': 'm', //
    'н': 'n', 'о': 'o', 'п': 'p', 'р': 'r', 'с': 's', 'т': 't', 'у': 'u', 'ў': 'o', //
    'ф': 'f', 'х': 'x', 'ҳ': 'h', 'ц': 's', 'ч': 'ch', 'ш': 'sh', 'ъ': '', 'ь': '', //
    'ы': 'i', 'э': 'e', 'ю': 'yu', 'я': 'ya',
  };
  static final _latinO = RegExp("o['ʻʼ‘’`]");
  static final _latinG = RegExp("g['ʻʼ‘’`]");

  /// Kategoriya nomidan kalit: `Банк, кредит ва суғурта` →
  /// `bank_kredit_va_sug_urta`; lotin nomi ham (`Uy-joy va ko'chmas mulk`).
  static String ofTitle(String title) {
    final buf = StringBuffer();
    for (final ch in title.toLowerCase().split('')) {
      buf.write(_cyr[ch] ?? ch);
    }
    final latin = buf.toString().replaceAll(_latinO, 'o').replaceAll(_latinG, "g'");
    return ofSlug(latin);
  }

  /// Rasmi bor kalit (eski toifa nomi — hozirgisiga); yo'q — null.
  static String? knownKey(String key) {
    final k = _aliases[key] ?? key;
    return known.contains(k) ? k : null;
  }

  /// Slug yoki nomdan rasmi bor kalit; topilmasa null.
  static String? of({String slug = '', String title = ''}) {
    if (slug.trim().isNotEmpty) {
      final k = knownKey(ofSlug(slug));
      if (k != null) return k;
    }
    if (title.trim().isNotEmpty) return knownKey(ofTitle(title));
    return null;
  }

  /// Kategoriya daraxti → `kategoriya id → belgi kaliti`. Ichki toifaning
  /// o'z belgisi bo'lmasa — eng yaqin ota toifaniki.
  static Map<String, String> byCategoryId(List<CategoryNode> roots) {
    final out = <String, String>{};
    void walk(CategoryNode node, String? inherited) {
      final own = of(slug: node.slug, title: node.title);
      final key = own ?? inherited;
      if (key != null && node.id.isNotEmpty) out[node.id] = key;
      for (final child in node.children) {
        walk(child, key);
      }
    }

    for (final root in roots) {
      walk(root, null);
    }
    return out;
  }

  /// Xizmatning belgi kaliti: toifa id si daraxtda bo'lsa — o'sha, bo'lmasa
  /// xizmatdagi toifa nomidan; topilmasa null.
  static String? ofService(CatalogService service, Map<String, String> byId) =>
      byId[service.categoryId] ?? of(title: service.categoryTitle);

  /// Belgi rasmi yo'li.
  static String asset(String key) => 'assets/images/categories/$key.png';
}

/// `kategoriya id → belgi kaliti` (`GET /service-categories/tree`, ommaviy).
/// Daraxt o'qilmasa — bo'sh (belgi toifa nomidan yoki do'kon).
final serviceGlyphKeysProvider = Provider.autoDispose<Map<String, String>>((ref) {
  final tree = ref.watch(categoryTreeProvider).value;
  return tree == null ? const {} : ServiceGlyphKeys.byCategoryId(tree);
});
