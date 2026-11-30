import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';

import 'work_fakes.dart';

/// "Javob kutilmoqda" navbati (2026-11-20): takrorsiz, muddat tartibida,
/// manbasi yozilgan; darvozalar (cheklangan hisob, rol siyosati).
SellerOrder _order(String id, {String? deadline, String status = 'assigned', String? client, num price = 400000}) =>
    SellerOrder.fromJson({
      'id': id,
      'status': status,
      'service_title': 'Mehnat nizosi',
      'price': price,
      'payment_status': 'paid',
      'created_at': '2026-11-20T09:00:00Z',
      'client': {'name': ?client},
      'details': {
        'assignment_status': 'waiting_seller_response',
        'acceptance_deadline_at': ?deadline,
        'client_note': 'Ishdan bo\'shatildim',
        'preferred_channel': 'video',
        'contact_speed_label': '1 soat ichida',
      },
    });

OpenOffer _offer(String id, {String? deadline, String source = '', String question = 'Savol', String payment = ''}) =>
    OpenOffer.fromJson({
      'id': id,
      'status': source == 'marketplace' ? 'sent_to_seller' : 'new',
      'source': source,
      'payment_status': payment,
      'price': 900000,
      'region': 'tashkent',
      'created_at': '2026-11-20T09:00:00Z',
      'service': {'name': 'Shartnoma tuzish'},
      'details': {'question': question},
      'acceptance_deadline_at': ?deadline,
    });

CabinetOrder _cab(String id, {String? deadline, String source = 'marketplace', String payment = 'paid'}) =>
    CabinetOrder.fromJson({
      'id': id,
      'status': 'sent_to_seller',
      'source': source,
      'payment_status': payment,
      'price': 250000,
      'service': {'name': 'Maslahat'},
      'details': {'question': 'Kabinet savoli'},
      'acceptance_deadline_at': ?deadline,
    });

DocPoolItem _doc(String id, {bool claim = true}) => DocPoolItem.fromJson({
  'id': id,
  'status': claim ? 'open_pool' : 'claimed',
  'title': 'Da\'vo arizasi',
  'need': 'Sudga ariza kerak',
  'client': {'name': 'Nodira'},
});

const _t0 = '2026-11-20T10:00:00Z';
const _t1 = '2026-11-20T10:10:00Z';
const _t2 = '2026-11-20T10:20:00Z';

