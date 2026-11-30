import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_realtime_event.dart';

void main() {
  test('direct document_request events with ids', () {
    final e = DocRealtimeEvent.tryParse({
      'event': 'document_request.claimed',
      'document_request': {'id': 'dr-1'},
      'lawyer_request': {'request_id': 'dr-1'},
    })!;
    expect(e.name, 'document_request.claimed');
    expect(e.ids, ['dr-1']);
    expect(e.created, isFalse);
  });

  test('notification.created unwraps data.event and action ids', () {
    final e = DocRealtimeEvent.tryParse({
      'event': 'notification.created',
      'notification': {
        'data': {
          'event': 'document_request.ready',
          'action': {
            'document_request': {'document_request_id': 'dr-3', 'id': 'other'},
          },
        },
      },
    })!;
    expect(e.name, 'document_request.ready');
    expect(e.ids, ['dr-3']);
  });

  test('operator-created request is marked', () {
    final e = DocRealtimeEvent.tryParse({'event': 'support.assist_document_request_created', 'request_id': 'dr-4'})!;
    expect(e.created, isTrue);
    expect(e.ids, ['dr-4']);
  });

  test('unrelated events are ignored', () {
    expect(DocRealtimeEvent.tryParse({'event': 'secure_chat.message_created'}), isNull);
    expect(
      DocRealtimeEvent.tryParse({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'marketplace.order_started'},
        },
      }),
      isNull,
    );
  });
}
