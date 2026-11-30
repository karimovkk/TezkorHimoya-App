import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request_events.dart';

void main() {
  group('isWorkspaceEvent', () {
    test('workspace-like events match', () {
      expect(DocRequestEvents.isWorkspaceEvent('workspace_document_requested', {}), isTrue);
      expect(DocRequestEvents.isWorkspaceEvent('workspace.document_request.created', {}), isTrue);
      expect(DocRequestEvents.isWorkspaceEvent('client_document_requested', {}), isTrue);
      expect(DocRequestEvents.isWorkspaceEvent('anything', {'source': 'workspace'}), isTrue);
      expect(DocRequestEvents.isWorkspaceEvent('anything', {'scope': 'Workspace_Document_Request'}), isTrue);
      expect(DocRequestEvents.isWorkspaceEvent('anything', {'kind': 'workspace'}), isTrue);
      expect(DocRequestEvents.isWorkspaceEvent('', {'workspace_document_request_id': 'r1'}), isTrue);
    });

    test('the template-document flow never matches', () {
      for (final e in [
        'document_request_created',
        'document_request_file_ready',
        'document_request.updated',
        'document_request.status_changed',
        'document_constructor_continue_prompt',
        'workspace_file_uploaded',
        'order_created',
        'notification.created',
      ]) {
        expect(DocRequestEvents.isWorkspaceEvent(e, {'document_request_id': 'x'}), isFalse, reason: e);
      }
    });
  });

  test('isSignal: direct event or a notification wrapping one', () {
    expect(DocRequestEvents.isSignal({'event': 'workspace_document_requested', 'data': {}}), isTrue);
    expect(
      DocRequestEvents.isSignal({
        'event': 'notification.created',
        'data': {
          'notification': {
            'event': 'workspace_document_requested',
            'data': {'request_id': 'r1'},
          },
        },
      }),
      isTrue,
    );
    expect(
      DocRequestEvents.isSignal({
        'event': 'notification.created',
        'data': {'type': 'order_created'},
      }),
      isFalse,
    );
    expect(DocRequestEvents.isSignal({'event': 'secure_chat.message_created', 'data': {}}), isFalse);
  });

  test('mayConcern: only document-ish notifications refresh the list (chat/order/call do not)', () {
    Map<String, dynamic> n(Map<String, dynamic> row) => {'event': 'notification.created', 'notification': row};
    expect(DocRequestEvents.mayConcern(n({'event': 'secure_chat_message', 'category': 'chat'})), isFalse);
    expect(DocRequestEvents.mayConcern(n({'event': 'order_assigned'})), isFalse);
    expect(
      DocRequestEvents.mayConcern({
        'event': 'notification.created',
        'data': {'id': 'x'},
      }),
      isFalse,
    );
    expect(
      DocRequestEvents.mayConcern({
        'event': 'notification.created',
        'data': {'event': 'call_missed'},
      }),
      isFalse,
    );
    expect(DocRequestEvents.mayConcern(n({'category': 'documents'})), isTrue);
    expect(DocRequestEvents.mayConcern(n({'event': 'client_document_requested'})), isTrue);
    expect(DocRequestEvents.mayConcern(n({'type': 'workspace_file_uploaded'})), isTrue);
    expect(
      DocRequestEvents.mayConcern(
        n({
          'event': 'anything',
          'data': {'workspace_document_request_id': 'r1'},
        }),
      ),
      isTrue,
    );
    expect(DocRequestEvents.mayConcern({'event': 'workspace_document_requested', 'data': {}}), isTrue);
    expect(DocRequestEvents.mayConcern({'event': 'secure_chat.message_created', 'data': {}}), isFalse);
  });

  test('requestIdOf: key order', () {
    expect(DocRequestEvents.requestIdOf({'workspace_document_request_id': 'a', 'request_id': 'b'}), 'a');
    expect(DocRequestEvents.requestIdOf({'request_id': 'b', 'document_request_id': 'c'}), 'b');
    expect(DocRequestEvents.requestIdOf({'document_request_id': 'c'}), 'c');
    expect(
      DocRequestEvents.requestIdOf({
        'request': {'id': 'd'},
      }),
      'd',
    );
    expect(DocRequestEvents.requestIdOf({}), '');
  });
}