void main() {
  group('buildAnswerQueue', () {
    test('one assignment listed by GET /orders, the seller list and the cabinet is ONE item', () {
      final q = buildAnswerQueue(
        orders: [_order('mo-1', deadline: _t1, client: 'Jasur Toshmatov')],
        offers: [_offer('mo-1', deadline: _t1, source: 'marketplace')],
        cabinet: [_cab('mo-1', deadline: _t1)],
      );
      expect(q, hasLength(1));
      final i = q.single;
      expect(i.source, AnswerSource.assignment);
      expect(i.route, Routes.sellerOrder('mo-1'));
      // Eng to'liq manba (marketplace buyurtmasi) ustun.
      expect(i.title, 'Mehnat nizosi');
      expect(i.question, "Ishdan bo'shatildim");
      expect(i.clientName, 'Jasur Toshmatov');
      expect(i.channel, 'video');
      expect(i.speedLabel, '1 soat ichida');
      expect(i.deadlineAt, DateTime.parse(_t1));
      expect(i.order, isNotNull);
      expect(i.offer, isNotNull);
      expect(i.cabinet, isNotNull);
    });

    test('sorted by the answer deadline; no deadline last, in arrival order', () {
      final q = buildAnswerQueue(
        orders: [
          _order('late', deadline: _t2),
          _order('none-1'),
        ],
        offers: [
          _offer('soon', deadline: _t0),
          _offer('none-2'),
        ],
        cabinet: [_cab('mid', deadline: _t1)],
        docs: [_doc('d1')],
        // Hamma muddat hali oldinda.
        now: DateTime.utc(2026, 11, 20, 9),
      );
      expect(q.map((i) => i.id), ['soon', 'mid', 'late', 'none-1', 'none-2', 'd1']);
    });

    test('sources: offer, assignment (marketplace in any source), document — each with its page', () {
      final q = buildAnswerQueue(
        offers: [_offer('of-1', deadline: _t0, payment: 'PAID')],
        cabinet: [
          _cab('mo-2', deadline: _t1),
          _cab('of-3', deadline: _t2, source: '', payment: ''),
        ],
        docs: [_doc('d1'), _doc('d1'), _doc('d2', claim: false)],
      );
      final by = {for (final i in q) i.id: i};
      expect(by['of-1']!.source, AnswerSource.offer);
      expect(by['of-1']!.route, Routes.sellerOffer('of-1'));
      expect(by['of-1']!.title, 'Shartnoma tuzish');
      expect(by['of-1']!.question, 'Savol');
      expect(by['of-1']!.region, 'tashkent');
      expect(by['mo-2']!.source, AnswerSource.assignment);
      expect(by['mo-2']!.question, 'Kabinet savoli');
      expect(by['of-3']!.source, AnswerSource.offer);
      expect(by['d1']!.source, AnswerSource.document);
      expect(by['d1']!.route, Routes.sellerDocumentsList);
      expect(by['d1']!.question, 'Sudga ariza kerak');
      expect(q.where((i) => i.id == 'd1'), hasLength(1), reason: 'a doc request once');
      expect(by.containsKey('d2'), isFalse, reason: 'already claimed — nothing to take');
    });

    test('marketplace orders that no longer wait for the seller are not in the queue', () {
      final q = buildAnswerQueue(
        orders: [
          SellerOrder.fromJson(const {'id': 'paid', 'status': 'paid', 'payment_status': 'paid'}),
          SellerOrder.fromJson(const {'id': 'work', 'status': 'in_progress', 'payment_status': 'paid'}),
          SellerOrder.fromJson(const {
            'id': 'res',
            'status': 'resolution_required',
            'details': {'assignment_status': 'waiting_seller_response'},
          }),
          _order('wait', deadline: _t0),
        ],
      );
      expect(q.map((i) => i.id), ['wait']);
    });

    test('an order the seller list already shows as accepted is not brought back by a stale feed row', () {
      final accepted = SellerOrder.fromJson(const {'id': 'mo-9', 'status': 'paid', 'payment_status': 'paid'});
      final q = buildAnswerQueue(
        orders: [accepted],
        offers: [_offer('mo-9', deadline: _t0, source: 'marketplace')],
        cabinet: [
          _cab('mo-9', deadline: _t0),
          _cab('mo-10', deadline: _t1),
        ],
      );
      expect(q.map((i) => i.id), ['mo-10']);
    });

    test('answers: taken (409) leaves the queue; the rest stay with their outcome — after the waiting ones', () {
      final now = DateTime.utc(2026, 11, 20, 9, 30);
      final q = buildAnswerQueue(
        offers: [
          _offer('a', deadline: _t0),
          _offer('b', deadline: _t1),
          _offer('c', deadline: _t2),
        ],
        answers: const AnswerState(outcomes: {'a': AnswerOutcome.accepted, 'b': AnswerOutcome.taken}),
        now: now,
      );
      expect(q.map((i) => i.id), ['c', 'a'], reason: 'answered cards go to the end');
      expect(q.last.outcome, AnswerOutcome.accepted);
      expect(q.last.waiting, isFalse);
      expect(const AnswerQueue(items: []).waiting, isEmpty);
      expect(AnswerQueue(items: q, at: now).waiting.map((i) => i.id), ['c']);
      expect(AnswerQueue(items: q, at: now).headline?.id, 'c');
    });

    test('order: answerable first (nearest deadline), then overdue ones still listed, answered last', () {
      final now = DateTime.utc(2026, 11, 20, 10, 5);
      final q = buildAnswerQueue(
        offers: [
          _offer('answered', deadline: _t1),
          _offer('overdue', deadline: _t0),
          _offer('live', deadline: _t2),
          _offer('undated'),
        ],
        answers: AnswerState(
          outcomes: const {'answered': AnswerOutcome.declined},
          answeredAt: {'answered': now.subtract(const Duration(seconds: 5))},
        ),
        now: now,
      );
      expect(q.map((i) => i.id), ['live', 'undated', 'overdue', 'answered']);
      final queue = AnswerQueue(items: q, at: now);
      expect(queue.pending.map((i) => i.id), ['live', 'undated'], reason: 'the count: answerable only');
      expect(queue.headline?.id, 'live', reason: 'the home card never shows a stale one first');
      // Hech biri javob kutmasa — bosh sahifada hozirgina javob berilgani (muddati o'tgani emas).
      final onlyStale = AnswerQueue(items: [q[2], q[3]], at: now);
      expect(onlyStale.headline?.id, 'answered');
    });

    test('an answered card stays only for a short while (answeredGrace), then leaves the queue', () {
      final now = DateTime.utc(2026, 11, 20, 9);
      AnswerState answered(Duration ago) =>
          AnswerState(outcomes: const {'a': AnswerOutcome.accepted}, answeredAt: {'a': now.subtract(ago)});
      final offers = [_offer('a', deadline: _t1), _offer('b', deadline: _t2)];
      expect(
        buildAnswerQueue(offers: offers, answers: answered(const Duration(seconds: 10)), now: now).map((i) => i.id),
        ['b', 'a'],
      );
      expect(buildAnswerQueue(offers: offers, answers: answered(answeredGrace), now: now).map((i) => i.id), ['b']);
    });

    test('a stale answer (given for another deadline) does not hide an order that waits again', () {
      final now = DateTime.utc(2026, 11, 20, 9);
      final answers = AnswerState(
        outcomes: const {'mo-1': AnswerOutcome.taken},
        deadlines: {'mo-1': DateTime.parse(_t0)},
      );
      // O'sha buyurtma yangi muddat bilan yana javob kutyapti.
      final q = buildAnswerQueue(
        orders: [_order('mo-1', deadline: _t2)],
        answers: answers,
        now: now,
      );
      expect(q.single.id, 'mo-1');
      expect(q.single.waiting, isTrue);
      expect(answers.outcomeOf('mo-1', deadline: DateTime.parse(_t2)), isNull);
      expect(answers.outcomeOf('mo-1', deadline: DateTime.parse(_t0)), AnswerOutcome.taken);
      // Avvalgi muddat bilan — natija qo'llanadi (navbatdan chiqadi).
      expect(
        buildAnswerQueue(
          orders: [_order('mo-1', deadline: _t0)],
          answers: answers,
          now: now,
        ),
        isEmpty,
      );
    });
  });

  // 2026-11-21 (MOBILE §8): call-markaz boshqa advokatga o'tkazgan buyurtma
  // darhol chiqadi — kabinetdagi eskirgan qator yoki ro'yxat hali yangilanmagan
  // bo'lsa ham ("Yangi", bosh sahifadagi karta, nishon).
  group('revoked orders', () {
    test('dropped even while the cabinet and GET /orders still list it; others stay', () {
      final now = DateTime.utc(2026, 11, 20, 9);
      final answers = const AnswerState().copyWith(revoked: {'mo-1': now});
      final q = buildAnswerQueue(
        orders: [
          _order('mo-1', deadline: _t1),
          _order('mo-2', deadline: _t2),
        ],
        offers: [_offer('mo-1', deadline: _t1, source: 'marketplace')],
        cabinet: [
          _cab('mo-1', deadline: _t1),
          _cab('cab-9', deadline: _t0),
        ],
        answers: answers,
        now: now,
      );
      expect(q.map((i) => i.id), ['cab-9', 'mo-2']);
      final pending = AnswerQueue(items: q, at: now).pending;
      expect(pending.map((i) => i.id), isNot(contains('mo-1')));
      expect(AnswerQueue(items: q, at: now).headline?.id, 'cab-9');
    });

    test('a mark for another deadline (a new assignment) does not hide it', () {
      final now = DateTime.utc(2026, 11, 20, 9);
      final answers = const AnswerState().copyWith(
        revoked: {'mo-1': now},
        revokedDeadlines: {'mo-1': DateTime.parse(_t0)},
      );
      final q = buildAnswerQueue(
        orders: [_order('mo-1', deadline: _t2)],
        answers: answers,
        now: now,
      );
      expect(q.single.id, 'mo-1');
      expect(
        buildAnswerQueue(
          orders: [_order('mo-1', deadline: _t0)],
          answers: answers,
          now: now,
        ),
        isEmpty,
      );
    });

    test('document requests are not touched by the marks', () {
      final answers = const AnswerState().copyWith(revoked: {'d1': DateTime.utc(2026)});
      expect(buildAnswerQueue(docs: [_doc('d1')], answers: answers).single.id, 'd1');
    });
  });

  group('AnswerItem.ringAt — never a made-up 30 minutes', () {
    final created = DateTime.utc(2026, 11, 20, 10);
    AnswerItem item({DateTime? created, DateTime? deadline}) =>
        AnswerItem(id: 'x', source: AnswerSource.offer, createdAt: created, deadlineAt: deadline);

    test('from the creation time to the deadline', () {
      final i = item(created: created, deadline: created.add(const Duration(minutes: 30)));
      expect(i.ringAt(created), 1);
      expect(i.ringAt(created.add(const Duration(minutes: 24))), closeTo(0.2, 1e-9));
      expect(i.ringAt(created.add(const Duration(minutes: 31))), 0);
      expect(i.overdueAt(created.add(const Duration(minutes: 30))), isTrue);
    });

    // 2026-11-21: javob oynasi backenddan (`seller_response_minutes`).
    test('the backend answer window (seller_response_minutes) when no explicit window is given', () {
      final deadline = created.add(const Duration(minutes: 20));
      final cab = CabinetOrder.fromJson({'id': 'x', 'seller_response_minutes': 40});
      final withCab = AnswerItem(id: 'x', source: AnswerSource.assignment, deadlineAt: deadline, cabinet: cab);
      expect(withCab.responseMinutes, 40);
      expect(withCab.ringAt(created), 0.5);
      final order = SellerOrder.fromJson({
        'id': 'x',
        'details': {'seller_response_minutes': 80},
      });
      final withOrder = AnswerItem(id: 'x', source: AnswerSource.assignment, deadlineAt: deadline, order: order);
      expect(withOrder.ringAt(created), 0.25);
      expect(withCab.ringAt(created, window: const Duration(minutes: 20)), 1, reason: 'aniq oyna ustun');
    });

    test('an explicit window (working-hours deadline) wins; unknown or implausible windows draw no ring', () {
      final deadline = created.add(const Duration(minutes: 20));
      expect(item(deadline: deadline).ringAt(created), isNull);
      expect(item(deadline: deadline).ringAt(created, window: const Duration(minutes: 40)), 0.5);
      expect(item(created: created.subtract(const Duration(hours: 5)), deadline: deadline).ringAt(created), isNull);
      expect(item(created: created).ringAt(created), isNull);
    });
  });

  group('answerQueueProvider — gates', () {
    SessionController Function() session({bool limited = false, List<String> hidden = const []}) =>
        () => _Session(limited: limited, hidden: hidden);

    Future<AnswerQueue> read(ProviderContainer c, AnswerQueueScope scope) async {
      c.listen(answerQueueProvider(scope), (_, _) {});
      for (var i = 0; i < 5; i++) {
        await pumpEventQueue();
      }
      return c.read(answerQueueProvider(scope));
    }

    FakeWorkApi api() => FakeWorkApi({
      'GET /marketplace/me/orders': (_, _) => const {'items': <Object>[], 'count': 0},
      'GET /orders': (_, _) => {
        'orders': [
          {'id': 'of-1', 'status': 'new', 'acceptance_deadline_at': _t1},
        ],
      },
      'GET /call-center/document-requests/open': (_, _) => {
        'items': [
          {'id': 'd1', 'status': 'open_pool', 'title': 'Ariza'},
        ],
      },
    });

    test('limited (unverified): empty, and not a single request', () async {
      final a = api();
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(a, session: session(limited: true)),
      );
      addTearDown(c.dispose);
      final q = await read(c, AnswerQueueScope.inbox);
      expect(q.items, isEmpty);
      expect(a.calls, isEmpty);
    });

    test('duty profile: offers and the cabinet on the home; doc requests only in the inbox', () async {
      final a = api();
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(a, session: session()),
      );
      addTearDown(c.dispose);
      final home = await read(c, AnswerQueueScope.home);
      expect(home.items.map((i) => i.id), ['of-1', 'cab-1']);
      expect(a.calls, isNot(contains('GET /call-center/document-requests/open')));

      final inbox = await read(c, AnswerQueueScope.inbox);
      // Taklif va kabinet muddati o'tgan (sinov sanalari o'tmishda) — javob berish
      // mumkin bo'lgan hujjat so'rovidan keyin turadi.
      expect(inbox.items.map((i) => i.id), ['d1', 'of-1', 'cab-1']);
      expect(inbox.loading, isFalse);
    });

    test('plain advokat: hidden offers and doc pool are never requested; the cabinet assignment stays', () async {
      final a = api();
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(
          a,
          session: session(hidden: const [PageIds.opportunities, PageIds.lawyerDocumentRequests, PageIds.urgentJobs]),
        ),
      );
      addTearDown(c.dispose);
      final q = await read(c, AnswerQueueScope.inbox);
      expect(q.items.map((i) => i.id), ['cab-1']);
      // `GET /orders` — faqat biriktirishlarni topish uchun (bir marta), takliflar so'ralmaydi.
      expect(a.count('GET /orders'), 1);
      expect(a.calls, isNot(contains('GET /call-center/document-requests/open')));
    });
  });

  group('pendingAnswerCountProvider — one number for the badge, the home and "New · N"', () {
    String inMin(int m) => DateTime.now().toUtc().add(Duration(minutes: m)).toIso8601String();

    test('the cabinet count until the queue loads; then answerable items only (overdue ones excluded)', () async {
      final a = FakeWorkApi({
        'GET /marketplace/me/orders': (_, _) => const {'items': <Object>[], 'count': 0},
        'GET /orders': (_, _) => {
          'orders': [
            {'id': 'live-offer', 'status': 'new', 'acceptance_deadline_at': inMin(25)},
            {'id': 'late-offer', 'status': 'new', 'acceptance_deadline_at': inMin(-5)},
          ],
        },
      });
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(a, session: () => _LiveSession(deadline: inMin(15))),
      );
      addTearDown(c.dispose);
      c.listen(pendingAnswerCountProvider, (_, _) {});
      expect(c.read(pendingAnswerCountProvider), 1, reason: 'the cabinet (badge) count while lists load');
      for (var i = 0; i < 5; i++) {
        await pumpEventQueue();
      }
      expect(c.read(pendingAnswerCountProvider), 2, reason: 'cabinet assignment + live offer; the overdue one is out');
      final queue = c.read(answerQueueProvider(AnswerQueueScope.home));
      expect(queue.items.map((i) => i.id), ['cab-1', 'live-offer', 'late-offer']);
      expect(queue.headline?.id, 'cab-1');
    });

    test('a revoked cabinet row is not counted while the lists load, nor after', () async {
      final a = FakeWorkApi({
        'GET /marketplace/me/orders': (_, _) => const {'items': <Object>[], 'count': 0},
        'GET /orders': (_, _) => const {'orders': <Object>[]},
      });
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(a, session: () => _LiveSession(deadline: inMin(15))),
      );
      addTearDown(c.dispose);
      c.listen(pendingAnswerCountProvider, (_, _) {});
      expect(c.read(pendingAnswerCountProvider), 1);
      c.read(answerProvider.notifier).revoke('cab-1');
      expect(c.read(pendingAnswerCountProvider), 0, reason: 'kabinet soni — qaytarib olingani ayrilib');
      for (var i = 0; i < 5; i++) {
        await pumpEventQueue();
      }
      expect(c.read(pendingAnswerCountProvider), 0);
      expect(c.read(answerQueueProvider(AnswerQueueScope.home)).items, isEmpty);
      // Yana shu advokatga biriktirildi — qaytadi.
      c.read(answerProvider.notifier).clearRevoke('cab-1');
      for (var i = 0; i < 3; i++) {
        await pumpEventQueue();
      }
      expect(c.read(pendingAnswerCountProvider), 1);
    });

    test('no cabinet yet (unknown verification): lists are not requested', () async {
      final a = FakeWorkApi({});
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(a, session: () => _LiveSession(deadline: inMin(15), cabinet: false)),
      );
      addTearDown(c.dispose);
      c.listen(pendingAnswerCountProvider, (_, _) {});
      await pumpEventQueue();
      expect(c.read(pendingAnswerCountProvider), 0);
      expect(a.calls, isEmpty);
    });

    test('opportunities hidden by the role policy: a cabinet offer row is not shown (it cannot be opened)', () async {
      final a = FakeWorkApi({
        'GET /marketplace/me/orders': (_, _) => const {'items': <Object>[], 'count': 0},
      });
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: workOverrides(
          a,
          session: () => _LiveSession(deadline: inMin(15), offerRow: true, hidden: const [PageIds.opportunities]),
        ),
      );
      addTearDown(c.dispose);
      c.listen(answerQueueProvider(AnswerQueueScope.home), (_, _) {});
      for (var i = 0; i < 5; i++) {
        await pumpEventQueue();
      }
      expect(c.read(answerQueueProvider(AnswerQueueScope.home)).items.map((i) => i.id), ['cab-1']);
    });
  });
}

