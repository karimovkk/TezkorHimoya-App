import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_client.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart';

void main() {
  group('DocRequest.fromJson', () {
    test('web shape (backend.ts WorkspaceDocRequest)', () {
      final r = DocRequest.fromJson({
        'id': 'r1',
        'title': 'Pasport nusxasi',
        'status': 'fulfilled',
        'message': 'Ikkala tomoni',
        'requested_by_name': 'Dilnoza Rahimova',
        'created_at': '2026-11-21T09:05:00Z',
        'file': {
          'file_url': '/workspace/files/f1/download',
          'file_name': 'pasport.pdf',
          'mime_type': 'application/pdf',
          'size': 2048,
        },
      });
      expect(r.id, 'r1');
      expect(r.title, 'Pasport nusxasi');
      expect(r.status, DocRequestStatus.fulfilled);
      expect(r.fulfilled, isTrue);
      expect(r.message, 'Ikkala tomoni');
      expect(r.requestedByName, 'Dilnoza Rahimova');
      expect(r.createdAt, DateTime.utc(2026, 11, 21, 9, 5));
      expect(r.file!.fileUrl, '/workspace/files/f1/download');
      expect(r.file!.fileName, 'pasport.pdf');
      expect(r.file!.mimeType, 'application/pdf');
      expect(r.file!.size, 2048);
      expect(r.file!.scan, DocScanState.none);
    });

    test('fallback keys keep the meaning', () {
      final r = DocRequest.fromJson({
        'request_id': 'r2',
        'title': ' Sud qarori ',
        'requested_by': {'id': 'u-l', 'name': 'Ali Valiyev'},
        'client': {'id': 'u-c', 'name': 'Aziz'},
        'file': {
          'download_url': '/x',
          'name': 'a.jpg',
          'file_id': 'f9',
          'uploaded_at': '2026-11-21T10:00:00Z',
          'scan': {'status': 'pending'},
        },
      });
      expect(r.id, 'r2');
      expect(r.title, 'Sud qarori');
      expect(r.requestedByName, 'Ali Valiyev');
      expect(r.requestedByUserId, 'u-l');
      expect(r.clientUserId, 'u-c');
      expect(r.clientName, 'Aziz');
      expect(r.fulfilledAt, DateTime.utc(2026, 11, 21, 10));
      expect(r.file!.id, 'f9');
      expect(r.file!.downloadUrl, '/x');
      expect(r.file!.scan, DocScanState.pending);
    });

    test('top-level ids win over nested; requester_name and target_user_id fallbacks', () {
      final r = DocRequest.fromJson({
        'id': 'r3',
        'title': 't',
        'requester_name': 'Bek',
        'requester_user_id': 'u-b',
        'target_user_id': 'u-t',
        'fulfilled_at': '2026-11-21T11:00:00Z',
      });
      expect(r.requestedByName, 'Bek');
      expect(r.requestedByUserId, 'u-b');
      expect(r.clientUserId, 'u-t');
      expect(r.fulfilledAt, DateTime.utc(2026, 11, 21, 11));
    });

    test('missing status = requested; unknown status kept raw', () {
      expect(DocRequest.fromJson({'id': 'a', 'title': 't'}).status, DocRequestStatus.requested);
      expect(DocRequest.fromJson({'id': 'a', 'title': 't', 'status': ' Requested '}).pending, isTrue);
      final other = DocRequest.fromJson({'id': 'a', 'title': 't', 'status': 'Cancelled'});
      expect(other.status, DocRequestStatus.other);
      expect(other.rawStatus, 'cancelled');
      expect(other.pending, isFalse);
      expect(other.fulfilled, isFalse);
    });

    test('file is null when it has neither a url nor a name', () {
      expect(DocRequest.fromJson({'id': 'a', 'title': 't', 'file': null}).file, isNull);
      expect(
        DocRequest.fromJson({
          'id': 'a',
          'title': 't',
          'file': {'size': 10},
        }).file,
        isNull,
      );
      expect(DocRequest.fromJson({'id': 'a', 'title': 't', 'file': 'x'}).file, isNull);
      expect(
        DocRequest.fromJson({
          'id': 'a',
          'title': 't',
          'file': {'file_name': 'a.pdf'},
        }).file,
        isNotNull,
      );
    });

    test('scan states', () {
      expect(DocScanState.parse('infected'), DocScanState.blocked);
      expect(DocScanState.parse('BLOCKED'), DocScanState.blocked);
      expect(DocScanState.parse('queued'), DocScanState.pending);
      expect(DocScanState.parse('clean'), DocScanState.clean);
      expect(DocScanState.parse(null), DocScanState.none);
      expect(DocScanState.parse('weird'), DocScanState.none);
    });
  });

  group('lists', () {
    final row = {'id': 'r1', 'title': 't'};
    test('bare array, items, data, requests; rows without id are dropped', () {
      expect(
        DocRequest.listFromBody([
          row,
          {'title': 'no id'},
        ]).map((r) => r.id),
        ['r1'],
      );
      expect(
        DocRequest.listFromBody({
          'items': [row],
        }),
        hasLength(1),
      );
      expect(
        DocRequest.listFromBody({
          'data': [row],
        }),
        hasLength(1),
      );
      expect(
        DocRequest.listFromBody({
          'requests': [row],
        }),
        hasLength(1),
      );
      expect(
        DocRequest.listFromBody({
          'other': [row],
        }),
        isEmpty,
      );
      expect(DocRequest.listFromBody(null), isEmpty);
    });

    test('single item from a response', () {
      expect(DocRequest.itemFromBody({'id': 'r1', 'title': 't'})!.id, 'r1');
      expect(
        DocRequest.itemFromBody({
          'item': {'id': 'r2', 'title': 't'},
        })!.id,
        'r2',
      );
      expect(
        DocRequest.itemFromBody({
          'request': {'id': 'r3', 'status': 'requested'},
        })!.id,
        'r3',
      );
      expect(DocRequest.itemFromBody({'ok': true}), isNull);
      expect(DocRequest.itemFromBody(null), isNull);
    });

    test('clients roster (GET /lawyers/me/clients)', () {
      final list = DocClient.listFromBody({
        'items': [
          {'id': 'u1', 'name': 'Aziz Karimov', 'phone': '+998901234567'},
          {
            'client': {'id': 'u2', 'name': 'Malika'},
          },
          {'name': 'No id'},
        ],
      });
      expect(list.map((c) => c.id), ['u1', 'u2']);
      expect(list.first.phone, '+998901234567');
      expect(list.last.name, 'Malika');
    });
  });

  test('copyWith keeps the rest', () {
    final r = DocRequest.fromJson({'id': 'r1', 'title': 't', 'message': 'm', 'requested_by_name': 'A'});
    final f = r.copyWith(status: DocRequestStatus.fulfilled, clientUserId: 'c');
    expect(f.fulfilled, isTrue);
    expect(f.rawStatus, 'fulfilled');
    expect(f.clientUserId, 'c');
    expect(f.message, 'm');
    expect(f.requestedByName, 'A');
  });
}
