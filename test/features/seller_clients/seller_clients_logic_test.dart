import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_input.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/conflict_result.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/seller_clients_repository.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_access.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_form_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/conflict_check_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/seller_client_controller.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/seller_clients_controller.dart';

import '../../../test_preview/fakes/seller_clients_fakes.dart';

ProviderContainer _container(ClientsFakeApi api, {SessionController Function()? session}) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      apiClientProvider.overrideWithValue(api),
      sessionProvider.overrideWith(session ?? ClientsSellerSession.new),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

const _input = ClientInput(
  name: 'Yusupov Jasur',
  phone: '+998935550011',
  pinfl: '31203856420019',
  opponents: ['Sharq Invest', 'Karimov Botir'],
  representatives: ['Rahimov Anvar'],
);

void main() {
  group('repository', () {
    test('detail: 404 is "no work with this client" (null), other errors are thrown', () async {
      final api = ClientsFakeApi({
        'GET /lawyers/me/clients/x': (_) => throw ApiError(404, message: 'Not Found'),
        'GET /lawyers/me/clients/y': (_) => throw ApiError(500),
      });
      final repo = _container(api).read(sellerClientsRepositoryProvider);
      expect(await repo.detail('x'), isNull);
      await expectLater(repo.detail('y'), throwsA(isA<ApiError>()));
    });

    test('client id is path-encoded', () async {
      final api = ClientsFakeApi({'GET /lawyers/me/clients/a%2Fb': (_) => clientDetailJson()});
      final d = await _container(api).read(sellerClientsRepositoryProvider).detail('a/b');
      expect(d, isNotNull);
      expect(api.unexpected, isEmpty);
    });

    test('checkAll: results merged in query order; one failure is tolerated, all failing throws', () async {
      var n = 0;
      final api = ClientsFakeApi({
        'POST /conflicts/check': (body) {
          n++;
          final opponent = (body! as Map)['opponent'];
          if (opponent == 'Karimov Botir') throw ApiError(500);
          return conflictJson();
        },
      });
      final repo = _container(api).read(sellerClientsRepositoryProvider);
      final r = await repo.checkAll(_input.conflictQueries);
      expect(n, 2);
      expect(r!.potential, isTrue);
      expect(r.matches, hasLength(2));
      expect(await repo.checkAll(const []), isNull);

      final failing = ClientsFakeApi({'POST /conflicts/check': (_) => throw ApiError.network()});
      await expectLater(
        _container(failing).read(sellerClientsRepositoryProvider).checkAll(_input.conflictQueries),
        throwsA(isA<ApiError>()),
      );
    });
  });

  group('list and detail controllers', () {
    test('refresh keeps the old list on error and rethrows', () async {
      var fail = false;
      final api = ClientsFakeApi({
        'GET /lawyers/me/clients': (_) => fail ? throw ApiError.network() : {'items': previewClientRows()},
      });
      final c = _container(api);
      final sub = c.listen(sellerClientsProvider, (_, _) {});
      addTearDown(sub.close);
      expect(await c.read(sellerClientsProvider.future), hasLength(5));
      fail = true;
      await expectLater(c.read(sellerClientsProvider.notifier).refresh(), throwsA(isA<ApiError>()));
      expect(c.read(sellerClientsProvider).value, hasLength(5));
    });

    test('detail provider: data, 404 → null', () async {
      final api = previewClientsApi();
      final c = _container(api);
      final sub1 = c.listen(sellerClientProvider('c1'), (_, _) {});
      final sub2 = c.listen(sellerClientProvider('zz'), (_, _) {});
      addTearDown(sub1.close);
      addTearDown(sub2.close);
      expect((await c.read(sellerClientProvider('c1').future))!.name, 'Karimova Dilfuza');
      expect(await c.read(sellerClientProvider('zz').future), isNull);
    });
  });

  group('form flow', () {
    test('check → clear → save (body without empty optional fields)', () async {
      final api = previewClientsApi(conflict: clearJson);
      final c = _container(api);
      final sub = c.listen(clientFormProvider, (_, _) {});
      addTearDown(sub.close);
      final outcome = await c.read(clientFormProvider.notifier).submit(_input);
      expect(outcome, isA<ClientSaved>());
      expect(api.calls, ['POST /conflicts/check', 'POST /conflicts/check', 'POST /lawyers/me/clients']);
      expect(api.bodies.first, {
        'phone': '+998935550011',
        'pinfl': '31203856420019',
        'opponent': 'Sharq Invest',
        'representatives': ['Rahimov Anvar'],
      });
      expect(api.bodies[1], {'opponent': 'Karimov Botir', 'representatives': <String>[]});
      expect(api.bodies.last, _input.toJson());
      expect(c.read(clientFormProvider).step, ClientFormStep.saved);
      // Saqlangach takroriy yuborish — e'tiborsiz.
      expect(await c.read(clientFormProvider.notifier).submit(_input), isA<ClientSaveIgnored>());
      expect(api.count('POST /lawyers/me/clients'), 1);
    });

    test('check error → save continues', () async {
      final api = ClientsFakeApi({
        'POST /conflicts/check': (_) => throw ApiError(503),
        'POST /lawyers/me/clients': (_) => {'id': 'm9'},
      });
      final c = _container(api);
      final sub = c.listen(clientFormProvider, (_, _) {});
      addTearDown(sub.close);
      expect(await c.read(clientFormProvider.notifier).submit(_input), isA<ClientSaved>());
      expect(api.count('POST /lawyers/me/clients'), 1);
    });

    test('nothing to check → straight to save', () async {
      final api = previewClientsApi();
      final c = _container(api);
      final sub = c.listen(clientFormProvider, (_, _) {});
      addTearDown(sub.close);
      expect(await c.read(clientFormProvider.notifier).submit(const ClientInput(name: 'Aziz')), isA<ClientSaved>());
      expect(api.calls, ['POST /lawyers/me/clients']);
    });

    test('potential conflict → not saved; force → saved without a new check', () async {
      final api = previewClientsApi();
      final c = _container(api);
      final sub = c.listen(clientFormProvider, (_, _) {});
      addTearDown(sub.close);
      final first = await c.read(clientFormProvider.notifier).submit(_input);
      expect(first, isA<ClientConflictFound>());
      expect((first as ClientConflictFound).result.matches, hasLength(2));
      expect(api.count('POST /lawyers/me/clients'), 0);
      expect(c.read(clientFormProvider).conflict, isNotNull);
      final checks = api.count('POST /conflicts/check');
      expect(await c.read(clientFormProvider.notifier).submit(_input, force: true), isA<ClientSaved>());
      expect(api.count('POST /conflicts/check'), checks);
      expect(api.count('POST /lawyers/me/clients'), 1);
    });

    test('save error is returned and kept; edit clears it', () async {
      final api = ClientsFakeApi({
        'POST /lawyers/me/clients': (_) => throw ApiError(422, fieldErrors: {'name': 'Field required'}),
      });
      final c = _container(api);
      final sub = c.listen(clientFormProvider, (_, _) {});
      addTearDown(sub.close);
      final outcome = await c.read(clientFormProvider.notifier).submit(const ClientInput(name: 'A b'));
      expect(outcome, isA<ClientSaveFailed>());
      expect(c.read(clientFormProvider).error, isA<ApiError>());
      c.read(clientFormProvider.notifier).edited();
      expect(c.read(clientFormProvider).error, isNull);
    });
  });

  group('conflict check controller', () {
    test('empty query sends nothing; result and error states; reset', () async {
      final api = previewClientsApi();
      final c = _container(api);
      final sub = c.listen(conflictCheckProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(conflictCheckProvider.notifier).run(const ConflictQuery());
      expect(api.calls, isEmpty);
      await c.read(conflictCheckProvider.notifier).run(const ConflictQuery(opponent: 'Sharq Invest'));
      expect(c.read(conflictCheckProvider).result!.potential, isTrue);
      c.read(conflictCheckProvider.notifier).reset();
      expect(c.read(conflictCheckProvider).result, isNull);

      final failing = ClientsFakeApi({'POST /conflicts/check': (_) => throw ApiError(500)});
      final c2 = _container(failing);
      final sub2 = c2.listen(conflictCheckProvider, (_, _) {});
      addTearDown(sub2.close);
      await c2.read(conflictCheckProvider.notifier).run(const ConflictQuery(pinfl: '31203856420019'));
      expect(c2.read(conflictCheckProvider).error, isA<ApiError>());
      expect(c2.read(conflictCheckProvider).busy, isFalse);
    });
  });

  group('access', () {
    test('open only for a verified seller; cases follow lawyer_works; chats follow secure_chat', () {
      SessionState s(SessionController Function() f) {
        final c = ProviderContainer(overrides: [sessionProvider.overrideWith(f)]);
        addTearDown(c.dispose);
        return c.read(sessionProvider);
      }

      final ok = s(ClientsSellerSession.new);
      expect(ClientAccess.open(ok), isTrue);
      expect(ClientAccess.cases(ok), isTrue);
      expect(ClientAccess.chats(ok), isTrue);

      final limited = s(() => ClientsSellerSession(limited: true));
      expect(ClientAccess.open(limited), isFalse);
      expect(ClientAccess.chats(limited), isFalse);

      expect(ClientAccess.cases(s(() => ClientsSellerSession(hidden: {PageIds.lawyerWorks}))), isFalse);
      expect(ClientAccess.chats(s(() => ClientsSellerSession(secureChat: false))), isFalse);
    });
  });

  test('ConflictResult.shownLimit is 8 (web)', () => expect(ConflictResult.shownLimit, 8));
}