/// Tasdiqlangan sotuvchi, kabinetda muddati hali oldinda biriktirish (`cab-1`)
/// va (ixtiyoriy) marketplace bo'lmagan taklif qatori (`cab-offer`).
class _LiveSession extends SessionController {
  _LiveSession({required this.deadline, this.cabinet = true, this.offerRow = false, this.hidden = const []});

  final String deadline;
  final bool cabinet;
  final bool offerRow;
  final List<String> hidden;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u1', 'role': 'advokat', 'account_status': 'active'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_page_ids': hidden})),
    seller: cabinet
        ? SellerAccess.fromJson({
            'limited_access': false,
            'available_actions': {'accept_orders': true},
            'new_orders': [
              {'id': 'cab-1', 'status': 'sent_to_seller', 'source': 'marketplace', 'acceptance_deadline_at': deadline},
              if (offerRow) {'id': 'cab-offer', 'status': 'new', 'acceptance_deadline_at': deadline},
            ],
          })
        : null,
  );
}

/// Tasdiqlangan (yoki cheklangan) sotuvchi: kabinetda bitta javob kutayotgan
/// biriktirish (`cab-1`).
class _Session extends SessionController {
  _Session({required this.limited, required this.hidden});

  final bool limited;
  final List<String> hidden;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u1', 'role': 'yurist', 'account_status': limited ? 'pending' : 'active'}),
    policy: RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_page_ids': hidden})),
    seller: SellerAccess.fromJson({
      'limited_access': limited,
      'available_actions': {'accept_orders': !limited},
      'new_orders': [
        {'id': 'cab-1', 'status': 'sent_to_seller', 'source': 'marketplace', 'acceptance_deadline_at': _t2},
      ],
    }),
  );
}
