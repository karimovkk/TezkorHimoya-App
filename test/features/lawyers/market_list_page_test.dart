import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_list_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_meta.dart';

void main() {
  test('MarketListPage keeps verified sellers with a user id; offset uses raw rows', () {
    final page = MarketListPage.fromJson({
      'items': [
        {'user_id': 'u1', 'name': 'A', 'lexgo_verified': true},
        {'user_id': 'u2', 'name': 'B', 'lexgo_verified': false, 'is_verified': true},
        {
          'user_id': 'u3',
          'name': 'C',
          'verification_badge': {'visible': true},
        },
        {'name': 'D', 'is_verified': true},
        {'user_id': 'u5', 'name': 'E'},
      ],
      'total': 240,
      'sponsored': [
        {'id': 'x'},
      ],
      'banners': [],
    });
    expect(page.items.map((s) => s.userId), ['u1', 'u3']);
    expect(page.rawCount, 5);
    expect(page.total, 240);
    expect(page.meta, isNull);
  });

  test('total falls back to the raw row count', () {
    final page = MarketListPage.fromJson({
      'items': [
        {'user_id': 'u1', 'is_verified': true},
      ],
    });
    expect(page.total, 1);
  });

  test('MarketMeta: lower-cased types, deduped services, categories with id', () {
    final m = MarketMeta.fromJsonOrNull({
      'seller_types': ['Advokat', 'yurist', ''],
      'regions': ['Toshkent shahri', ' '],
      'languages': ['uz', 'ru'],
      'categories': [
        {'id': 'c1', 'title': 'Meros', 'slug': 'meros'},
        {'title': 'IDsiz'},
      ],
      'services': [
        {'id': 's1', 'title': 'Vasiyatnoma.', 'category_id': 'c1'},
        {'id': 's1', 'title': 'Takror'},
        {'title': 'IDsiz'},
      ],
      'sort_options': ['recommended', 'rating'],
    })!;
    expect(m.sellerTypes, ['advokat', 'yurist']);
    expect(m.regions, ['Toshkent shahri']);
    expect(m.languages, ['uz', 'ru']);
    expect(m.categories.map((c) => c.id), ['c1']);
    expect(m.services.length, 1);
    expect(m.services.first.title, 'Vasiyatnoma');
    expect(m.sortOptions, ['recommended', 'rating']);
    expect(MarketMeta.fromJsonOrNull(null), isNull);
    expect(MarketMeta.fromJsonOrNull('x'), isNull);
  });
}
