import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/client_work_repository.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_checklist.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_detail.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_work_order.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/seller_clients_api.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_folder_targets.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_work_controller.dart';

import '../../../test_preview/fakes/client_card_fakes.dart';
import '../../../test_preview/fakes/seller_clients_fakes.dart';

// Mijoz kartasidagi ish: buyurtmalar (bosqichlar), nazorat ro'yxati va papka
// egalari — sof qoidalar va soxta API bilan.

ProviderContainer _container(ClientsFakeApi api) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [apiClientProvider.overrideWithValue(api), sessionProvider.overrideWith(ClientsSellerSession.new)],
  );
  addTearDown(c.dispose);
  return c;
}

ClientWorkOrder _order(Map<String, dynamic> extra) => ClientWorkOrder.fromJson({'id': 'o', ...extra});

void main() {
  group('order', () {
    test('phases (web marketPhaseOf): awaiting answer, payment, paid, in progress, review, closed', () {
      expect(_order({'status': 'sent_to_seller'}).phase, ClientOrderPhase.pending);
      expect(_order({'status': 'sent_to_seller'}).awaitingSeller, isTrue);
      expect(
        _order({
          'status': 'paid',
          'details': {'assignment_status': 'waiting_seller_acceptance'},
        }).awaitingSeller,
        isTrue,
      );
      expect(_order({'status': 'pending_payment'}).phase, ClientOrderPhase.pending);
      expect(_order({'status': 'pending_payment'}).awaitingSeller, isFalse);
      expect(_order({'status': 'paid', 'payment_status': 'paid'}).phase, ClientOrderPhase.ready);
      expect(_order({'status': 'paid', 'started_at': '2026-11-19T09:00:00Z'}).phase, ClientOrderPhase.inProgress);
      expect(_order({'status': 'in_progress'}).checklistEditable, isTrue);
      expect(_order({'status': 'cancellation_review'}).phase, ClientOrderPhase.review);
      expect(_order({'status': 'cancellation_review'}).checklistEditable, isFalse);
      expect(_order({'status': 'completed'}).phase, ClientOrderPhase.completed);
      expect(_order({'status': 'completed', 'rating': 5}).phase, ClientOrderPhase.rated);
      expect(_order({'status': 'refunded'}).phase, ClientOrderPhase.cancelled);
      expect(_order({'status': 'completed'}).active, isFalse);
      expect(_order({'status': 'in_progress'}).hasChecklist, isTrue);
      expect(_order({'status': 'paid'}).hasChecklist, isFalse);
    });

    test('fields with fallbacks: title, room from chat_url, checklist url from actions', () {
      final o = ClientWorkOrder.fromJson({
        'id': 'o1',
        'work_id': 'MP-1',
        'status': 'IN_PROGRESS',
        'details': {'service_title': 'Maslahat'},
        'payment': {'status': 'paid'},
        'chat_url': 'https://lexgo.api.cognilabs.org/secure-chats/room-7',
        'can_start_chat': true,
        'client': {'id': 'u1'},
        'actions': {
          'checklist': {'url': '/marketplace/orders/o1/checklist'},
        },
        'additional_payment_request': {'status': 'pending'},
      });
      expect(o.status, 'in_progress');
      expect(o.serviceTitle, 'Maslahat');
      expect(o.cleared, isTrue);
      expect(o.roomId, 'room-7');
      expect(o.canChat, isTrue);
      expect(o.clientUserId, 'u1');
      expect(o.checklistUrl, '/marketplace/orders/o1/checklist');
      expect(o.workPaused, isTrue);
      final closed = ClientWorkOrder.fromJson({
        'id': 'o2',
        'can_start_chat': true,
        'contact_unlocked': false,
        'secure_chat_room_id': 'r',
      });
      expect(closed.canChat, isFalse);
      expect(ClientWorkOrder.inBody({'order': cardOrderJson('o9')}, 'o9')?['id'], 'o9');
      expect(
        ClientWorkOrder.inBody({
          'items': [cardOrderJson('a'), cardOrderJson('b')],
        }, 'b')?['id'],
        'b',
      );
      expect(ClientWorkOrder.inBody({'id': 'x'}, 'y'), isNull);
    });

    test('checklist path: only our /marketplace/…/checklist, otherwise the standard one', () {
      expect(clientChecklistPath('o1', ''), '/marketplace/orders/o1/checklist');
      expect(
        clientChecklistPath('o1', 'https://evil.example/marketplace/orders/o1/checklist?x=1'),
        '/marketplace/orders/o1/checklist',
      );
      expect(
        clientChecklistPath('o1', '/api/backend/marketplace/me/orders/o1/checklist'),
        '/marketplace/me/orders/o1/checklist',
      );
      expect(clientChecklistPath('o1', '/marketplace/orders/../admin/checklist'), '/marketplace/orders/o1/checklist');
      expect(clientChecklistPath('o1', '/users/me'), '/marketplace/orders/o1/checklist');
      expect(clientChecklistPath('a/b', ''), '/marketplace/orders/a%2Fb/checklist');
    });
  });

  group('checklist', () {
    test('sorted, grouped by payout stage (unstaged items join the final stage), counts', () {
      final c = ClientChecklist.fromJson({
        'checklist': {
          'order_id': 'o1',
          'items': [
            cardCheckJson('b', 'Second', order: 2),
            cardCheckJson('a', 'First', status: 'done', order: 1),
            cardCheckJson('c', 'Old', order: 3),
            cardCheckJson('d', 'Final', status: 'skipped', required: false, order: 4),
          ],
        },
      });
      expect(c.orderId, 'o1');
      expect(c.items.map((i) => i.id), ['a', 'b', 'c', 'd']);
      expect((c.done, c.total, c.requiredDone, c.requiredTotal), (2, 4, 1, 3));
      final bare = ClientChecklist.fromJson([cardCheckJson('x', 'X')]);
      expect(bare.items.single.id, 'x');
      expect(ClientChecklist.hasList({'id': 'x'}), isFalse);
      expect(ClientChecklist.hasList({'items': <Object>[]}), isTrue);
    });

    test(
      'what one tap may do: plain item toggles; comment item via the sheet; file, evidence or skip — order page',
      () {
        ClientCheckItem item(Map<String, dynamic> j) => ClientCheckItem.fromJson(j);
        expect(item(cardCheckJson('a', 'A')).quickToggle, isTrue);
        expect(item(cardCheckJson('a', 'A', status: 'done')).quickToggle, isTrue);
        expect(item(cardCheckJson('a', 'A', comment: true)).quickToggle, isFalse);
        expect(item(cardCheckJson('a', 'A', comment: true, status: 'done')).quickToggle, isTrue);
        expect(item(cardCheckJson('a', 'A', file: true)).quickToggle, isFalse);
        expect(item(cardCheckJson('a', 'A', status: 'skipped_with_reason')).quickToggle, isFalse);
        expect(
          item(
            cardCheckJson(
              'a',
              'A',
              status: 'done',
              files: [
                {'id': 'f1', 'name': 'x.pdf'},
              ],
            ),
          ).quickToggle,
          isFalse,
          reason: 'unticking would drop the attached evidence',
        );
      },
    );

    test('saving keeps the comment and attached files; images only when they matter', () async {
      final api = ClientsFakeApi({
        'PATCH /marketplace/orders/o1/checklist/i1': (_) => {'id': 'i1'},
      });
      final repo = _container(api).read(clientWorkRepositoryProvider);
      final withFiles = ClientCheckItem.fromJson(
        cardCheckJson(
          'i1',
          'A',
          note: 'Avvalgi izoh',
          files: [
            {'id': 'f1', 'name': 'x.pdf'},
          ],
        ),
      );
      expect(await repo.setStatus('o1', withFiles, ClientCheckStatus.done), isNull, reason: 'item-only answer');
      expect(api.bodies.last, {
        'status': 'done',
        'comment': 'Avvalgi izoh',
        'files': [
          {'id': 'f1', 'name': 'x.pdf'},
        ],
      });
      await repo.setStatus(
        'o1',
        ClientCheckItem.fromJson(cardCheckJson('i1', 'A')),
        ClientCheckStatus.done,
        comment: ' Yozildi ',
      );
      expect(api.bodies.last, {'status': 'done', 'comment': 'Yozildi', 'files': <Object>[]});
    });
  });

  group('repository', () {
    ClientDetail detail() => ClientDetail.fromJson(cardDetailJson());

    test(
      'orders: card rows first (list version when found), other orders of the client after; others dropped',
      () async {
        final api = clientCardApi();
        final orders = await _container(api).read(clientWorkRepositoryProvider).orders(detail());
        expect(orders.map((o) => o.id), ['o1', 'o2', 'o3']);
        expect(orders.first.full, isTrue, reason: 'o1 from the list');
        expect(orders[1].full, isFalse, reason: 'o2 is closed — no detail request');
        expect(orders.where((o) => o.active).map((o) => o.id), ['o1', 'o3']);
        expect(api.calls, ['GET /marketplace/me/orders']);
      },
    );

    test('list fails: active card orders are read one by one; a failed detail keeps the short row', () async {
      final api = ClientsFakeApi({
        'GET /marketplace/me/orders': (_) => throw ApiError(500),
        'GET /marketplace/me/orders/o1': (_) => {'order': cardOrderJson('o1')},
      });
      final orders = await _container(api).read(clientWorkRepositoryProvider).orders(detail());
      expect(orders.map((o) => o.id), ['o1', 'o2']);
      expect(orders.first.full, isTrue);
      expect(orders.first.roomId, 'room1');

      final api2 = ClientsFakeApi({
        'GET /marketplace/me/orders': (_) => throw ApiError.network(),
        'GET /marketplace/me/orders/o1': (_) => throw ApiError(404),
      });
      final short = await _container(api2).read(clientWorkRepositoryProvider).orders(detail());
      expect(short.first.full, isFalse);
      expect(short.first.phase, ClientOrderPhase.inProgress);
    });

    test('checklist: 404/405 and an empty list are "no checklist"; other errors are thrown', () async {
      final api = ClientsFakeApi({
        'GET /marketplace/orders/a/checklist': (_) => throw ApiError(404),
        'GET /marketplace/orders/b/checklist': (_) => {'items': <Object>[]},
        'GET /marketplace/orders/c/checklist': (_) => throw ApiError(500),
      });
      final repo = _container(api).read(clientWorkRepositoryProvider);
      expect(await repo.checklist('a', ''), isNull);
      expect(await repo.checklist('b', ''), isNull);
      await expectLater(repo.checklist('c', ''), throwsA(isA<ApiError>()));
    });

    test('work provider: manual client without orders sends nothing', () async {
      final api = clientCardApi();
      final c = _container(api);
      expect(await c.read(clientWorkProvider('m1').future), isEmpty);
      expect(api.calls.where((x) => x.contains('/marketplace/')), isEmpty);
    });

    test('checklist controller: tick shows at once, server list replaces it; failure puts the item back', () async {
      final api = clientCardApi();
      final c = _container(api);
      const key = (orderId: 'o1', url: '/marketplace/orders/o1/checklist');
      final sub = c.listen(clientChecklistProvider(key), (_, _) {});
      addTearDown(sub.close);
      final list = (await c.read(clientChecklistProvider(key).future))!;
      final i2 = list.items.firstWhere((i) => i.id == 'i2');
      await c.read(clientChecklistProvider(key).notifier).setStatus(i2, ClientCheckStatus.done);
      expect(c.read(clientChecklistProvider(key)).value!.done, 2);

      api.routes['PATCH /marketplace/orders/o1/checklist/i1'] = (_) => throw ApiError(500);
      final i1 = c.read(clientChecklistProvider(key)).value!.items.firstWhere((i) => i.id == 'i1');
      await expectLater(
        c.read(clientChecklistProvider(key).notifier).setStatus(i1, ClientCheckStatus.pending),
        throwsA(isA<ApiError>()),
      );
      final after = c.read(clientChecklistProvider(key)).value!;
      expect(after.items.firstWhere((i) => i.id == 'i1').status, ClientCheckStatus.done);
      expect(after.items.firstWhere((i) => i.id == 'i2').status, ClientCheckStatus.done, reason: 'other items kept');
    });
  });

  group('folders', () {
    test('folder owners: platform client with its user id and lexgo id; manual client without a user id', () {
      final platform = ClientFolderTargets.ofClient(
        SellerClient.fromJson({'id': 'c1', 'name': 'Karimova Dilfuza', 'orders_count': 2, 'lexgo_id': 'TH-1'}),
      );
      expect((platform.id, platform.userId, platform.code), ('c1', 'c1', 'TH-1'));
      final manual = ClientFolderTargets.ofClient(SellerClient.fromJson({'id': 'm1', 'name': 'Y', 'type': 'manual'}));
      expect(manual.userId, '');
      final card = ClientFolderTargets.ofDetail(ClientDetail.fromJson(cardDetailJson()));
      expect(
        (card.id, card.userId, card.code, card.folderName),
        ('c1', 'c1', 'TH-418205', 'Karimova Dilfuza · TH-418205'),
      );
    });
  });
}
