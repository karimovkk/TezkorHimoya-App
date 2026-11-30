import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_api.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_message.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_transcript.dart';

// Ovozli xabar → matn (backend STT 2026-11-23, §4.6): so'rov shakli (til
// `uz` / `uz_cyrl` / `ru`), kutish vaqti ≥ 30 s, 403 sessiyaga hodisa
// yubormasligi, `GET` va kalit yoqilgani. Tarmoq yo'q.

typedef _Sent = ({String method, String path, Object? body, Duration? receiveTimeout, bool silent});

class _Api extends ApiClient {
  _Api(this.reply) : super(tokens: SecureStore());

  final Object? Function() reply;
  final sent = <_Sent>[];

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    sent.add((
      method: method,
      path: path,
      body: body,
      receiveTimeout: receiveTimeout,
      silent: ApiClient.forbiddenSilenced,
    ));
    final r = reply();
    if (r is ApiError) throw r;
    return r;
  }
}

MessageEntry _entry({
  String id = 'm1',
  String type = 'voice',
  ChatSendState state = ChatSendState.sent,
  String key = 'm1',
}) => MessageEntry(
  key: key,
  state: state,
  order: 0,
  message: SecureMessage.fromJson({
    'id': id,
    'sender_user_id': 'u2',
    'message_type': type,
    'content': '',
    'created_at': '2026-11-21T09:41:00Z',
  }),
);

void main() {
  test(
    'voice: POST …/transcript {"lang"} (uz, uz_cyrl, ru), ≥ 30 s wait, GET; a 403 does not reload the session',
    () async {
      final api = _Api(() => {'status': 'ready', 'text': 'Salom', 'lang': 'uz_latn'});
      final t = ChatTranscriber(TranscriptApi(api));
      final server = t.serverFor('room 1', _entry(id: 'm/2'))!;
      expect(server.roomId, 'room 1');
      expect(server.messageId, 'm/2');
      for (final lang in [VoiceLang.uz, VoiceLang.uzCyrl, VoiceLang.ru]) {
        final r = await server.request(lang);
        expect(r.ready, isTrue);
        expect(r.text, 'Salom');
      }
      await server.fetch();
      expect(api.sent.map((s) => '${s.method} ${s.path}').toSet(), {
        'POST /secure-chats/room%201/messages/m%2F2/transcript',
        'GET /secure-chats/room%201/messages/m%2F2/transcript',
      });
      expect(api.sent.take(3).map((s) => s.body), [
        {'lang': 'uz'},
        {'lang': 'uz_cyrl'},
        {'lang': 'ru'},
      ]);
      expect(api.sent.every((s) => s.silent), isTrue);
      expect(api.sent.every((s) => s.receiveTimeout! >= const Duration(seconds: 30)), isTrue);
      expect(TranscriptApi.receiveTimeout, greaterThanOrEqualTo(const Duration(seconds: 30)));
    },
  );

  test('voice: errors come through as they are (409, 413, 429, 503)', () async {
    Object? reply;
    final server = ChatTranscriber(TranscriptApi(_Api(() => reply))).serverFor('r1', _entry())!;
    for (final e in [
      ApiError.fromResponse(409, const {
        'detail': {'code': 'transcript_in_progress', 'retry_after': 5},
      }),
      ApiError.fromResponse(413, const {
        'detail': {'code': 'voice_too_long', 'max_bytes': 10485760, 'max_duration_seconds': 300},
      }),
      ApiError.fromResponse(429, const {
        'detail': {'code': 'transcription_rate_limit', 'retry_after': 60},
      }),
      ApiError.fromResponse(503, const {
        'detail': {'code': 'stt_unavailable', 'job_id': 'j1'},
      }),
    ]) {
      reply = e;
      await expectLater(server.request(VoiceLang.uz), throwsA(same(e)));
    }
    reply = const {'status': 'queued', 'job_id': 'j3', 'retry_after': 5};
    final queued = await server.request(VoiceLang.uz);
    expect(queued.active, isTrue);
    expect(queued.jobId, 'j3');
    expect(queued.retryAfter, 5);
  });

  test('call recordings: POST/GET …/recording/transcript {"language"}', () async {
    final api = _Api(() => {'status': 'queued', 'job_id': 'j2', 'retry_after': 5});
    final t = TranscriptApi(api);
    expect((await t.requestCall('r 1', 'c/1', language: 'ru')).status, TranscriptStatus.queued);
    await t.fetchCall('r 1', 'c/1');
    expect(api.sent.map((s) => '${s.method} ${s.path}'), [
      'POST /secure-chats/r%201/calls/c%2F1/recording/transcript',
      'GET /secure-chats/r%201/calls/c%2F1/recording/transcript',
    ]);
    expect(api.sent.first.body, {'language': 'ru'});
    expect(api.sent.every((s) => s.silent), isTrue);
  });

  test('only voice notes already on the server; the switch is on (backend STT 2026-11-23)', () {
    final t = ChatTranscriber(TranscriptApi(_Api(() => null)));
    expect(t.serverFor('r1', _entry()), isNotNull);
    expect(t.serverFor('r1', _entry(type: 'file')), isNull);
    expect(t.serverFor('r1', _entry(state: ChatSendState.pending)), isNull);
    expect(t.serverFor('r1', _entry(state: ChatSendState.failed)), isNull);
    expect(t.serverFor('r1', _entry(id: '')), isNull);
    expect(ChatTranscript.enabled, isTrue);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(chatTranscriptEnabledProvider), isTrue);
  });
}
