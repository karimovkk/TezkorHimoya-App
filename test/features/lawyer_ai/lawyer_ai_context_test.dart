import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_save_result.dart';

// TH AI ish konteksti (2026-11-23, web `openCopilot`, `askCopilotFull`,
// `executeCopilotDraft`, `aiFeedback`, `listCopilotDrafts`): havola, kontekst,
// so'rov tanalari va javob modellari.

LawyerAiContext _fromLink(String link) => LawyerAiContext.fromQuery(Uri.parse(link).queryParameters);

LawyerAiQuestion _q(LawyerAiContext ctx, {String role = 'advokat', String locale = 'uz'}) => LawyerAiQuestion(
  message: 'Savol',
  sessionId: 'ses',
  requestId: 'req',
  locale: locale,
  role: role,
  time: DateTime(2026, 11, 23, 10),
  context: ctx,
);

void main() {
  group('link → context', () {
    test('an order page: surface, entity, title and page context survive the link', () {
      final link = lawyerAiAboutRoute(
        pageId: 'lawyer_work_detail',
        entityType: 'service_order',
        entityId: 'o-1',
        title: 'ISH-20261121-0042 · Ijara shartnomasi',
        context: {'work_id': 'ISH-20261121-0042', 'phase': 'working', 'count': 3, 'paid': true, 'empty': '  '},
      );
      expect(Uri.parse(link).path, '/s/assistant', reason: 'above the page it was opened from (2026-11-23)');
      final c = _fromLink(link);
      expect(c.surface, LawyerAiSurface.workDetail);
      expect(c.entity, const LawyerAiEntity(LawyerAiEntityType.serviceOrder, 'o-1'));
      expect(c.key, 'service_order:o-1');
      expect(c.title, 'ISH-20261121-0042 · Ijara shartnomasi');
      expect(c.page, {'work_id': 'ISH-20261121-0042', 'phase': 'working', 'count': 3, 'paid': true});
      expect(c.roomId, '', reason: 'room only for a chat');
    });

    test('aliases (order / case / chat), a chat takes its room; unknown page → home', () {
      expect(_fromLink('/s/ai?page=lawyer_case_detail&entity=case&id=c1').entity!.type, LawyerAiEntityType.legalCase);
      expect(_fromLink('/s/ai?page=x&entity=order&id=o').entity!.type, LawyerAiEntityType.serviceOrder);
      expect(_fromLink('/s/ai?page=x&entity=order&id=o').surface, LawyerAiSurface.dashboard);
      final chat = _fromLink('/s/ai?page=lawyer_chat&entity=chat&room=r-9');
      expect(chat.entity, const LawyerAiEntity(LawyerAiEntityType.secureChat, 'r-9'), reason: 'id from the room');
      expect(chat.roomId, 'r-9');
      expect(_fromLink('/s/ai?page=lawyer_work_queue&entity=client&id=u').entity, isNull, reason: 'unknown type');
      expect(_fromLink('/s/ai').key, 'none');
      expect(_fromLink('/s/ai?page=lawyer_work_queue').key, 'none');
    });

    test('sanitized like the web: secret or personal keys dropped, 12 keys, 160 chars, title 140', () {
      final long = 'x' * 400;
      final c = _fromLink(
        Uri(
          path: '/s/ai',
          queryParameters: {
            'page': 'lawyer_case_detail',
            'title': long,
            'c_client_phone': '+998901234567',
            'c_access_token': 'abc',
            'c_message_history': 'h',
            'c_1bad': 'x',
            'c_note': long,
            for (var i = 0; i < 20; i++) 'c_k$i': 'v$i',
          },
        ).toString(),
      );
      expect(c.title.length, 140);
      expect(
        c.page.keys,
        isNot(anyOf(contains('client_phone'), contains('access_token'), contains('message_history'))),
      );
      expect(c.page.keys, isNot(contains('1bad')));
      expect(c.page.length, 12);
      expect((c.page['note'] as String?)?.length ?? 160, 160);
    });

    test('the chat menu link: lawyer_chat with the room', () {
      final c = _fromLink(lawyerAiChatRoute('room-5', title: 'ISH-7 · Maslahat'));
      expect(c.surface, LawyerAiSurface.chat);
      expect(c.entity, const LawyerAiEntity(LawyerAiEntityType.secureChat, 'room-5'));
      expect(c.roomId, 'room-5');
      expect(c.title, 'ISH-7 · Maslahat');
    });

    test('detached: same page without the work', () {
      final c = _fromLink('/s/ai?page=lawyer_work_detail&entity=service_order&id=o-1&title=ISH');
      final d = c.detached;
      expect(d.entity, isNull);
      expect(d.surface, LawyerAiSurface.workDetail);
      expect(d.title, 'ISH');
    });
  });

  group('ask body', () {
    test('with an order: entity, the web order route, title and page context (+ panel)', () {
      final ctx = _fromLink(
        lawyerAiAboutRoute(
          pageId: 'lawyer_work_detail',
          entityType: 'service_order',
          entityId: 'o 1',
          title: 'ISH-42',
          context: {'phase': 'working'},
        ),
      );
      final body = lawyerAiBody(_q(ctx));
      expect(body['entity_type'], 'service_order');
      expect(body['entity_id'], 'o 1');
      expect(body.keys, isNot(contains('room_id')));
      final page = body['current_page'] as Map;
      expect(page['route'], '/portal/advocate/marketplace-orders/o%201');
      expect(page['page_id'], 'lawyer_work_detail');
      expect(page['title'], 'ISH-42');
      expect(page['context'], {'phase': 'working', 'panel': 'ai_copilot'});
    });

    test('a chat carries its room; a lawyer (yurist) chat route', () {
      final ctx = _fromLink(
        lawyerAiAboutRoute(pageId: 'lawyer_chat', entityType: 'secure_chat', entityId: 'room-7', roomId: 'room-7'),
      );
      final body = lawyerAiBody(_q(ctx, role: 'yurist', locale: 'ru'));
      expect(body['entity_type'], 'secure_chat');
      expect(body['entity_id'], 'room-7');
      expect(body['room_id'], 'room-7');
      final page = body['current_page'] as Map;
      expect(page['route'], '/portal/lawyer/chat');
      expect(page['title'], 'Чат с клиентом', reason: 'no title → the page name in the backend language');
    });

    test('detached and queue pages send no work', () {
      final detached = _fromLink(
        lawyerAiAboutRoute(pageId: 'lawyer_case_detail', entityType: 'legal_case', entityId: 'c1'),
      ).detached;
      final body = lawyerAiBody(_q(detached));
      expect(body['entity_type'], '');
      expect(body['entity_id'], '');
      expect((body['current_page'] as Map)['route'], '/portal/advocate/cases');
      final queue = lawyerAiBody(_q(_fromLink(lawyerAiAboutRoute(pageId: 'lawyer_work_queue'))));
      expect(queue['entity_type'], '');
      expect((queue['current_page'] as Map)['route'], '/portal/advocate/marketplace-orders');
      expect((queue['current_page'] as Map)['title'], 'Ishlar navbati');
    });
  });

  group('drafts, saving and rating', () {
    test('save body: confirmed, payload with the work and the page', () {
      final body = lawyerAiSaveBody(
        const LawyerAiSaveInput(
          requestId: 'req-1',
          actionId: 'a1',
          actionType: 'draft_client_reply',
          title: 'Mijozga javob',
          content: 'Matn',
          surface: LawyerAiSurface.workDetail,
          entity: LawyerAiEntity(LawyerAiEntityType.serviceOrder, 'o-1'),
        ),
      );
      expect(body, {
        'request_id': 'req-1',
        'action_id': 'a1',
        'confirmed': true,
        'payload': {
          'title': 'Mijozga javob',
          'content': 'Matn',
          'entity_type': 'service_order',
          'entity_id': 'o-1',
          'metadata': {'source_surface': 'lawyer_work_detail', 'action_type': 'draft_client_reply'},
        },
      });
    });

    test('save result: saved / confirmation required / not executed', () {
      expect(LawyerAiSaveResult.fromJson({'status': 'saved'}).status, LawyerAiSaveStatus.saved);
      expect(LawyerAiSaveResult.fromJson({'status': 'OK'}).status, LawyerAiSaveStatus.saved);
      expect(LawyerAiSaveResult.fromJson({'artifact_id': 'x'}).status, LawyerAiSaveStatus.saved);
      expect(
        LawyerAiSaveResult.fromJson({
          'artifact': {'id': 'y'},
        }).artifactId,
        'y',
      );
      expect(
        LawyerAiSaveResult.fromJson({'status': 'confirmation_required'}).status,
        LawyerAiSaveStatus.confirmationRequired,
      );
      final no = LawyerAiSaveResult.fromJson({'status': 'not_executed', 'message': 'Faqat qoralama'});
      expect(no.status, LawyerAiSaveStatus.notExecuted);
      expect(no.message, 'Faqat qoralama');
      expect(LawyerAiSaveResult.fromJson({'status': 'weird'}).status, LawyerAiSaveStatus.notExecuted);
      expect(LawyerAiSaveResult.fromJson(null).status, LawyerAiSaveStatus.notExecuted);
    });

    test('feedback body: rating 1–5, comment ≤ 500, useful defaults to rating ≥ 4', () {
      expect(lawyerAiFeedbackBody('r', 5), {'request_id': 'r', 'rating': 5, 'comment': '', 'useful': true});
      expect(lawyerAiFeedbackBody('r', 2)['useful'], isFalse);
      expect(lawyerAiFeedbackBody('r', 2, useful: true)['useful'], isTrue);
      expect(lawyerAiFeedbackBody('r', 9)['rating'], 5);
      expect(lawyerAiFeedbackBody('r', 0)['rating'], 1);
      expect((lawyerAiFeedbackBody('r', 3, comment: '  ${'a' * 700} ')['comment'] as String).length, 500);
    });

    test('artifacts: items or artifacts, fallback keys, nameless rows dropped', () {
      final list = LawyerAiArtifact.listOfJson({
        'artifacts': [
          {
            'id': 'd1',
            'artifact_type': 'save_work_plan',
            'title': 'Reja',
            'body': '1. Qadam',
            'updated_at': '2026-11-22T10:00:00Z',
            'status': 'SAVED',
          },
          {'id': '', 'title': ''},
          {'title': 'Faqat nom'},
        ],
      });
      expect(list, hasLength(2));
      expect(list.first.type, 'save_work_plan');
      expect(list.first.content, '1. Qadam');
      expect(list.first.at, DateTime.utc(2026, 11, 22, 10));
      expect(list.first.status, 'saved');
      expect(LawyerAiArtifact.listOfJson('oops'), isEmpty);
    });
  });
}
