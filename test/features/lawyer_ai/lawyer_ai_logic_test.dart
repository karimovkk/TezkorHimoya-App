import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/answer_blocks.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_failure.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_prompts.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_routes.dart';

SessionState _seller({Set<String> hidden = const {}}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson(const {'id': 'u', 'role': 'advokat', 'account_status': 'active'}),
  policy: RolePolicyState(
    PolicyStatus.ready,
    RolePolicy(policyVersion: '1', roleProfile: 'advokat', hiddenPageIds: hidden, defaultRoute: ''),
  ),
);

void main() {
  group('lawyerAiRoute — web route or page id → app route (allow-list)', () {
    test('seller cabinet pages for both portals, locale prefix and query cut', () {
      const cases = {
        '/portal/advocate': Routes.cabinet,
        '/uz/portal/lawyer/': Routes.cabinet,
        '/portal/advocate/marketplace-orders': '/s/requests?section=active',
        '/ru/portal/advokat/marketplace-orders/o-17?tab=pay#x': '/s/requests/orders/o-17',
        '/portal/lawyer/opportunities': '/s/requests?section=new',
        '/portal/yurist/marketplace': '/s/requests?section=new',
        '/portal/advocate/urgent': Routes.sellerUrgentList,
        '/portal/lawyer/document-requests': Routes.sellerDocumentsList,
        '/portal/lawyer/document-requests/rec_9': '/s/requests/documents/rec_9',
        '/portal/advocate/cases': Routes.cases,
        '/portal/advocate/services': Routes.services,
        '/portal/advocate/profile': Routes.sellerProfile,
        '/portal/advocate/support': Routes.support,
        '/portal/advocate/notifications': Routes.notifications,
        '/portal/advocate/messages': Routes.sellerChats,
        '/portal/lawyer/chat': Routes.sellerChats,
        '/notifications': Routes.notifications,
        // Ish joyi sahifalari (2026-11-23).
        '/portal/advocate/clients': Routes.sellerClients,
        '/portal/lawyer/calendar': Routes.sellerCalendar,
        '/portal/advocate/tasks': Routes.sellerTasks,
        '/portal/lawyer/files': Routes.sellerFiles,
        '/portal/advocate/meetings': Routes.meetings,
        '/portal/advocate/organization': Routes.organizations,
        '/portal/advocate/organization/org-7': '/s/organization/org-7',
        '/portal/lawyer/feedback': Routes.supportFeedback,
        '/portal/lawyer/documents': Routes.sellerTemplates,
      };
      cases.forEach((web, app) => expect(lawyerAiRoute(route: web), app, reason: web));
    });

    test('placeholders are filled from params; a missing one drops the route', () {
      expect(
        lawyerAiRoute(route: '/portal/advocate/marketplace-orders/{id}', params: const {'id': 'o-5'}),
        '/s/requests/orders/o-5',
      );
      expect(
        lawyerAiRoute(route: '/portal/lawyer/document-requests/[recordId]', params: const {'recordId': 'r1'}),
        '/s/requests/documents/r1',
      );
      expect(
        lawyerAiRoute(route: '/portal/advocate/marketplace-orders/:id', params: const {'id': 'o-6'}),
        endsWith('o-6'),
      );
      expect(lawyerAiRoute(route: '/portal/advocate/marketplace-orders/{id}'), '');
      expect(lawyerAiRoute(route: '/portal/advocate/marketplace-orders/{id}', params: const {'id': 'a b/c'}), '');
    });

    test('unsafe, foreign or unknown routes stay plain text', () {
      for (final bad in [
        '',
        'portal/advocate',
        '//evil.com/portal/advocate',
        'https://lex.uz',
        '/portal/advocate/../admin',
        '/portal/advocate/%2e%2e/admin',
        '/portal/advocate/cases%2fx',
        '/portal/advocate/ cases',
        r'/portal/advocate\cases',
        '/admin/dashboard',
        '/portal/client/works',
        '/portal/advocate/team-tasks',
        '/portal/advocate/organization/a b',
        '/portal/advocate/assistant',
        '/portal/advocate/marketplace-orders/${'x' * 200}',
        '/portal/chat/123',
        '/services',
      ]) {
        expect(lawyerAiRoute(route: bad), '', reason: bad);
      }
    });

    test('page_id fallback when the route says nothing useful', () {
      expect(lawyerAiRoute(pageId: 'lawyer_dashboard'), Routes.cabinet);
      expect(lawyerAiRoute(pageId: 'lawyer_document_requests'), Routes.sellerDocumentsList);
      expect(lawyerAiRoute(pageId: 'lawyer_clients'), Routes.sellerClients);
      expect(lawyerAiRoute(route: '/portal/advocate/team-tasks', pageId: 'notifications'), Routes.notifications);
      expect(lawyerAiRoute(pageId: 'admin_dashboard'), '');
    });

    test('lawyerAiCanOpen follows the role policy (a hidden page gets no "Open")', () {
      final open = _seller();
      expect(lawyerAiCanOpen(open, Routes.sellerUrgentList), isTrue);
      expect(lawyerAiCanOpen(open, '/s/requests/orders/o-1'), isTrue);
      final closed = _seller(hidden: {PageIds.urgentJobs, PageIds.lawyerDocumentRequests});
      expect(lawyerAiCanOpen(closed, Routes.sellerUrgentList), isFalse);
      expect(lawyerAiCanOpen(closed, '/s/requests/documents/r1'), isFalse);
      expect(lawyerAiCanOpen(closed, Routes.cabinet), isTrue);
      expect(lawyerAiCanOpen(open, ''), isFalse);
      expect(lawyerAiCanOpen(open, Routes.clientHome), isFalse, reason: 'client pages are closed to a lawyer');
      // Ish joyi: advokatga Hujjat shablonlari yopiq — havola bo'lsa ham "Ochish" yo'q.
      expect(lawyerAiCanOpen(open, Routes.sellerClients), isTrue);
      expect(lawyerAiCanOpen(open, Routes.sellerTemplates), isFalse);
    });
  });

  group('answer blocks (web CopilotText subset)', () {
    test('headings, paragraphs, bullet and numbered lists, continuation lines', () {
      final blocks = parseAnswerBlocks(
        '## Bugungi ishlar\n'
        'Birinchi qator\nIkkinchi qator\n\n'
        '- **ISH-1** — muddat ertaga\n'
        '* ikkinchi\n'
        '  davomi\n'
        '3. uchinchi\n'
        '4) to\'rtinchi\r\n'
        'Yakun',
      );
      expect(blocks, hasLength(5));
      expect((blocks[0] as AnswerHeading).text, 'Bugungi ishlar');
      expect((blocks[1] as AnswerParagraph).lines, ['Birinchi qator', 'Ikkinchi qator']);
      expect((blocks[2] as AnswerBullets).items, ['**ISH-1** — muddat ertaga', 'ikkinchi davomi']);
      final n = blocks[3] as AnswerNumbers;
      expect(n.start, 3);
      expect(n.items, ['uchinchi', 'to\'rtinchi']);
      expect((blocks[4] as AnswerParagraph).lines, ['Yakun']);
    });

    test('bold spans (** and __) and the plain copy text', () {
      expect(answerSpans('A **qalin** va __ham__ B'), [
        (text: 'A ', bold: false),
        (text: 'qalin', bold: true),
        (text: ' va ', bold: false),
        (text: 'ham', bold: true),
        (text: ' B', bold: false),
      ]);
      expect(answerSpans('oddiy'), [(text: 'oddiy', bold: false)]);
      expect(answerPlain('# Sarlavha\n- **bir**\n- ikki\n\n2. uch'), 'Sarlavha\n\n• bir\n• ikki\n\n2. uch');
    });
  });

  group('failure kinds (web copilotErrorKind, no "server" wording)', () {
    LawyerAiFailureKind kind(Object e, [Duration elapsed = Duration.zero]) =>
        LawyerAiFailure.of(e, elapsed: elapsed).kind;

    test('status → kind', () {
      expect(kind(ApiError.aborted()), LawyerAiFailureKind.stopped);
      expect(kind(ApiError.network()), LawyerAiFailureKind.offline);
      expect(kind(ApiError.network(), const Duration(seconds: 75)), LawyerAiFailureKind.timeout);
      expect(
        kind(
          ApiError(
            403,
            code: 'lawyer_copilot_role_required',
            data: const {
              'detail': {'code': 'lawyer_copilot_role_required'},
            },
          ),
        ),
        LawyerAiFailureKind.role,
      );
      expect(kind(ApiError(403, message: 'client_copilot_role_required')), LawyerAiFailureKind.role);
      expect(kind(ApiError(403, code: 'role_page_access_denied')), LawyerAiFailureKind.role);
      expect(kind(ApiError(403, message: 'Ruxsat yo\'q')), LawyerAiFailureKind.other);
      expect(
        kind(
          ApiError(
            402,
            data: const {
              'detail': {'code': 'feature_not_enabled'},
            },
          ),
        ),
        LawyerAiFailureKind.notEnabled,
      );
      expect(kind(ApiError(429)), LawyerAiFailureKind.rate);
      expect(kind(ApiError(422, code: 'ai_mode_invalid')), LawyerAiFailureKind.mode);
      expect(kind(ApiError(422, code: 'value_error')), LawyerAiFailureKind.other);
      expect(kind(ApiError(502)), LawyerAiFailureKind.failed);
      // Web `notFound`: tanlangan ish topilmadi — kontekstni uzib qayta urinish mumkin.
      expect(kind(ApiError(404)), LawyerAiFailureKind.notFound);
      expect(LawyerAiFailure.of(ApiError(404)).canRetry, isTrue);
      expect(kind(ApiError(422, code: 'ai_action_content_required')), LawyerAiFailureKind.content);
      expect(LawyerAiFailure.of(ApiError(422, code: 'ai_action_content_required')).canRetry, isFalse);
      expect(kind(StateError('x')), LawyerAiFailureKind.other);
    });

    test('402, role and mode cannot be retried', () {
      final q = LawyerAiFailure.of(ApiError(402));
      expect(q.kind, LawyerAiFailureKind.notEnabled);
      expect(q.canRetry, isFalse);
      expect(const LawyerAiFailure(LawyerAiFailureKind.role).canRetry, isFalse);
      expect(const LawyerAiFailure(LawyerAiFailureKind.mode).canRetry, isFalse);
      for (final k in [
        LawyerAiFailureKind.stopped,
        LawyerAiFailureKind.offline,
        LawyerAiFailureKind.timeout,
        LawyerAiFailureKind.rate,
        LawyerAiFailureKind.failed,
        LawyerAiFailureKind.other,
      ]) {
        expect(LawyerAiFailure(k).canRetry, isTrue, reason: '$k');
      }
    });
  });

  group('suggested prompts (web copilotPrompts)', () {
    test('home page: general prompts by backend tools (unknown — all)', () {
      expect(lawyerAiPrompts(), [LawyerAiPrompt.prioritize, LawyerAiPrompt.deadlines]);
      expect(lawyerAiPrompts(tools: const ['get_my_works']), [LawyerAiPrompt.prioritize]);
      expect(lawyerAiPrompts(tools: const ['get_deadlines']), [LawyerAiPrompt.prioritize, LawyerAiPrompt.deadlines]);
      expect(lawyerAiPrompts(tools: const ['search_lawyers']), isEmpty);
    });

    test('an order page with its order: work prompts only (general ones hidden)', () {
      expect(lawyerAiPrompts(surface: LawyerAiSurface.workDetail, hasEntity: true), [
        LawyerAiPrompt.summarizeRequest,
        LawyerAiPrompt.missingFacts,
        LawyerAiPrompt.workPlan,
        LawyerAiPrompt.scopeReview,
        LawyerAiPrompt.completionCheck,
        LawyerAiPrompt.clientReply,
      ]);
      // Vositasi yo'q savol (scopeReview, completionCheck — `get_work_context`) chiqmaydi.
      expect(lawyerAiPrompts(surface: LawyerAiSurface.workDetail, hasEntity: true, tools: const ['get_deadlines']), [
        LawyerAiPrompt.summarizeRequest,
        LawyerAiPrompt.missingFacts,
        LawyerAiPrompt.workPlan,
        LawyerAiPrompt.clientReply,
      ]);
    });

    test('context detached: the page keeps only general prompts, else the home ones', () {
      expect(lawyerAiPrompts(surface: LawyerAiSurface.documentRequest), [
        LawyerAiPrompt.prioritize,
        LawyerAiPrompt.deadlines,
      ]);
      // Ish sahifasida umumiy savol yo'q — bosh sahifaniki.
      expect(lawyerAiPrompts(surface: LawyerAiSurface.caseDetail), [
        LawyerAiPrompt.prioritize,
        LawyerAiPrompt.deadlines,
      ]);
      expect(lawyerAiPrompts(surface: LawyerAiSurface.caseDetail, hasEntity: true), [
        LawyerAiPrompt.factTimeline,
        LawyerAiPrompt.evidenceMap,
        LawyerAiPrompt.contradictions,
        LawyerAiPrompt.workPlan,
        LawyerAiPrompt.missingFacts,
        LawyerAiPrompt.handoffPack,
      ]);
      expect(lawyerAiPrompts(surface: LawyerAiSurface.workQueue), [
        LawyerAiPrompt.prioritize,
        LawyerAiPrompt.deadlines,
      ]);
      expect(lawyerAiPrompts(surface: LawyerAiSurface.chat, hasEntity: true), [
        LawyerAiPrompt.summarizeRequest,
        LawyerAiPrompt.missingFacts,
        LawyerAiPrompt.contradictions,
        LawyerAiPrompt.clientReply,
      ]);
    });

    test('every lawyer surface has a list', () {
      for (final s in LawyerAiSurface.values) {
        expect(lawyerAiSurfacePrompts[s], isNotEmpty, reason: '$s');
      }
    });
  });
}
