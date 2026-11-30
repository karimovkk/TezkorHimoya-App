import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_data.dart';

Map<String, dynamic> _row(String id, {String status = 'new', String? source, bool? marketDetail, String? settlement}) =>
    {
      'id': id,
      'status': status,
      'source': ?source,
      'payment_status': ?settlement,
      'details': {'marketplace': ?marketDetail},
    };

void main() {
  group('new_orders_count (2026-11-23) — the server count wins over the list', () {
    test('the cabinet count is used while the queue loads; a missing or odd value falls back', () {
      final rows = [
        for (var i = 0; i < 4; i++) {'id': 'o$i', 'status': 'sent_to_seller'},
      ];
      expect(SellerAccess.fromJson({'new_orders_count': 2, 'new_orders': rows}).pendingAnswerCount, 2);
      expect(SellerAccess.fromJson({'new_orders_count': '3'}).newOrdersCount, 3);
      expect(SellerAccess.fromJson({'new_orders_count': -1}).newOrdersCount, 0);
      expect(SellerAccess.fromJson({'new_orders': rows}).newOrdersCount, isNull);
      expect(SellerAccess.fromJson({'new_orders': rows}).pendingAnswerCount, 4);
      expect(SellerAccess.fromJson({'new_orders_count': 'x', 'new_orders': rows}).pendingAnswerCount, 4);
      // Tasdiqlanmagan hisob — 0 (tab qulf).
      expect(SellerAccess.fromJson({'limited_access': true, 'new_orders_count': 5}).pendingAnswerCount, 0);
    });
  });

  group('pendingAnswerCount — "Buyurtmalar" tab badge', () {
    test('counts new orders without marketplace rows not yet sent to the seller', () {
      final a = SellerAccess.fromJson({
        'limited_access': false,
        'new_orders': [
          _row('a'),
          _row('b', source: 'marketplace', settlement: 'paid'),
          _row('c', status: 'pending_payment', source: 'marketplace'),
          _row('d', status: 'PENDING_PAYMENT', marketDetail: true),
          // Rasmiylashtirilmagan, lekin marketplace emas — sanaladi (web qoidasi).
          _row('e', status: 'pending_payment'),
          // Rasmiylashtirish bayrog'i qoidaga qo'shilmaydi (faqat `status`).
          _row('f', source: 'marketplace', settlement: 'pending'),
        ],
      });
      expect(a.pendingAnswerCount, 4);
    });

    test('the list may come under orders|items|data; junk rows are skipped', () {
      for (final key in ['orders', 'items', 'data']) {
        final a = SellerAccess.fromJson({
          'new_orders': {
            key: [_row('a'), 'junk', 7, _row('b')],
          },
        });
        expect(a.pendingAnswerCount, 2, reason: key);
      }
      expect(SellerAccess.fromJson(const {}).pendingAnswerCount, 0);
    });

    test('a limited (unverified) seller has no badge', () {
      final a = SellerAccess.fromJson({
        'limited_access': true,
        'new_orders': [_row('a')],
      });
      expect(a.pendingAnswerCount, 0);
    });

    test('one source with the cabinet list (Live Activity reads CabinetData.newOrders)', () {
      final json = {
        'limited_access': false,
        'new_orders': [
          _row('a'),
          _row('b', status: 'pending_payment', source: 'marketplace'),
          _row('c', status: 'pending_payment', marketDetail: true),
          _row('d', status: 'pending_payment', source: 'other'),
          _row('e', source: 'marketplace', settlement: 'paid'),
        ],
      };
      expect(SellerAccess.fromJson(json).pendingAnswerCount, CabinetData.fromJson(json).newOrders.length);
      expect(SellerAccess.fromJson(json).pendingAnswerCount, 3);
    });

    test('notSentToSeller: source first, details.marketplace as a fallback', () {
      expect(SellerAccess.notSentToSeller(_row('a', status: 'pending_payment', source: 'marketplace')), isTrue);
      expect(SellerAccess.notSentToSeller(_row('a', status: 'pending_payment', marketDetail: true)), isTrue);
      // `source` bor (bo'sh ham) — `details.marketplace` ga qaralmaydi (JS `??`).
      expect(
        SellerAccess.notSentToSeller(_row('a', status: 'pending_payment', source: '', marketDetail: true)),
        isFalse,
      );
      expect(SellerAccess.notSentToSeller(_row('a', source: 'marketplace')), isFalse);
    });
  });
}
