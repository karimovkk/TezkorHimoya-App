import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/labelled.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/category_names.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/server_text.dart';

const _cyrl = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
const _latn = Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn');

/// Sotuvchi kabineti (2026-11-18): katalog va toifa nomlari, backend
/// yorliqlari ilova yozuvida; backend kirill varianti bersa — u.
void main() {
  final uz = lookupAppLocalizations(const Locale('uz'));
  final cyrl = lookupAppLocalizations(_cyrl);
  final latn = lookupAppLocalizations(_latn);
  final ru = lookupAppLocalizations(const Locale('ru'));

  group('catalogServiceName', () {
    test('title_uz_cyrl from the backend wins in Cyrillic', () {
      final s = CatalogService.fromJson({
        'id': 's-1',
        'title_uz_latn': 'Ijara shartnomasini tekshirish',
        'title_uz_cyrl': 'Ижара шартномасини текшириш (backend)',
        'title_ru': 'Проверка договора аренды',
      });
      expect(s.titleCyrl, 'Ижара шартномасини текшириш (backend)');
      expect(catalogServiceName(cyrl, s), 'Ижара шартномасини текшириш (backend)');
      expect(catalogServiceName(uz, s), 'Ijara shartnomasini tekshirish');
      expect(catalogServiceName(latn, s), 'Ijara şartnomasini tekşiriş');
      expect(catalogServiceName(ru, s), 'Проверка договора аренды');
    });

    test('a Cyrillic-only catalog title is Latin in uz and converted without a variant', () {
      final s = CatalogService.fromJson({'id': 's-2', 'title': 'ID-карта ёки паспорт олишда муаммони ҳал қилиш'});
      expect(catalogServiceName(uz, s), "ID-karta yoki pasport olishda muammoni hal qilish");
      expect(catalogServiceName(cyrl, s), 'ID-карта ёки паспорт олишда муаммони ҳал қилиш');
      final latin = CatalogService.fromJson({'id': 's-3', 'title_uz_latn': "Mehnat nizolari bo'yicha maslahat"});
      expect(catalogServiceName(cyrl, latin), 'Меҳнат низолари бўйича маслаҳат');
    });
  });

  test('an unknown category keeps its backend name in the app script', () {
    expect(categoryLabel(cyrl, 'uz', title: 'Yangi toifa'), 'Янги тоифа');
    expect(categoryLabel(uz, 'uz', title: 'Янги тоифа'), 'Yangi toifa');
    expect(categoryLabel(ru, 'ru', title: 'Янги тоифа'), 'Янги тоифа');
  });

  test('uzOnlyServerText: Uzbek only, in the script of the tag', () {
    expect(uzOnlyServerText('Profil tekshirilmoqda', 'uz_Cyrl'), 'Профиль текширилмоқда');
    expect(uzOnlyServerText('Profil tekshirilmoqda', 'uz'), 'Profil tekshirilmoqda');
    expect(uzOnlyServerText('Profil tekshirilmoqda', 'ru'), '');
    expect(uzOnlyServerText('seller.limited', 'uz_Cyrl'), '');
  });

  test('achievement labels: the resolver picks the text, the record label first', () {
    final cfg = AchievementConfig.fromJson({
      'process_stages': [
        {
          'value': 'court',
          'label': 'Sud',
          'label_i18n': {'uz_latn': 'Sud bosqichi', 'uz_cyrl': 'Суд босқичи'},
        },
      ],
    });
    String cyrillic(Labelled x) => x.i18n['uz_cyrl'] ?? x.label;
    expect(cfg.labelWith('court', cfg.stages, null, cyrillic), 'Суд босқичи');
    expect(cfg.labelOf('court', cfg.stages, null, 'uz'), 'Sud bosqichi');
    final own = Labelled.of('Tergov', const {'uz_cyrl': 'Тергов'});
    expect(cfg.labelWith('court', cfg.stages, own, cyrillic), 'Тергов');
    expect(cfg.labelWith('', cfg.stages, own, cyrillic), '');
  });
}
