import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_api.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';

import 'doc_requests_fakes.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('dr_api'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('incoming and outgoing lists', () async {
    final api = DrFakeApi({'GET /workspace/document-requests': (_) => []});
    final dr = DocRequestsApi(api);
    await dr.incoming();
    expect(api.queries['GET /workspace/document-requests'], isNull);
    await dr.outgoing();
    expect(api.queries['GET /workspace/document-requests'], {'role': 'requester'});
    expect(api.calls, ['GET /workspace/document-requests', 'GET /workspace/document-requests']);
  });

  test('create: client_user_id and title (whitespace collapsed); message only when non-empty', () async {
    final api = DrFakeApi({
      'POST /workspace/document-requests': (_) => {'id': 'r1'},
    });
    final dr = DocRequestsApi(api);
    await dr.create(clientUserId: 'u-c', title: '  Pasport   nusxasi ', message: '   ');
    expect(api.bodies['POST /workspace/document-requests'], {'client_user_id': 'u-c', 'title': 'Pasport nusxasi'});
    await dr.create(clientUserId: 'u-c', title: 'Sud qarori', message: ' Ikkala tomoni ');
    expect(api.bodies['POST /workspace/document-requests'], {
      'client_user_id': 'u-c',
      'title': 'Sud qarori',
      'message': 'Ikkala tomoni',
    });
  });

  test('fulfil: multipart with exactly one field "file" and the chosen name; id is encoded', () async {
    final file = File('${tmp.path}/scan.pdf')..writeAsBytesSync([0x25, 0x50, 0x44, 0x46, 0x2D]);
    final api = DrFakeApi({
      'UPLOAD /workspace/document-requests/a%2Fb%20c/fulfill': (_) => {'id': 'a/b c'},
    });
    final dr = DocRequestsApi(api);
    await dr.fulfil(
      'a/b c',
      PickedDocFile(path: file.path, name: 'Pasport nusxasi.pdf', size: 5, source: DocPickSource.scan),
    );
    expect(api.uploads, hasLength(1));
    expect(api.uploads.single.fields, isEmpty);
    expect(api.uploads.single.files, {'file': 'Pasport nusxasi.pdf'});
    expect(api.unexpected, isEmpty);
  });

  test('signed url, policies and clients', () async {
    final api = DrFakeApi({
      'POST /workspace/files/f%201/signed-url': (_) => {'relative_url': '/x'},
      'GET /platform/policies': (_) => {},
      'GET /lawyers/me/clients': (_) => {'items': []},
    });
    final dr = DocRequestsApi(api);
    await dr.signedUrl('f 1');
    await dr.policies();
    await dr.clients();
    expect(api.unexpected, isEmpty);
  });

  test('contact guard covers the create route (message), title is a machine key', () {
    expect(
      contactKindsInRequest(
        'POST',
        '/workspace/document-requests',
        body: {'client_user_id': 'u', 'title': 'Pasport', 'message': 'Menga +998 90 123 45 67 ga yozing'},
      ),
      isNotEmpty,
    );
    expect(
      contactKindsInRequest(
        'POST',
        '/workspace/document-requests',
        body: {'client_user_id': 'u', 'title': 'Pasport nusxasi', 'message': 'Ikkala tomoni'},
      ),
      isEmpty,
    );
    expect(chatContacts('t.me/advokat_uz'), isNotEmpty);
  });
}
