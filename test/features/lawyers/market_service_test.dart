import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';

void main() {
  group('MarketService.fromJson', () {
    test('reads the service fields', () {
      final a = MarketService.fromJson({
        'service_id': 'svc-open',
        'title': "Ajrashish bo'yicha maslahat",
        'category_id': 'c1',
        'category_title': 'Оила ва никоҳ',
        'delivery_minutes': 1440,
        'experience_note': '5 yil',
        'advokat_required': true,
      });
      expect(a.id, 'svc-open');
      expect(a.deliveryMinutes, 1440);
      expect(a.experienceNote, '5 yil');
      expect(a.advokatRequired, isTrue);
      expect(a.categoryTitle, 'Оила ва никоҳ');
    });

    test('cleans the catalogue title', () {
      expect(MarketService.fromJson({'id': 's', 'name': '_  Shartnoma tuzish.docx'}).title, 'Shartnoma tuzish');
    });
  });

  test('MarketCategory.fromJson: title or name', () {
    final c = MarketCategory.fromJson({'id': 'c1', 'name': 'Meros', 'slug': 'meros'});
    expect(c.id, 'c1');
    expect(c.title, 'Meros');
    expect(c.slug, 'meros');
  });

  group('market_json helpers', () {
    test('cleanDocTitle', () {
      expect(cleanDocTitle('  _Ariza namunasi. '), 'Ariza namunasi');
      expect(cleanDocTitle('va h.k.'), 'va h.k.');
      expect(cleanDocTitle('6f1c2d3e-1111-2222-3333-444455556666'), '');
      expect(cleanDocTitle('Cуд мажлиси'), 'Суд мажлиси');
      expect(cleanDocTitle('Xizmat 2.0'), 'Xizmat 2.0');
    });

    test('verifiedAdvocateYears', () {
      expect(verifiedAdvocateYears({'advocate_active_experience_years': null}), isNull);
      expect(verifiedAdvocateYears({'advocate_active_experience_years': ''}), isNull);
      expect(verifiedAdvocateYears({'advocate_active_experience_years': 'x'}), isNull);
      expect(verifiedAdvocateYears({'advocate_active_experience_years': 0}), 0);
    });

    test('stableSorted keeps equal items in order', () {
      final out = stableSorted(['b1', 'a1', 'b2', 'a2'], (x, y) => x[0].compareTo(y[0]));
      expect(out, ['a1', 'a2', 'b1', 'b2']);
    });
  });
}
