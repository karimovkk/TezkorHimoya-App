import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_message_cursor.dart';
import 'package:tezkor_himoya_app/features/support/data/support_api.dart';
import 'package:tezkor_himoya_app/features/support/data/support_repository.dart';

import 'support_fakes.dart';

/// Javobni qo'lda beradigan API (sahifalash shakllarini tekshirish uchun).
class _RawApi extends SupportApi {
  _RawApi(this.answer) : super(offlineApi());

  final Object? Function(String call) answer;
  final calls = <String>[];

  @override
  Future<dynamic> myTickets({int limit = 20, int offset = 0, String? status}) async {
    final c = 'tickets $offset/$limit';
    calls.add(c);
    return answer(c);
  }

  @override
  Future<dynamic> messages(String id, {required String order, required int limit, required int offset}) async {
    final c = 'messages $order $offset/$limit';
    calls.add(c);
    return answer(c);
  }
}

void main() {
  group('tickets page', () {
    test('has_more wins, then total, then a full page', () async {
      final rows = [for (var i = 0; i < 3; i++) ticketJson('t$i')];
      var repo = SupportRepository(_RawApi((_) => {'items': rows, 'has_more': false, 'total': 50}));
      var page = await repo.tickets(limit: 3);
      expect(page.items, hasLength(3));
      expect(page.hasMore, isFalse);

      repo = SupportRepository(_RawApi((_) => {'tickets': rows, 'total': 10, 'offset': 3}));
      page = await repo.tickets(limit: 3, offset: 3);
      expect(page.hasMore, isTrue);
      expect(page.nextOffset, 6);

      // `total` yo'q: sahifa to'lgan bo'lsa — yana bor.
      repo = SupportRepository(_RawApi((_) => rows));
      page = await repo.tickets(limit: 3);
      expect(page.hasMore, isTrue);
      page = await repo.tickets(limit: 5);
      expect(page.hasMore, isFalse);

      // Bo'sh sahifa — tamom, `has_more: true` bo'lsa ham.
      repo = SupportRepository(_RawApi((_) => {'data': [], 'has_more': true}));
      expect((await repo.tickets()).hasMore, isFalse);
    });
  });

  group('messages', () {
    test('desc honoured: newest page is sorted ascending, older pages follow the offset', () async {
      final api = FakeSupportApi()
        ..messageRows['t'] = [
          for (var i = 0; i < 5; i++) messageJson('m$i', 't', 'xabar $i', at: '2026-11-10T09:0$i:00Z'),
        ];
      final repo = SupportRepository(api);
      final latest = await repo.latestMessages('t', limit: 2);
      expect(latest.items.map((m) => m.id), ['m3', 'm4']);
      expect(latest.cursor.order, SupportMessageOrder.desc);
      expect(latest.cursor.hasOlder, isTrue);

      final older = await repo.olderMessages('t', latest.cursor, limit: 2);
      expect(older.items.map((m) => m.id), ['m1', 'm2']);
      final oldest = await repo.olderMessages('t', older.cursor, limit: 2);
      expect(oldest.items.map((m) => m.id), ['m0']);
      expect(oldest.cursor.hasOlder, isFalse);
      expect(api.calls.where((c) => c.startsWith('messages')), [
        'messages t desc 0/2',
        'messages t desc 2/2',
        'messages t desc 4/2',
      ]);
    });

    test('order ignored by the server: the tail window comes from total - limit', () async {
      final api = FakeSupportApi()
        ..ignoreOrder = true
        ..messageRows['t'] = [
          for (var i = 0; i < 5; i++) messageJson('m$i', 't', 'xabar $i', at: '2026-11-10T09:0$i:00Z'),
        ];
      final repo = SupportRepository(api);
      final latest = await repo.latestMessages('t', limit: 2);
      expect(latest.items.map((m) => m.id), ['m3', 'm4']);
      expect(latest.cursor.order, SupportMessageOrder.asc);
      expect(latest.cursor.start, 3);
      expect(latest.cursor.hasOlder, isTrue);

      final older = await repo.olderMessages('t', latest.cursor, limit: 2);
      expect(older.items.map((m) => m.id), ['m1', 'm2']);
      final oldest = await repo.olderMessages('t', older.cursor, limit: 2);
      expect(oldest.items.map((m) => m.id), ['m0']);
      expect(oldest.cursor.hasOlder, isFalse);
      expect(api.calls.where((c) => c.startsWith('messages')), [
        'messages t desc 0/2',
        'messages t asc 3/2',
        'messages t asc 1/2',
        'messages t asc 0/1',
      ]);
    });

    test('roles are derived from the ticket inside the messages answer; empty rows are hidden', () async {
      final api = FakeSupportApi()
        ..ticketInMessages = true
        ..details['t'] = ticketJson('t')
        ..messageRows['t'] = [
          {'id': 'a', 'sender_user_id': 'me', 'content': 'Salom', 'created_at': '2026-11-10T09:00:00Z'},
          {'id': 'b', 'sender_user_id': 'op', 'content': 'Assalomu alaykum', 'created_at': '2026-11-10T09:01:00Z'},
          {'id': 'c', 'sender_user_id': 'op', 'content': ' ', 'created_at': '2026-11-10T09:02:00Z'},
        ];
      final chunk = await SupportRepository(api).latestMessages('t');
      expect(chunk.ticket?.id, 't');
      expect(chunk.items.map((m) => (m.id, m.senderRole)), [('a', 'client'), ('b', 'operator')]);
    });
  });

  group('writes', () {
    test('create sends the web payload and clips the subject', () async {
      final api = FakeSupportApi();
      final t = await SupportRepository(api).create(
        message: '  Karta ishlamayapti  ',
        subject: 's' * 300,
        category: 'payment',
        priority: 'high',
        context: {'role': 'client'},
      );
      expect(t.id, 't-new');
      expect(t.workId, 'SUP-0099');
      final body = api.created.single;
      expect((body['subject'] as String).length, 255);
      expect(body['message'], 'Karta ishlamayapti');
      expect(body['description'], 'Karta ishlamayapti');
      expect(body['category'], 'payment');
      expect(body['priority'], 'high');
      expect(body['source'], 'support_page');
      expect(body['context'], {'role': 'client'});
    });

    test('send unwraps {message: {...}}; reopen returns the ticket', () async {
      final api = FakeSupportApi()
        ..wrapSend = true
        ..details['t'] = ticketJson('t', status: 'closed');
      final repo = SupportRepository(api);
      final m = await repo.send('t', '  Rahmat  ', clientUserId: 'me');
      expect(api.sent.single, ('t', 'Rahmat'));
      expect(m.id, startsWith('m-sent-'));
      expect(m.content, 'Rahmat');
      expect(m.senderRole, 'client');

      final r = await repo.reopen('t', '  hal bo\'lmadi ');
      expect(api.reopened.single, ('t', "hal bo'lmadi"));
      expect(r.status, 'reopened');
    });

    test('meta falls back on error', () async {
      final api = FakeSupportApi()..metaFails = true;
      final meta = await SupportRepository(api).meta();
      expect(meta.loaded, isFalse);
      expect(meta.categories, hasLength(6));
    });

    test('ticket detail errors surface as ApiError', () async {
      expect(() => SupportRepository(FakeSupportApi()).ticket('x'), throwsA(isA<ApiError>()));
    });
  });

  test('only backend files are downloadable with the token', () {
    expect(SupportRepository.apiFilePath('/support/files/1'), '/support/files/1');
    expect(
      SupportRepository.apiFilePath('https://lexgo.api.cognilabs.org/files/1'),
      'https://lexgo.api.cognilabs.org/files/1',
    );
    expect(SupportRepository.apiFilePath('https://evil.example/files/1'), isNull);
    expect(SupportRepository.apiFilePath('http://lexgo.api.cognilabs.org/files/1'), isNull);
    expect(SupportRepository.apiFilePath('//evil.example/x'), isNull);
    expect(SupportRepository.apiFilePath(''), isNull);
    expect(SupportRepository.apiFilePath('files/1'), isNull);
  });
}
