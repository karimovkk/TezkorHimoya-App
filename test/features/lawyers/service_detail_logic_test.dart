import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_node.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_category_key.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_offers.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_info_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_share.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';

import '../profile/fake_api.dart';

ApiClient _noNetwork() => FakeApi((method, path, _) => throw StateError('no network in tests: $method $path'));

MarketSeller _seller(
  String id,
  List<String> serviceIds, {
  bool verified = true,
  String availability = 'online',
  String region = 'tashkent',
}) => MarketSeller.fromJson({
  'user_id': id,
  'lawyer_name': 'Mutaxassis $id',
  'lexgo_verified': verified,
  'region': region,
  'availability': {'status': availability},
  'services': [
    for (final s in serviceIds) {'service_id': s, 'title': 'Xizmat $s'},
  ],
});

/// Profil javobi sharhlari bilan; xizmatlar — `/services` dan.
class _Repo extends LawyersRepository {
  _Repo() : super(_noNetwork());

  static final detail = {
    'user_id': 'u-adv',
    'lawyer_name': 'Test Advokat',
    'lexgo_verified': true,
    'services': [
      {'service_id': 'svc-1', 'title': 'Maslahat'},
    ],
    'reviews': [
      {'id': 'r1', 'rating': 5, 'comment': "Zo'r", 'author_name': 'Ali'},
      {'id': 'r2', 'rating': 0, 'comment': ''},
    ],
  };

  @override
  Future<MarketSellerDetail> seller(String userId) async => MarketSellerDetail.fromJson(detail);

  @override
  Future<List<MarketService>> sellerServices(String userId) async =>
      MarketSellerDetail.fromJson(detail).seller.services;
}

