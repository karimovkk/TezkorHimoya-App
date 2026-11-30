import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_live.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_target.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_signal.dart';

final _l = lookupAppLocalizations(const Locale('uz'));
final _deadline = DateTime.utc(2026, 11, 15, 10, 30);

/// Kabinetdagi `new_orders[]` qatori (javob muddati 10:30).
CabinetOrder _order(Map<String, dynamic> j) =>
    CabinetOrder.fromJson({'id': 'o-1', 'acceptance_deadline_at': '2026-11-15T10:30:00Z', ...j});

DeadlineTarget _target(Map<String, dynamic> j) => DeadlineTarget.fromCabinet(_order(j));

void main() {
  test('sarlavha: tur, buyurtma, nomlar, muddat o\'tgandagi matn, sahifa va "Javob berish"', () {
    final h = DeadlineLive.header(_l, _order({'source': 'marketplace'}));
    expect(h.kind, LiveKind.deadline);
    expect(h.refId, 'o-1');
    expect(h.appName, 'Tezkor Himoya');
    expect(h.headline, 'Javob muddati');
    expect(h.staleText, 'Javob muddati tugadi');
    expect(h.steps, isEmpty);
    // Marketplace — buyurtma sahifasi (biriktirish kartasi), `GET /orders` taklifi — taklif sahifasi.
    expect(h.route, Routes.sellerOrder('o-1'));
    expect(
      DeadlineLive.header(
        _l,
        _order({
          'details': {'marketplace': true},
        }),
      ).route,
      Routes.sellerOrder('o-1'),
    );
    expect(DeadlineLive.header(_l, _order({})).route, Routes.sellerOffer('o-1'));
    expect(DeadlineLive.route(_order({})), Routes.sellerOffer('o-1'));
    // Tugma — o'sha sahifa (ruxsat etilgan Live Activity manzili).
    expect(h.actions.single.label, 'Javob berish');
    expect(h.actions.single.route, Routes.sellerOrder('o-1'));
    expect(h.actions.single.allowed, isTrue);
  });

  test('kutilmoqda: halqa yaratilgan vaqtdan muddatgacha, "qoldi", "+N buyurtma"', () {
    final t = _target({
      'created_at': '2026-11-15T10:05:00Z',
      'details': {'question': "Ijara shartnomasi bo'yicha savol"},
      'service': {'name': 'Konsultatsiya'},
    });
    final c = DeadlineLive.waiting(_l, t);
    expect(c.phase, DeadlineLivePhase.waiting);
    expect(c.title, 'Buyurtmaga javob bering');
    // Mijoz savoli ekran qulfida ko'rinmaydi — faqat xizmat nomi.
    expect(c.subtitle, 'Konsultatsiya');
    expect(c.startedAt, DateTime.utc(2026, 11, 15, 10, 5));
    expect(c.endsAt, _deadline);
    expect(c.timerLabel, 'qoldi');
    expect(c.step, -1);
    expect(c.count, 0);
    expect(c.countLabel, isEmpty);

    final more = DeadlineLive.waiting(_l, t, count: 2);
    expect(more.count, 2);
    expect(more.countLabel, '+2 buyurtma');
    expect(DeadlineLive.waiting(_l, t, count: -1).count, 0);
  });

  test('halqa boshi: server oynasi (seller_response_minutes), bo\'lmasa zaxira — muddat − 30 daqiqa', () {
    // Server oynasi ma'lum — muddat − oyna (yaratilgan vaqt e'tiborga olinmaydi).
    final windowed = _order({
      'created_at': '2026-11-15T10:05:00Z',
      'details': {'seller_response_minutes': 45},
    });
    expect(windowed.responseMinutes, 45);
    expect(DeadlineLive.waiting(_l, DeadlineTarget.fromCabinet(windowed)).startedAt, DateTime.utc(2026, 11, 15, 9, 45));
    expect(_order({'seller_response_minutes': '15'}).responseMinutes, 15);
    expect(_order({'seller_response_minutes': 0}).responseMinutes, isNull);
    expect(_order({'seller_response_minutes': 5000}).responseMinutes, isNull);

    final fallback = DateTime.utc(2026, 11, 15, 10);
    // Yaratilgan vaqt yo'q.
    expect(DeadlineLive.waiting(_l, _target({})).startedAt, fallback);
    // Muddatdan keyin yoki aynan muddatda (noto'g'ri ma'lumot).
    expect(DeadlineLive.waiting(_l, _target({'created_at': '2026-11-15T10:31:00Z'})).startedAt, fallback);
    expect(DeadlineLive.waiting(_l, _target({'created_at': '2026-11-15T10:30:00Z'})).startedAt, fallback);
    // Oynadan ancha oldin (qayta biriktirilgan / ish vaqtidan tashqari kelgan).
    expect(DeadlineLive.waiting(_l, _target({'created_at': '2026-11-14T22:00:00Z'})).startedAt, fallback);
    // Muddat yo'q — halqa ham yo'q.
    final none = DeadlineLive.waiting(_l, DeadlineTarget.fromCabinet(CabinetOrder.fromJson(const {'id': 'x'})));
    expect(none.startedAt, isNull);
    expect(none.endsAt, isNull);
  });

  test('ikkinchi qator: faqat xizmat nomi (mijoz savoli hech qachon), ilova yozuvida', () {
    final t = _target({'service_name': "Oilaviy nizolar bo'yicha konsultatsiya"});
    expect(DeadlineLive.waiting(_l, t).subtitle, "Oilaviy nizolar bo'yicha konsultatsiya");
    expect(DeadlineLive.subtitle(_l, ''), isEmpty);
    // Savol bor, xizmat nomi yo'q — ikkinchi qator bo'sh qoladi.
    expect(
      DeadlineLive.waiting(
        _l,
        _target({
          'details': {'question': 'Ajrashish masalasi'},
        }),
      ).subtitle,
      isEmpty,
    );
    // Kirill yozuvida — o'girilgan (serverTextIn).
    final cyr = lookupAppLocalizations(const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'));
    expect(DeadlineLive.subtitle(cyr, 'Konsultatsiya'), 'Консультация');
  });

  test('ikkinchi qator: bitta qator, kontaktlar yashirilgan, qisqartirilgan', () {
    final s = DeadlineLive.subtitle(_l, "Salom!\nMenga   qo'ng'iroq qiling: +998 90 123 45 67");
    expect(s, startsWith("Salom! Menga qo'ng'iroq qiling: "));
    expect(s, isNot(contains('\n')));
    expect(s, isNot(contains('45 67')));
    expect(s, contains('•••'));

    final long = DeadlineLive.subtitle(_l, 'Mehnat shartnomasi ' * 20);
    expect(long.runes.length, lessThanOrEqualTo(DeadlineLive.subtitleMax));
    expect(long, endsWith('…'));
  });

  test('yakunlar: sababi sarlavhada, native bosqichi va qancha turishi', () {
    final t = _target({'service_name': 'Konsultatsiya', 'created_at': '2026-11-15T10:05:00Z'});
    final expected = {
      DeadlineEnd.accepted: (DeadlineLivePhase.accepted, 'Buyurtma qabul qilindi'),
      DeadlineEnd.declined: (DeadlineLivePhase.declined, 'Buyurtma rad etildi'),
      DeadlineEnd.taken: (DeadlineLivePhase.taken, 'Buyurtmani boshqa mutaxassis oldi'),
      DeadlineEnd.expired: (DeadlineLivePhase.expired, 'Javob muddati tugadi'),
      DeadlineEnd.reassigned: (DeadlineLivePhase.reassigned, "Buyurtma boshqa mutaxassisga o'tdi"),
      DeadlineEnd.cancelled: (DeadlineLivePhase.answered, 'Buyurtma bekor qilindi'),
      DeadlineEnd.closed: (DeadlineLivePhase.answered, 'Endi javob kerak emas'),
    };
    expect(expected.keys, unorderedEquals(DeadlineEnd.values));
    for (final MapEntry(key: end, value: (phase, title)) in expected.entries) {
      final c = DeadlineLive.ended(_l, t, end);
      expect(c.phase, phase, reason: end.name);
      expect(c.title, title, reason: end.name);
      expect(c.subtitle, 'Konsultatsiya', reason: end.name);
      expect(c.endsAt, isNull, reason: end.name);
      expect(c.startedAt, isNull, reason: end.name);
      expect(
        DeadlineLive.endsFor(end),
        end == DeadlineEnd.expired ? DeadlineLive.expiredFor : DeadlineLive.answeredFor,
        reason: end.name,
      );
    }
    expect(DeadlineLive.answeredFor, lessThanOrEqualTo(const Duration(minutes: 1)));
  });

  test('alertlar: yangi buyurtma va "Javob uchun N daqiqa qoldi"', () {
    final t = _target({'service_name': 'Konsultatsiya'});
    expect(DeadlineLive.arrived(_l, t).title, 'Sizga yangi buyurtma keldi');
    expect(DeadlineLive.arrived(_l, t).body, 'Konsultatsiya');
    expect(DeadlineLive.soon(_l, t, 5).title, 'Javob uchun 5 daqiqa qoldi');
    final ru = lookupAppLocalizations(const Locale('ru'));
    expect(DeadlineLive.soon(ru, t, 5).title, 'На ответ осталось 5 минут');
    expect(DeadlineLive.soon(ru, t, 1).title, 'На ответ осталась 1 минута');
  });

  test('manbalar: navbat yozuvi (xizmat nomi — savol emas) va socket payload\'i', () {
    final item = AnswerItem(
      id: 'of-1',
      source: AnswerSource.offer,
      title: 'Mijozning savoli',
      deadlineAt: _deadline,
      cabinet: _order({
        'id': 'of-1',
        'title': 'Mijozning savoli',
        'service': {'name': 'Ijara'},
      }),
    );
    final fromItem = DeadlineTarget.fromItem(item);
    expect(fromItem.route, Routes.sellerOffer('of-1'));
    expect(fromItem.serviceName, 'Ijara');

    final sig = NewOrderSignal.of({
      'event': 'marketplace.assignment_received',
      'order_id': 'mp-1',
      'service_title': 'Ajrashish',
      'acceptance_deadline_at': '2026-11-15T10:30:00Z',
      'seller_response_minutes': 20,
    })!;
    final fromSignal = DeadlineTarget.fromSignal(sig);
    expect(fromSignal.route, Routes.sellerOrder('mp-1'));
    expect(fromSignal.deadlineAt, _deadline);
    expect(fromSignal.responseMinutes, 20);
    // Ro'yxatdagi yozuvda bo'sh maydon — payload'dan.
    final merged = DeadlineTarget(
      id: 'mp-1',
      route: Routes.sellerOrder('mp-1'),
      deadlineAt: _deadline,
    ).mergedWith(fromSignal);
    expect(merged.serviceName, 'Ajrashish');
    expect(merged.responseMinutes, 20);
  });

  // 2026-11-21 (MOBILE §8): oyna — kabinet qatoridan, bo'lmasa buyurtmaning o'zidan.
  test('navbat yozuvi: javob oynasi kabinetdan, bo\'lmasa buyurtmadan (details.seller_response_minutes)', () {
    final order = SellerOrder.fromJson({
      'id': 'mp-2',
      'status': 'assigned',
      'service_title': 'Meros',
      'details': {
        'assignment_status': 'waiting_seller_response',
        'acceptance_deadline_at': '2026-11-15T10:30:00Z',
        'seller_response_minutes': 50,
      },
    });
    final onlyOrder = DeadlineTarget.fromItem(
      AnswerItem(id: 'mp-2', source: AnswerSource.assignment, deadlineAt: _deadline, order: order),
    );
    expect(onlyOrder.responseMinutes, 50);
    final content = DeadlineLive.waiting(_l, onlyOrder);
    expect(content.startedAt, _deadline.subtract(const Duration(minutes: 50)));
    final both = DeadlineTarget.fromItem(
      AnswerItem(
        id: 'mp-2',
        source: AnswerSource.assignment,
        deadlineAt: _deadline,
        order: order,
        cabinet: _order({'id': 'mp-2', 'seller_response_minutes': 35}),
      ),
    );
    expect(both.responseMinutes, 35, reason: 'kabinet qatori avval');
  });

  test('qaytarib olindi: hodisa va bildirishnoma, sabab va vaqt; service_chat_opened — qabul', () {
    final direct = NewOrderSignal.of({
      'event': 'marketplace.assignment_revoked',
      'order_id': 'mp-1',
      'reason': 'reassigned',
      'revoked_at': '2026-11-15T10:12:00Z',
    })!;
    expect((direct.event, direct.cause), (NewOrderEvent.settled, NewOrderCause.reassigned));
    expect(direct.revoked, isTrue);
    expect(direct.reason, 'reassigned');
    expect(direct.revokedAt, DateTime.utc(2026, 11, 15, 10, 12));
    expect(DeadlineLive.endTitle(_l, DeadlineEnd.reassigned), "Buyurtma boshqa mutaxassisga o'tdi");
    final opened = NewOrderSignal.of({'event': 'marketplace.service_chat_opened', 'order_id': 'mp-1'})!;
    expect((opened.event, opened.cause, opened.revoked), (NewOrderEvent.settled, NewOrderCause.accepted, false));
  });

  test('matnlar hamma tilda', () {
    for (final code in const ['uz', 'ru', 'en']) {
      final l = lookupAppLocalizations(Locale(code));
      for (final s in [
        l.sellerWorkLiveHeadline,
        l.sellerWorkLiveTitle,
        l.sellerWorkLiveLeft,
        l.sellerWorkLiveExpired,
        l.newOrderLiveAccepted,
        l.newOrderLiveDeclined,
        l.newOrderLiveTaken,
        l.newOrderLiveReassigned,
        l.newOrderLiveCancelled,
        l.newOrderLiveClosed,
        l.newOrderLiveAnswer,
        l.newOrderLiveMore(3),
        l.newOrderRevokedText,
      ]) {
        expect(s.trim(), isNotEmpty, reason: code);
      }
    }
    expect(lookupAppLocalizations(const Locale('ru')).sellerWorkLiveTitle, 'Ответьте на заказ');
  });
}
