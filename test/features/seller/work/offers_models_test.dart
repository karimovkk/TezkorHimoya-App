import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/offers_repository.dart';

void main() {
  group('OpenOffer.fromJson', () {
    test('marketplace qatori: savol, muddat, narx va manba', () {
      final o = OpenOffer.fromJson({
        'id': 'ord-1',
        'work_id': 'MP-20261113-AB12',
        'title': 'Shartnoma tekshiruvi.',
        'details': {
          'question': '  _Ijara shartnomasini tekshirib bering',
          'acceptance_deadline_at': '2026-11-13T10:30:00',
          'region': 'Toshkent',
          'marketplace': true,
        },
        'service': {'name': 'Shartnoma ekspertizasi.docx', 'category': 'civil'},
        'status': 'sent_to_seller',
        'payment_status': 'paid',
        'contact_unlocked': 'true',
        'created_at': '2026-11-13T10:00:00Z',
      });
      expect(o.id, 'ord-1');
      expect(o.workId, 'MP-20261113-AB12');
      expect(o.title, 'Ijara shartnomasini tekshirib bering');
      expect(o.serviceName, 'Shartnoma ekspertizasi');
      expect(o.areaKey, 'civil');
      expect(o.region, 'Toshkent');
      expect(o.contactUnlocked, isTrue);
      expect(o.deadlineAt, DateTime.utc(2026, 11, 13, 10, 30));
      expect(o.source, 'marketplace');
      expect(o.isMarketplace, isTrue);
    });

    test('zaxira kalitlari: confirmation_deadline_at, lawyer.name', () {
      final o = OpenOffer.fromJson({
        'id': 7,
        'service_title': 'Maslahat',
        'details': {'title': 'Oilaviy nizo', 'confirmation_deadline_at': 1763030000},
        'lawyer': {'name': 'Aliyev A.'},
        'createdAt': '2026-11-12 09:00:00',
        'source': 'web',
      });
      expect(o.id, '7');
      expect(o.title, 'Oilaviy nizo');
      expect(o.serviceName, 'Maslahat');
      expect(o.lawyerName, 'Aliyev A.');
      expect(o.deadlineAt, isNotNull);
      expect(o.createdAt, DateTime.utc(2026, 11, 12, 9));
      expect(o.isMarketplace, isFalse);
    });
  });

  group('OffersRepository.isOpen', () {
    OpenOffer row(String status, {String source = ''}) =>
        OpenOffer.fromJson({'id': 'x', 'status': status, 'source': source});

    test('olingan va yopilgan holatlar taklif emas', () {
      for (final s in ['accepted', 'in_progress', 'completed', 'cancelled', 'canceled', 'done']) {
        expect(OffersRepository.isOpen(row(s)), isFalse, reason: s);
      }
    });

    test('to\'lanmagan marketplace buyurtmasi tashlanadi', () {
      expect(OffersRepository.isOpen(row('pending_payment', source: 'marketplace')), isFalse);
      expect(OffersRepository.isOpen(row('pending_payment')), isTrue);
      expect(OffersRepository.isOpen(row('sent_to_seller', source: 'marketplace')), isTrue);
      expect(OffersRepository.isOpen(row('new')), isTrue);
    });
  });
}
