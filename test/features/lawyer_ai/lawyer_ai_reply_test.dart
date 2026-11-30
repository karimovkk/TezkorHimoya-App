import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_ids.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';

void main() {
  group('LawyerAiReply.fromJson', () {
    test('full answer: intent, navigation, sources, actions, provider', () {
      final r = LawyerAiReply.fromJson(
        {
          'request_id': 'req-srv',
          'session_id': 'ses-srv',
          'intent': 'read_data',
          'answer': '**Bugun** 2 ta muddat bor.',
          'navigation': {
            'route': '/portal/advocate/marketplace-orders/{id}',
            'title': 'Buyurtma',
            'params': {'id': 'o-1', 'n': 3, 'skip': true},
          },
          'sources': [
            {'type': 'system_page', 'id': 'lawyer_dashboard', 'title': 'Yurist paneli', 'route': ''},
            {'kind': 'order', 'page_id': 'p', 'label': 'ISH-12', 'url': '/portal/advocate/marketplace-orders/o-1'},
            {'type': 'x', 'title': '   '},
          ],
          'actions': [
            {
              'action_id': 'a1',
              'type': 'draft_client_reply',
              'title': 'Mijozga javob',
              'payload': {'content': 'Hurmatli mijoz, ...'},
            },
            {'id': 'a2', 'type': 'save_note', 'title': 'Bo\'sh'},
          ],
          'metadata': {'provider': 'openai'},
          'tool_results': [
            {'name': 'get_deadlines', 'ok': true},
          ],
        },
        requestId: 'req-local',
        sessionId: 'ses-local',
      );
      expect(r.requestId, 'req-srv');
      expect(r.sessionId, 'ses-srv');
      expect(r.intent, LawyerAiIntent.readData);
      expect(r.answer, '**Bugun** 2 ta muddat bor.');
      expect(r.navigation!.route, '/portal/advocate/marketplace-orders/{id}');
      expect(r.navigation!.title, 'Buyurtma');
      expect(r.navigation!.params, {'id': 'o-1', 'n': '3'}, reason: 'only text and numbers');
      expect(r.sources.map((s) => s.title), ['Yurist paneli', 'ISH-12'], reason: 'untitled sources dropped');
      expect(r.sources[1].type, 'order');
      expect(r.sources[1].id, 'p');
      expect(r.sources[1].route, '/portal/advocate/marketplace-orders/o-1');
      // Web `normCopilotReply`: id bor va nomi yoki matni bo'lsa — ko'rsatiladi.
      expect(r.actions, hasLength(2));
      expect(r.actions.first.id, 'a1', reason: 'action_id first');
      expect(r.actions.first.title, 'Mijozga javob');
      expect(r.actions.first.content, 'Hurmatli mijoz, ...');
      expect(r.actions.first.saveable, isTrue);
      expect(r.actions.first.requiresConfirmation, isTrue);
      expect(r.actions[1].id, 'a2');
      expect(r.actions[1].content, '', reason: 'saving falls back to the answer text');
      expect(r.actions[1].saveable, isTrue);
      expect(r.limited, isFalse);
      expect(r.partial, isFalse);
    });

    test('fallback keys: message/text, navigation url/label, unknown intent', () {
      final a = LawyerAiReply.fromJson(
        {
          'message': 'Sahifani oching',
          'intent': 'something_new',
          'navigation': {'url': '/portal/lawyer/cases', 'label': 'Ishlar'},
        },
        requestId: 'r',
        sessionId: 's',
      );
      expect(a.answer, 'Sahifani oching');
      expect(a.intent, LawyerAiIntent.navigation, reason: 'unknown intent with navigation → navigation');
      expect(a.navigation!.route, '/portal/lawyer/cases');
      expect(a.navigation!.title, 'Ishlar');
      expect(a.requestId, 'r');
      expect(a.sessionId, 's');

      final b = LawyerAiReply.fromJson({'text': 'Javob', 'intent': 7}, requestId: 'r', sessionId: 's');
      expect(b.answer, 'Javob');
      expect(b.intent, LawyerAiIntent.answer);
      expect(b.navigation, isNull);

      // `answer ?? message`: bo'sh matn ham qiymat (JS `??`).
      final c = LawyerAiReply.fromJson({'answer': '', 'message': 'eski'}, requestId: 'r', sessionId: 's');
      expect(c.answer, '');
    });

    test('limited (fallback provider) hides actions; a failed tool marks the answer partial', () {
      final r = LawyerAiReply.fromJson(
        {
          'answer': 'x',
          'metadata': {'provider': 'openai_text_fallback'},
          'actions': [
            {'id': 'a', 'content': 'Qoralama'},
          ],
          'tool_results': [
            {
              'tool': 'get_my_works',
              'result': {'ok': false, 'status_code': 503},
            },
          ],
        },
        requestId: 'r',
        sessionId: 's',
      );
      expect(r.limited, isTrue);
      expect(r.actions, isEmpty);
      expect(r.partial, isTrue);
      expect(
        LawyerAiReply.fromJson(
          {
            'metadata': {'provider': 'local_navigation'},
          },
          requestId: 'r',
          sessionId: 's',
        ).limited,
        isTrue,
      );
      expect(
        LawyerAiReply.fromJson(
          {
            'tool_results': [
              {'ok': false},
            ],
          },
          requestId: 'r',
          sessionId: 's',
        ).partial,
        isFalse,
        reason: 'an unnamed tool is ignored (web)',
      );
    });

    test('at most 6 sources; garbage JSON gives an empty answer', () {
      final r = LawyerAiReply.fromJson(
        {
          'sources': [
            for (var i = 0; i < 9; i++) {'title': 'S$i'},
          ],
        },
        requestId: 'r',
        sessionId: 's',
      );
      expect(r.sources, hasLength(LawyerAiReply.maxSources));
      final g = LawyerAiReply.fromJson('oops', requestId: 'r', sessionId: 's');
      expect(g.answer, '');
      expect(g.intent, LawyerAiIntent.answer);
    });
  });

  group('request body', () {
    test('lawyer_copilot, ids, locale, client time and the role page — nothing personal', () {
      final body = lawyerAiBody(
        LawyerAiQuestion(
          message: 'Muddatlar?',
          sessionId: 'ses',
          requestId: 'req',
          locale: 'ru',
          role: 'yurist',
          time: DateTime(2026, 11, 21, 14, 7, 5),
        ),
      );
      expect(body['message'], 'Muddatlar?');
      expect(body['mode'], 'lawyer_copilot');
      expect(body['session_id'], 'ses');
      expect(body['request_id'], 'req');
      expect(body['entity_type'], '');
      expect(body['entity_id'], '');
      expect(body['locale'], 'ru');
      expect(body['client_time'], startsWith('2026-11-21T14:07:05'));
      final page = body['current_page'] as Map;
      expect(page['route'], '/portal/lawyer');
      expect(page['page_id'], 'lawyer_dashboard');
      expect(page['title'], 'Панель юриста');
      expect(body.keys, isNot(contains('room_id')));
      expect(body.keys, isNot(anyOf(contains('user_id'), contains('role'), contains('history'))));

      final advocate = lawyerAiBody(
        LawyerAiQuestion(
          message: 'x',
          sessionId: 's',
          requestId: 'r',
          locale: 'uz',
          role: 'advokat',
          time: DateTime(2026),
        ),
      );
      expect((advocate['current_page'] as Map)['route'], '/portal/advocate');
      expect((advocate['current_page'] as Map)['title'], 'Yurist paneli');
    });

    test('client time keeps the phone offset; ids are UUID v4', () {
      final t = lawyerAiClientTime(DateTime(2026, 1, 2, 3, 4, 5));
      final off = DateTime(2026, 1, 2, 3, 4, 5).timeZoneOffset.inMinutes;
      final sign = off >= 0 ? '+' : '-';
      final hh = (off.abs() ~/ 60).toString().padLeft(2, '0');
      final mm = (off.abs() % 60).toString().padLeft(2, '0');
      expect(t, '2026-01-02T03:04:05$sign$hh:$mm');
      final id = newLawyerAiId();
      expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(newLawyerAiId(), isNot(id));
    });
  });
}
