import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/doc_title.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/decline_reasons.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_meeting_button.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';

SellerOrder _order(Map<String, dynamic> j) => SellerOrder.fromJson({'id': 'o', ...j});

SessionState _session({
  List<String> hidden = const [],
  bool acceptOrders = true,
  bool limited = false,
  PolicyStatus status = PolicyStatus.ready,
}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': 'u-1', 'role': 'advokat'}),
  policy: RolePolicyState(status, RolePolicy.fromJson({'hidden_page_ids': hidden})),
  seller: SellerAccess.fromJson({
    'limited_access': limited,
    'available_actions': {'accept_orders': acceptOrders},
  }),
);

void main() {
  group('marketPhaseOf / marketStageOf', () {
    test('asosiy holatlar', () {
      expect(marketPhaseOf(_order({'status': 'refunded'})), MarketPhase.cancelled);
      expect(marketPhaseOf(_order({'status': 'done', 'rating': 5})), MarketPhase.rated);
      expect(marketPhaseOf(_order({'status': 'closed'})), MarketPhase.completed);
      expect(marketPhaseOf(_order({'status': 'cancellation_review'})), MarketPhase.review);
      expect(marketPhaseOf(_order({'status': 'paid', 'started_at': '2026-11-13T10:00:00Z'})), MarketPhase.inProgress);
      expect(marketPhaseOf(_order({'status': 'accepted', 'payment_status': 'pending'})), MarketPhase.pending);
      expect(marketPhaseOf(_order({'status': 'paid', 'payment_status': 'paid'})), MarketPhase.ready);
      expect(marketStageOf(_order({'status': 'pending_payment'})), MarketStage.pending);
      expect(marketStageOf(_order({'status': 'waiting_payment', 'payment_status': 'paid'})), MarketStage.active);
    });

    test('awaitingSeller: biriktirish holati tasdiqdan ustun', () {
      expect(
        awaitingSeller(
          _order({
            'status': 'paid',
            'payment_status': 'paid',
            'details': {'assignment_status': 'waiting_seller_acceptance'},
          }),
        ),
        isTrue,
      );
      expect(awaitingSeller(_order({'status': 'assigned', 'payment_status': 'paid'})), isFalse);
      expect(awaitingSeller(_order({'status': 'seller_assigned'})), isTrue);
      expect(
        awaitingSeller(
          _order({
            'status': 'accepted',
            'payment': {'target_type': 'marketplace_advance', 'status': 'awaiting_seller_acceptance'},
          }),
        ),
        isTrue,
      );
    });
  });

  group('SellerOrderView', () {
    test('biriktirish: javob paneli, chat yo\'q', () {
      final v = SellerOrderView(_order({'status': 'sent_to_seller'}));
      expect(v.phase, MarketPhase.pending);
      expect(v.showAssignment, isTrue);
      expect(v.showCancellationSection, isFalse);
      expect(v.chat, isEmpty);
    });

    test('ishga tayyor: boshlash, bekor qilishni so\'rash', () {
      final v = SellerOrderView(
        _order({
          'status': 'paid',
          'payment_status': 'paid',
          'service_id': 's-1',
          'can_start': true,
          'start_url': '/marketplace/orders/o/start',
          'complete_url': '/marketplace/orders/o/complete-v2',
        }),
      );
      expect(v.phase, MarketPhase.ready);
      expect(v.showStart, isTrue);
      expect(v.canComplete, isFalse, reason: 'bayroqsiz: boshlash mumkin bo\'lsa yakunlash yo\'q');
      expect(v.canAskCancellation, isTrue);
      expect(v.showChecklist, isFalse);
    });

    test('ish jarayonida: nazorat ro\'yxati tahrirlanadi, yakunlash ochiq', () {
      final v = SellerOrderView(
        _order({
          'status': 'in_progress',
          'payment_status': 'paid',
          'complete_url': '/marketplace/orders/o/complete-v2',
          'secure_chat_room_id': 'r',
          'can_start_chat': true,
          'can_cancel': true,
          'cancel_url': '/marketplace/me/orders/o/cancel',
        }),
      );
      expect(v.showChecklist, isTrue);
      expect(v.checklistEditable, isTrue);
      expect(v.canComplete, isTrue);
      expect(v.chat, 'open');
      expect(v.canCancel, isTrue);
    });

    test('ko\'rib chiqish, yakunlangan va qaror kutilmoqda', () {
      final review = SellerOrderView(
        _order({
          'status': 'cancellation_review',
          'cancellation_review': {'id': 'c', 'status': 'open'},
        }),
      );
      expect(review.reviewPending, isTrue);
      expect(review.canAskCancellation, isFalse);
      expect(review.checklistEditable, isFalse);
      final done = SellerOrderView(
        _order({'status': 'completed', 'result_text': 'Natija', 'secure_chat_room_id': 'r'}),
      );
      expect(done.showResult, isTrue);
      expect(done.chat, 'view');
      expect(done.canComplete, isFalse);
      final resolution = SellerOrderView(
        _order({'status': 'resolution_required', 'can_start': true, 'start_url': '/x'}),
      );
      expect(resolution.resolutionRequired, isTrue);
      expect(resolution.showStart, isFalse);
      expect(resolution.showCancellationSection, isFalse);
    });
  });

  test('workErrorCodes: external_seller_* codes read through errorText; DocMeetingButton refusal check', () {
    final l = lookupAppLocalizations(const Locale('uz'));
    final codes = workErrorCodes(l);
    for (final code in workCommonErrorCodes) {
      expect(codes[code], errorTextFor(l, l.localeName, ApiError(403, code: code)), reason: code);
      expect(codes[code], isNot(l.commonForbidden), reason: '$code: umumiy "ruxsat yo\'q" emas');
    }
    expect(isExternalSellerRefusal(ApiError(403, code: 'external_seller_call_requires_paid_order')), isTrue);
    expect(isExternalSellerRefusal(ApiError(403, data: const {'code': 'external_seller_invite_forbidden'})), isTrue);
    expect(isExternalSellerRefusal(ApiError(403, code: 'forbidden')), isFalse);
    expect(isExternalSellerRefusal(ApiError(422, code: 'external_seller_call_requires_paid_order')), isFalse);
    expect(isExternalSellerRefusal(Exception('x')), isFalse);
  });

  group('visibleWorkSections', () {
    test('oddiy advokat: yashirin sahifalar ko\'rinmaydi', () {
      final s = _session(hidden: const ['urgent_jobs', 'lawyer_document_requests', 'lawyer_works', 'opportunities']);
      expect(visibleWorkSections(s), [WorkSection.orders]);
      expect(casesVisible(s), isFalse);
      // GET /orders umumiy yo'l: biriktirishlar baribir qo'shiladi (web kabi).
      expect(canDiscoverAssignments(s), isTrue);
      expect(canAnswerAssignments(s), isTrue);
      expect(canAnswerOffers(s), isFalse);
    });

    test('hammasi ochiq; accept_orders yo\'q bo\'lsa takliflar yo\'q', () {
      expect(visibleWorkSections(_session()), WorkSection.values);
      expect(visibleWorkSections(_session(acceptOrders: false)), [
        WorkSection.orders,
        WorkSection.urgent,
        WorkSection.documents,
      ]);
      expect(canAnswerOffers(_session(acceptOrders: false)), isFalse);
    });

    test('cheklangan kabinet va yuklanayotgan siyosat', () {
      expect(visibleWorkSections(_session(limited: true)), isEmpty);
      expect(canDiscoverAssignments(_session(limited: true)), isFalse);
      expect(canAnswerAssignments(_session(acceptOrders: false)), isFalse);
      expect(visibleWorkSections(_session(status: PolicyStatus.loading)), [WorkSection.orders]);
    });

    test('rad etish sabablari', () {
      expect(DeclineReasons.codes.first, 'capacity_or_conflict');
      expect(DeclineReasons.codes, contains(DeclineReasons.initial));
      expect(DeclineReasons.needsNote('other'), isTrue);
      expect(DeclineReasons.needsNote('busy'), isFalse);
    });
  });

  group('WorkEvents', () {
    test('marketplace hodisalari va buyurtmaga tegishlilik', () {
      final ev = {
        'event': 'marketplace.checklist_updated',
        'data': {'order_id': 'o-1'},
      };
      expect(WorkEvents.isMarketplace(ev), isTrue);
      expect(WorkEvents.concernsOrder(ev, orderId: 'o-1'), isTrue);
      expect(WorkEvents.concernsOrder(ev, orderId: 'o-2'), isFalse);
      final byRoom = {
        'event': 'marketplace.order_started',
        'payload': {
          'chat': {'room_id': 'r-1'},
        },
      };
      expect(WorkEvents.concernsOrder(byRoom, orderId: 'x', roomId: 'r-1'), isTrue);
      final notice = {
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'payment_paid', 'target_type': 'marketplace_order', 'target_id': 'o-9'},
        },
      };
      expect(WorkEvents.concernsOrder(notice, orderId: 'o-9'), isTrue);
      expect(WorkEvents.isMarketplace({'event': 'secure_chat.message_created'}), isFalse);
      expect(WorkEvents.roomChanged({'event': 'secure_chat.read_only', 'room_id': 'r'}, 'r'), isTrue);
    });

    test('Tezkor va hujjat hodisalari', () {
      expect(WorkEvents.isUrgent({'event': 'urgent_advokat.meeting_created'}), isTrue);
      expect(WorkEvents.isDocPool({'event': 'document_request.pool_removed'}), isTrue);
      expect(WorkEvents.isDocMine({'event': 'document_request.completed'}), isTrue);
      expect(WorkEvents.concernsDocRecord({'event': 'document_request.claimed', 'record_id': 'a'}, 'a'), isTrue);
      expect(WorkEvents.concernsDocRecord({'event': 'document_request.claimed', 'record_id': 'b'}, 'a'), isFalse);
      expect(WorkEvents.concernsDocRecord({'event': 'document_request.sent'}, 'a'), isTrue);
    });
  });

  group('work_paths', () {
    test('workActionPath: faqat marketplace/call-center, oxiri tekshiriladi', () {
      expect(
        workActionPath('https://x.uz/marketplace/orders/1/start?a=1', '/f', allow: WorkActionTail.start),
        '/marketplace/orders/1/start',
      );
      expect(workActionPath('/api/backend/marketplace/orders/1/checklist', '/f'), '/marketplace/orders/1/checklist');
      expect(workActionPath('/admin/x/start', '/f', allow: WorkActionTail.start), '/f');
      expect(workActionPath('/marketplace/../x', '/f'), '/f');
      expect(workActionPath('/marketplace/orders/1/other', '/f', allow: WorkActionTail.complete), '/f');
      expect(workActionPath(null, '/f'), '/f');
    });

    test('workBackendPath: Bearer faqat o\'z backendga', () {
      const base = 'https://lexgo.api.cognilabs.org';
      expect(workBackendPath('/secure-chats/r/messages/m/file', apiBase: base), '/secure-chats/r/messages/m/file');
      expect(workBackendPath('$base/files/a?x=1', apiBase: base), '/files/a?x=1');
      expect(workBackendPath('https://evil.example/files/a', apiBase: base), isNull);
      expect(workBackendPath('//evil.example/a', apiBase: base), isNull);
      expect(workBackendPath('/a/../b', apiBase: base), isNull);
      expect(workBackendPath('/api/backend/files/x', apiBase: base), '/files/x');
      expect(workPathOr('', '/fallback'), '/fallback');
    });

    test('workUploadPath', () {
      expect(workUploadPath('https://h/secure-chats/r1/messages/upload'), '/secure-chats/r1/messages/upload');
      expect(workUploadPath('/x%2e/y'), '');
      expect(workUploadPath(3), '');
    });
  });

  test('cleanDocTitle / cleanDocText', () {
    expect(cleanDocTitle('  _Ijara  shartnomasi.docx '), 'Ijara shartnomasi');
    expect(cleanDocTitle('Ariza.'), 'Ariza');
    expect(cleanDocTitle('va h.k.'), 'va h.k.');
    expect(cleanDocTitle('123e4567-e89b-12d3-a456-426614174000'), isEmpty);
    expect(cleanDocTitle('Cуд мажлиси'), 'Суд мажлиси');
    expect(cleanDocText('_Matn.  '), 'Matn.');
  });
}