void main() {
  late AppLocalizations l;
  setUpAll(() async => l = await AppLocalizations.delegate.load(const Locale('uz')));

  group('serviceOffers', () {
    test('keeps the list order, each seller once, sellers without the service skipped', () {
      final a = _seller('a', ['s1', 's2']);
      final b = _seller('b', ['s2']);
      final c = _seller('c', ['s1', 's1']);
      final offers = serviceOffers([b, a, c, a], 's1');
      expect([for (final o in offers) o.seller.userId], ['a', 'c']);
      expect(offers.first.offer.id, 's1');
      expect(serviceOffers([a, b], 'nope'), isEmpty);
    });

    test('filtered like the category card: region; the query and the picked service ignored', () {
      final labels = sellerLabels(l);
      final items = [
        _seller('t1', ['s1']),
        _seller('s', ['s1'], region: 'samarkand'),
        _seller('t2', ['s1']),
        _seller('t3', ['s2']),
      ];
      List<String> ids(LawyersFilter f) => [
        for (final o in filteredServiceOffers(
          items: items,
          filter: f,
          labels: labels,
          treeRows: const [],
          serviceId: 's1',
        ))
          o.seller.userId,
      ];
      expect(ids(const LawyersFilter()), ['t1', 's', 't2']);
      expect(ids(const LawyersFilter().copyWith(region: 'tashkent')), ['t1', 't2']);
      // "Mutaxassisni o'zim tanlayman" dan keyin (xizmat tanlangan) va qidiruv — son o'zgarmaydi.
      expect(ids(const LawyersFilter().copyWith(service: 's2', query: 'zzz')), ['t1', 's', 't2']);
    });
  });

  group('serviceCategoryKey', () {
    final cats = ServiceCategory.listFromJson([
      {'id': 'c1', 'slug': 'cat-mehnat-va-ish-haqi-3131530f61', 'title': 'Меҳнат'},
    ]);
    final rows = CategoryRow.flatten(
      CategoryNode.treeFromJson([
        {
          'id': 'c1',
          'slug': 'cat-mehnat-va-ish-haqi-3131530f61',
          'title': 'Меҳнат',
          'children': [
            {'id': 'c1-a', 'slug': 'ishdan-boshatish', 'title': 'Бўшатиш'},
          ],
        },
        {
          'id': 'r2',
          'slug': 'cat-meros-0123456789',
          'title': 'Мерос',
          'children': [
            {'id': 'r2-a', 'slug': 'vasiyat', 'title': 'Васият'},
          ],
        },
      ]),
    );

    test('a visible category by id', () {
      expect(serviceCategoryKey('c1', cats: cats, rows: rows), 'mehnat_va_ish_haqi');
    });

    test('a child: the nearest visible ancestor, else the root slug', () {
      expect(serviceCategoryKey('c1-a', cats: cats, rows: rows), 'mehnat_va_ish_haqi');
      expect(serviceCategoryKey('r2-a', cats: cats, rows: rows), 'meros');
    });

    test('unknown or empty — the general icon', () {
      expect(serviceCategoryKey('zzz', cats: cats, rows: rows), '');
      expect(serviceCategoryKey('', cats: cats, rows: rows), '');
    });
  });

  group('serviceShareUrl', () {
    test('the public specialist page, encoded', () {
      expect(serviceShareUrl(lang: 'ru', sellerUserId: 'u 1'), '${Env.webBase}/ru/lawyers/u%201');
    });

    test('an unknown language falls back to uz', () {
      expect(serviceShareUrl(lang: 'de', sellerUserId: 'u1'), '${Env.webBase}/uz/lawyers/u1');
    });
  });

  group('passport labels', () {
    test('days: a count or a range — like the specialist time ("… ichida"); text with a unit as written', () async {
      expect(passportDays(l, '3'), l.lawyersDeliveryDays(3));
      expect(passportDays(l, '3'), '3 kun ichida');
      expect(passportDays(l, '3-5'), '3-5 kun ichida');
      expect(passportDays(l, '3 kun'), '3 kun');
      // Butun son — ko'plik shakli bilan.
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      expect(passportDays(en, '1'), 'Within 1 day');
      expect(passportDays(en, '3'), 'Within 3 days');
      final ru = await AppLocalizations.delegate.load(const Locale('ru'));
      expect(passportDays(ru, '1'), 'За 1 день');
      expect(passportDays(ru, '3'), 'За 3 дня');
      expect(passportDays(ru, '5'), 'За 5 дней');
      expect(passportDays(l, '00'), '');
      // Katalog kirillda yozgan bo'lsa — ilova yozuvida.
      expect(passportDays(l, '1-2 иш куни'), '1-2 ish kuni');
      expect(passportDays(l, ''), '');
      expect(passportDays(l, '0'), '');
    });

    test('format: keys and Cyrillic catalog values; unknown — as written', () {
      expect(passportFormatLabel(l, 'online'), l.lawyersServiceFormatOnline);
      expect(passportFormatLabel(l, 'Онлайн'), l.lawyersServiceFormatOnline);
      expect(passportFormatLabel(l, 'офлайн'), l.lawyersServiceFormatOffline);
      expect(passportFormatLabel(l, 'Аралаш'), l.lawyersServiceFormatHybrid);
      expect(passportFormatLabel(l, 'онлайн/офлайн'), l.lawyersServiceFormatHybrid);
      expect(passportFormatLabel(l, 'Telefon orqali'), 'Telefon orqali');
      expect(passportFormatLabel(l, ''), '');
    });

    test('executor: web value keys and Cyrillic spellings; unknown text — in the app script', () {
      expect(passportExecutorLabel(l, 'yurist'), l.lawyersServiceExecLawyer);
      expect(passportExecutorLabel(l, 'Адвокат'), l.lawyersServiceExecAdvocate);
      expect(passportExecutorLabel(l, 'yurist_advokat'), l.lawyersServiceExecAny);
      expect(passportExecutorLabel(l, 'Юрист ёки адвокат'), l.lawyersServiceExecAny);
      expect(passportExecutorLabel(l, 'call_center_lawyer'), l.lawyersServiceExecCallCenter);
      expect(passportExecutorLabel(l, 'ai_lawyer'), l.lawyersServiceExecAi);
      expect(passportExecutorLabel(l, 'document_constructor'), l.lawyersServiceExecConstructor);
      expect(passportExecutorLabel(l, 'client'), l.lawyersServiceExecClient);
      expect(passportExecutorLabel(l, 'Нотариус'), 'Notarius');
    });

    // GM (2026-11-23): "Ijrochi: multi" — xom kod ko'rinmasin; noma'lum kod — qator yo'q.
    test('executor: "multi" is a human label; an unknown code is hidden, never shown raw', () {
      expect(passportExecutorLabel(l, 'multi'), l.lawyersServiceExecMulti);
      expect(passportExecutorLabel(l, ' MULTI '), l.lawyersServiceExecMulti);
      expect(passportExecutorLabel(l, 'group_lawyer'), '');
      expect(passportExecutorLabel(l, 'notary'), '');
      expect(passportExecutorLabel(l, 'none'), '');
      expect(passportExecutorsLabel(l, const ['multi']), l.lawyersServiceExecMulti);
      expect(passportExecutorsLabel(l, const ['group_lawyer']), '');
      expect(passportExecutorsLabel(l, const []), '');
    });

    test('executors row: lawyer + advocate read as one, "multi" gives way to concrete types', () {
      expect(passportExecutorsLabel(l, const ['yurist', 'advokat']), l.lawyersServiceExecAny);
      expect(passportExecutorsLabel(l, const ['advokat', 'yurist', 'yurist_advokat']), l.lawyersServiceExecAny);
      expect(passportExecutorsLabel(l, const ['multi', 'advokat']), l.lawyersServiceExecAdvocate);
      expect(passportExecutorsLabel(l, const ['advokat', 'group_lawyer']), l.lawyersServiceExecAdvocate);
      expect(
        passportExecutorsLabel(l, const ['ai_lawyer', 'yurist', 'advokat']),
        '${l.lawyersServiceExecAi}, ${l.lawyersServiceExecAny}',
      );
      expect(
        passportExecutorsLabel(l, const ['yurist', 'ai_lawyer', 'advokat']),
        '${l.lawyersServiceExecAny}, ${l.lawyersServiceExecAi}',
      );
      expect(passportExecutorsLabel(l, const ['Нотариус', 'multi']), 'Notarius');
    });
  });

  test('routes: the service pages (encoded)', () {
    expect(Routes.serviceDetail('svc 1'), '/c/lawyers/service/svc%201');
    expect(Routes.lawyerService('u 1', 's/1'), '/c/lawyers/u%201/services/s%2F1');
  });

  test('a specialist service info carries the profile reviews (no extra request); auto — none', () async {
    final c = ProviderContainer(
      overrides: [lawyersRepositoryProvider.overrideWithValue(_Repo())],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    final sub = c.listen(serviceInfoProvider((lawyerId: 'u-adv', serviceId: 'svc-1')), (_, _) {});
    addTearDown(sub.close);
    final s = await c.read(serviceInfoProvider((lawyerId: 'u-adv', serviceId: 'svc-1')).future);
    expect(s.service?.id, 'svc-1');
    // Ko'rsatilmaydigan (bahosiz va izohsiz) sharh tashlanadi.
    expect([for (final r in s.reviews) r.author], ['Ali']);
    expect(const ServiceInfo(seller: null, service: null).reviews, isEmpty);
  });
}
