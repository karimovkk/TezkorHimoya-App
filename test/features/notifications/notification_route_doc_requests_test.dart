import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_route.dart';

// "Mijozdan hujjat so'rash" bildirishnomalari (2026-11-21): hodisa nomi
// backenddan hali kelmagan — keng qoidalar, lekin hujjat shablonlari oqimi
// (`document_request_*`) avvalgidek o'z sahifasiga.

NotificationItem _item(String event, Map<String, dynamic> data) => NotificationItem.fromJson({
  'id': 'n',
  'kind': 'in_app',
  'title': 'Advokat sizdan hujjat so\'radi',
  'data': {'event': event, ...data},
});

const _open = RolePolicyState.off();

String? _client(NotificationItem n) => notificationRouteFor(n, isSeller: false, chatAllowed: true, policy: _open);
String? _seller(NotificationItem n) => notificationRouteFor(n, isSeller: true, chatAllowed: true, policy: _open);

SessionState _session({required bool seller, bool limited = false}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({
    'id': 'u',
    'role': seller ? 'advokat' : 'client',
    'account_status': limited ? 'pending' : 'active',
  }),
  seller: seller ? SellerAccess.fromJson({'limited_access': limited, 'secure_chat': true}) : null,
);

void main() {
  test('client: the request itself (?focus=), else the list', () {
    expect(
      _client(_item('workspace_document_requested', {'workspace_document_request_id': 'w-1'})),
      '/c/requested-documents?focus=w-1',
    );
    expect(
      _client(_item('workspace.document_request.created', {'request_id': 'w 2'})),
      '/c/requested-documents?focus=w+2',
    );
    expect(_client(_item('workspace_document_requested', {})), '/c/requested-documents');
    expect(
      _client(_item('anything', {'source': 'workspace', 'document_request_id': 'w-3'})),
      '/c/requested-documents?focus=w-3',
    );
  });

  test('seller: the requested-documents page with focus', () {
    expect(_seller(_item('workspace_document_fulfilled', {'request_id': 'w-1'})), '/s/doc-requests?focus=w-1');
    expect(_seller(_item('workspace_document_fulfilled', {})), '/s/doc-requests');
  });

  test('the template-document flow is unchanged', () {
    expect(_client(_item('document_request_created', {'document_request_id': 'd-1'})), Routes.documentRequest('d-1'));
    expect(
      _client(_item('document_request_file_ready', {'document_request_id': 'd-2'})),
      Routes.documentRequest('d-2'),
    );
  });

  test('routing respects the router rules (limited seller gets no link)', () {
    final n = _item('workspace_document_fulfilled', {'request_id': 'w-1'});
    expect(notificationRoute(n, _session(seller: true)), '/s/doc-requests?focus=w-1');
    expect(notificationRoute(n, _session(seller: true, limited: true)), isNull);
    expect(
      notificationRoute(_item('workspace_document_requested', {'request_id': 'w-1'}), _session(seller: false)),
      '/c/requested-documents?focus=w-1',
    );
  });

  test('category: workspace events are "Hujjatlar"', () {
    expect(categoryOf('workspace_document_requested', const [], '', const {}), NotificationCategory.documents);
    expect(categoryOf('workspace_file_uploaded', const [], '', const {}), NotificationCategory.documents);
    expect(categoryOf('document_request_created', const [], '', const {}), NotificationCategory.documents);
  });
}
