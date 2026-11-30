import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_override.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/category_names.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/uz_latin.dart';

void main() {
  group('uzLatin', () {
    test('Uzbek Cyrillic becomes official Latin', () {
      expect(uzLatin('Оила ва никоҳ'), 'Oila va nikoh');
      expect(uzLatin('Уй-жой ва кўчмас мулк'), 'Uy-joy va ko‘chmas mulk');
      expect(uzLatin('Маъмурий ишлар'), 'Ma’muriy ishlar');
      expect(uzLatin('Ғалаба'), 'G‘alaba');
      expect(uzLatin('ЧИНОР'), 'CHINOR');
    });

    test('ye at a word start and after a vowel, e elsewhere', () {
      expect(uzLatin('ер'), 'yer');
      expect(uzLatin('оила ер'), 'oila yer');
      expect(uzLatin('меҳнат'), 'mehnat');
      expect(uzLatin('истеъмол'), 'iste’mol');
    });

    test('Latin or mixed text without Cyrillic stays as is', () {
      expect(uzLatin('Sud va nizolar'), 'Sud va nizolar');
      expect(uzLatin(''), '');
      expect(uzLabel('Мерос', 'uz'), 'Meros');
      expect(uzLabel('Мерос', 'ru'), 'Мерос');
    });
  });

  group('knownCategorySlug', () {
    test('slug first, then the backend title (Cyrillic or Latin)', () {
      expect(knownCategorySlug(slug: 'Meros'), 'meros');
      expect(knownCategorySlug(slug: 'unknown-x', title: 'Оила ва никоҳ'), 'oila-va-nikoh');
      expect(knownCategorySlug(title: '  Уй-жой  ва кўчмас мулк '), 'uy-joy-va-kochmas-mulk');
      expect(knownCategorySlug(title: "Uy-joy va ko'chmas mulk"), 'uy-joy-va-kochmas-mulk');
      expect(knownCategorySlug(title: 'Ma’muriy ishlar'), 'mamuriy-ishlar');
      expect(knownCategorySlug(title: 'iqtisod, biznes va qardorilika oid ishlar'), 'iqtisod-biznes-va-qardorilika-oid-ishlar');
    });

    test('an admin-added category is not known', () {
      expect(knownCategorySlug(slug: 'yangi-toifa', title: 'Янги тоифа'), isNull);
      expect(knownCategorySlug(), isNull);
    });
  });

  group('CategoryOverride', () {
    final policies = {
      'items': {
        'order': {
          'advance_percent': 30,
          'catalog': {
            'categories': {
              'c1': {'hidden': true},
              'c2': {'title': 'Oilaviy nizolar', 'hidden': false},
              'c3': {'title': '', 'hidden': 'yes'},
            },
          },
        },
        'payment': {'currency': 'UZS'},
      },
    };

    test('reads order.catalog.categories from items, sections or a flat body', () {
      final m = CategoryOverride.mapOf(policies);
      expect(m.keys, ['c1', 'c2', 'c3']);
      expect(m['c1']!.hidden, isTrue);
      expect(m['c2']!.title, 'Oilaviy nizolar');
      // Faqat aniq `true` yashiradi.
      expect(m['c3']!.hidden, isFalse);
      expect(CategoryOverride.mapOf({'sections': policies['items']}).length, 3);
      expect(CategoryOverride.mapOf(policies['items']).length, 3);
      expect(CategoryOverride.mapOf(null), isEmpty);
      expect(CategoryOverride.mapOf({'items': []}), isEmpty);
    });

    test('hidden categories leave, an admin title replaces the name', () {
      final cats = ServiceCategory.listOfJson({
        'categories': [
          {'id': 'c1', 'title': 'Жиноят ишлари', 'slug': 'jinoyat-ishlari'},
          {'id': 'c2', 'name': 'Оила ва никоҳ', 'slug': 'oila-va-nikoh'},
          {'id': 'c3', 'title': 'Мерос', 'slug': 'meros'},
          {'title': 'no id'},
        ],
      });
      final out = CategoryOverride.apply(cats, CategoryOverride.mapOf(policies));
      expect(out.map((c) => c.id), ['c2', 'c3']);
      expect(out.first.title, 'Oilaviy nizolar');
      expect(out.first.slug, 'oila-va-nikoh');
      expect(out.last.title, 'Мерос');
      expect(CategoryOverride.apply(cats, const {}).length, 3);
    });
  });
}
