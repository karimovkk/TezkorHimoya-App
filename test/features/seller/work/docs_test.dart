import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/editor_source.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_claim_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_delivery_result.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_editor_session.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_final_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_template_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';

import 'work_fakes.dart';

void main() {
  test('DocPoolItem.fromJson: shablon nomi, yashirin telefon, standart claim_url', () {
    final p = DocPoolItem.fromJson({
      'id': 'dr-1',
      'status': 'open_pool',
      'template': {'title': '_Ishonchnoma.docx'},
      'requested_document_type': 'Ariza',
      'requested_document_type_is_custom': true,
      'flow': 'template_lawyer_assisted',
      'client': {'name': 'Olimova S.', 'phone': '+998907770011'},
      'client_phone_visible': false,
      'service': {'name': 'Hujjat tayyorlash.'},
      'need': 'Notarial ishonchnoma',
      'created_at': '2026-11-13T06:00:00Z',
    });
    expect(p.title, 'Ishonchnoma');
    expect(p.requestedDocumentType, 'Ariza');
    expect(p.requestedDocumentTypeIsCustom, isTrue);
    expect(p.flow, 'template_lawyer_assisted');
    expect(p.clientName, 'Olimova S.');
    expect(p.clientPhone, isEmpty);
    expect(p.serviceName, 'Hujjat tayyorlash');
    expect(p.claimUrl, '/call-center/document-requests/dr-1/claim');
    expect(p.canClaim, isTrue);
    expect(DocPoolItem.fromJson({'id': 'x', 'status': 'claimed', 'claim_url': '/c'}).canClaim, isFalse);
    expect(DocPoolItem.fromJson({'id': 'x', 'status': 'claimed', 'can_claim': true}).canClaim, isTrue);
  });

  test('LawyerDocRequest.fromJson: lawyer_request o\'rami va ichki so\'rov', () {
    final r = LawyerDocRequest.fromJson({
      'flow': 'custom_from_scratch',
      'lawyer_request': {
        'id': 'lr-1',
        'status': 'claimed',
        'need': 'Da\'vo arizasi',
        'title': 'Da\'vo.docx',
        'client': {'name': 'Mijoz', 'phone': '+998901234567', 'phone_visible': true},
        'service': {'id': 's-1', 'name': 'Ariza'},
        'template': {'id': 't-1', 'name': 'Shablon'},
        'answers': {'claimant': 'A', 'amount': 1000},
        'template_file': {'has_file': true, 'file_name': 'tpl.docx', 'inline_url': '/files/tpl'},
        'editor_url': '/lawyers/me/document-requests/lr-1/editor',
        'meeting_url': '/lawyers/me/document-requests/lr-1/meeting',
        'assigned_lawyer': {'first_name': 'Ali', 'last_name': 'Valiyev'},
        'secure_chat_room': {'room_id': 'room-d1'},
        'editor_block_reason': '',
      },
      'request': {
        'id': 'doc-1',
        'status': 'in_review',
        'work_id': 'LGD-20260928-F9D03095',
        'contract_file': {'file_name': 'final.docx', 'download_url': '/document-requests/doc-1/file'},
        'system_editor_supported': false,
        'editor_block_reason': 'Fayl buzilgan',
      },
    });
    expect(r.id, 'lr-1');
    expect(r.flow, 'custom_from_scratch');
    expect(r.status, 'claimed');
    expect(r.poolFlow, isTrue);
    expect(r.title, "Da'vo");
    expect(r.clientPhone, '+998901234567');
    expect(r.serviceName, 'Ariza');
    expect(r.serviceId, 's-1');
    expect(r.templateName, 'Shablon');
    expect(r.answers['amount'], 1000);
    expect(r.templateFile!.url, '/files/tpl');
    expect(r.fulfillFileUrl, '/lawyers/me/document-requests/lr-1/fulfill-file');
    expect(r.meetingUrl, '/lawyers/me/document-requests/lr-1/meeting');
    expect(r.canClaim, isFalse);
    expect(r.canOpenEditor, isTrue);
    expect(r.assignedLawyerName, 'Ali Valiyev');
    expect(r.secureChatRoomId, 'room-d1');
    expect(r.requestId, 'doc-1');
    expect(r.requestStatus, 'in_review');
    expect(r.requestWorkId, 'LGD-20260928-F9D03095');
    expect(r.finalFile!.fileName, 'final.docx');
    expect(r.editorBlockReason, 'Fayl buzilgan');
    expect(r.systemEditorSupported, isFalse);
  });

  test('LawyerDocRequest: tekis qator va eski holat', () {
    final r = LawyerDocRequest.fromJson({
      'id': 'lr-2',
      'status': 'assigned',
      'client_name': 'Tekis',
      'client_phone': '+998901110000',
      'fulfill_file_url': '/custom/fulfill',
      'secure_chat_room_id': 'room-2',
      'can_open_editor': false,
    });
    expect(r.poolFlow, isFalse);
    expect(r.clientName, 'Tekis');
    expect(r.fulfillFileUrl, '/custom/fulfill');
    expect(r.secureChatRoomId, 'room-2');
    expect(r.canOpenEditor, isFalse);
    expect(r.requestId, 'lr-2', reason: "ichki so'rov yo'q — qatorning o'zi");
  });

  test('DocTemplateFile va DocFinalFile', () {
    expect(DocTemplateFile.tryParse({'file_name': 'x'}), isNull);
    final t = DocTemplateFile.tryParse({'has_file': 'true', 'download_url': '/d', 'inline_url': '/i'})!;
    expect(t.hasFile, isTrue);
    expect(t.url, '/d');
    expect(DocFinalFile.tryParse({'file_name': 'havolasiz'}), isNull);
    expect(DocFinalFile.tryParse({'inline_url': '/i', 'format': 'pdf'})!.url, '/i');
  });

  test('DocEditorSession: yo\'llar yozuv id dan yasaladi', () {
    final s = DocEditorSession.fromJson({
      'session_id': 'ss',
      'onlyoffice': {'document_server_url': 'https://oo'},
    }, fallbackRecordId: 'lr-1');
    expect(s.recordId, 'lr-1');
    expect(s.configured, isTrue);
    expect(s.fileUrl, '/lawyers/me/document-requests/lr-1/editor/file');
    expect(s.draftUrl, '/lawyers/me/document-requests/lr-1/editor/draft');
    expect(s.finalizeUrl, '/lawyers/me/document-requests/lr-1/editor/finalize');
    final own = DocEditorSession.fromJson({
      'record_id': 'lr-9',
      'onlyoffice': {'configured': false, 'document_server_url': 'https://oo'},
      'file': {'download_url': '/f'},
      'draft_url': '/d',
      'finalize_url': '/fin',
    });
    expect(own.configured, isFalse);
    expect(own.fileUrl, '/f');
    expect(own.draftUrl, '/d');
    expect(own.finalizeUrl, '/fin');
  });

  test('DocClaimResult: yozuv id javobdan yoki yo\'ldan', () {
    final r = DocClaimResult.fromJson({
      'document_request': {'status': 'claimed'},
      'lawyer_request': {'id': 'lr-5', 'status': 'claimed'},
      'secure_chat_room': {'id': 'room-5'},
      'next_action': 'open_editor',
    });
    expect(r.recordId, 'lr-5');
    expect(r.secureChatRoomId, 'room-5');
    expect(r.nextAction, 'open_editor');
    expect(DocClaimResult.fromJson({}, claimUrl: '/call-center/document-requests/abc/claim').recordId, 'abc');
  });

  test('DocDeliveryResult: yakunlash va DOCX yuklash javoblari', () {
    final f = DocDeliveryResult.fromJson({
      'request': {'status': 'file_ready'},
      'lawyer_request': {'status': 'completed'},
      'file': {'download_url': '/x', 'format': 'docx'},
    });
    expect(f.delivered, isTrue);
    expect(f.file!.format, 'docx');
    final legacy = DocDeliveryResult.fromJson({
      'request': {'status': 'file_ready', 'contract_id': 'c1'},
    });
    expect(legacy.delivered, isTrue);
    expect(legacy.file, isNull);
  });

  group('DocRules', () {
    LawyerDocRequest r(Map<String, dynamic> j) => LawyerDocRequest.fromJson({'id': 'x', ...j});

    test('statusOf va opens', () {
      expect(DocRules.statusOf(DocTab.progress), 'claimed');
      expect(DocRules.statusOf(DocTab.done), 'completed');
      expect(DocRules.statusOf(DocTab.assigned), isNull);
      expect(DocRules.opens(r({'status': 'new_legacy'})), isTrue);
      expect(DocRules.opens(r({'status': 'claimed'})), isTrue);
      expect(DocRules.opens(r({'status': 'claimed', 'can_open_editor': false})), isFalse);
      expect(DocRules.opens(r({'status': 'completed'})), isTrue);
    });

    test('blocked va badge', () {
      expect(DocRules.blocked(r({'status': 'claimed', 'can_open_editor': false})), isTrue);
      expect(DocRules.blocked(r({'status': 'completed'})), isFalse);
      expect(DocRules.blocked(r({'status': 'open_pool'})), isFalse);
      expect(DocRules.badge(r({'status': 'claimed'})), 'taken');
      expect(DocRules.badge(r({'status': 'claimed'}), touched: true), 'progress');
      expect(
        DocRules.badge(
          r({
            'status': 'claimed',
            'request': {'status': 'file_ready'},
          }),
        ),
        'ready',
      );
      expect(DocRules.badge(r({'status': 'claimed'}), delivered: true), 'sent');
      expect(DocRules.badge(r({'status': 'open_pool'})), 'new');
    });

    test('isDocx', () {
      expect(DocRules.isDocx('Ariza.DOCX'), isTrue);
      expect(DocRules.isDocx('ariza.doc'), isFalse);
    });
  });

  group('2026-11-23', () {
    test('24 h waiting: only an open pool request older than a day', () {
      final now = DateTime.utc(2026, 11, 23, 12);
      expect(DocRules.late('open_pool', now.subtract(const Duration(hours: 25)), now: now), isTrue);
      expect(DocRules.late('open_pool', now.subtract(const Duration(hours: 23)), now: now), isFalse);
      expect(DocRules.late('claimed', now.subtract(const Duration(days: 3)), now: now), isFalse);
      expect(DocRules.late('open_pool', null, now: now), isFalse);
    });

    test('filter rows: work type, document type (exact), period, search', () {
      final pool = DocPoolItem.fromJson({
        'id': 'p1',
        'status': 'open_pool',
        'title': 'Ijara shartnomasi',
        'flow': 'template_lawyer_assisted',
        'requested_document_type': ' Uy ijarasi ',
        'client': {'name': 'Gulnora'},
        'service': {'title': 'Hujjat tayyorlash'},
        'need': 'Depozit bandi kerak',
        'created_at': DateTime.now().toUtc().subtract(const Duration(days: 2)).toIso8601String(),
      });
      final row = DocFilterRow.pool(pool);
      expect(DocRules.passes(row), isTrue);
      expect(DocRules.passes(row, flow: 'custom_from_scratch'), isFalse);
      expect(DocRules.passes(row, docType: 'Uy ijarasi'), isTrue);
      expect(DocRules.passes(row, docType: 'Uy'), isFalse, reason: 'exact type');
      expect(DocRules.passes(row, period: WorkPeriod.today), isFalse);
      expect(DocRules.passes(row, period: WorkPeriod.week), isTrue);
      expect(DocRules.passes(row, query: 'gulnora depozit'), isTrue);
      expect(DocRules.passes(row, query: 'aliment'), isFalse);
      final mine = DocFilterRow.mine(
        LawyerDocRequest.fromJson({
          'id': 'r',
          'template': {'title': 'Shablon nomi'},
        }),
      );
      expect(mine.title, 'Shablon nomi');
    });

    test('EditorSources.fromJson: available by default, unavailable hidden, fallback keys', () {
      final s = EditorSources.fromJson({
        'current_source': 'template',
        'items': [
          {'source_type': 'template', 'title': 'Shablon'},
          {'source_type': 'ai_draft', 'available': false, 'reason': 'AI loyiha buyurtma qilinmagan'},
          {'source_type': 'attachment', 'attachment_id': 'a1', 'description': 'Mijoz fayli'},
          {'title': 'turi yo\'q'},
        ],
      }, recordId: 'r1');
      expect(s.recordId, 'r1');
      expect(s.currentSource, 'template');
      expect(s.options, hasLength(4));
      expect(s.options[1].available, isFalse);
      expect(s.options[1].note, 'AI loyiha buyurtma qilinmagan');
      expect(s.options[2].note, 'Mijoz fayli');
      expect(s.available.map((o) => o.key), ['template:', 'attachment:a1']);
      expect(EditorSources.fromJson(null, recordId: 'r', fallbackCurrent: 'blank').currentSource, 'blank');
    });

    test('repository: 409 with claim_url → claim first; pick and upload bodies', () async {
      const base = '/lawyers/me/document-requests/r1/editor';
      var claimed = false;
      final api = FakeWorkApi({
        'GET $base/sources': (_, _) {
          if (!claimed) {
            throw ApiError.fromResponse(409, {
              'detail': {'message': 'olish kerak', 'claim_url': '/call-center/document-requests/r1/claim'},
            });
          }
          return {'options': []};
        },
        'POST $base/source': (body, _) => {'record_id': 'r1'},
        'UPLOAD POST $base/source-upload': (fields, _) => {'current_source': 'attachment'},
      });
      final c = ProviderContainer(retry: (_, _) => null, overrides: workOverrides(api));
      addTearDown(c.dispose);
      final repo = c.read(editorSourcesRepositoryProvider);
      await expectLater(
        repo.sources('r1'),
        throwsA(isA<DocClaimNeeded>().having((e) => e.claimUrl, 'claim', '/call-center/document-requests/r1/claim')),
      );
      claimed = true;
      expect((await repo.sources('r1')).options, isEmpty);
      final picked = await repo.pick(
        'r1',
        const EditorSource(sourceType: 'attachment', attachmentId: 'a9', title: '', available: true, note: ''),
      );
      expect(api.bodies['POST $base/source'], {'source_type': 'attachment', 'attachment_id': 'a9'});
      expect(picked.currentSource, 'attachment', reason: 'falls back to the picked type');
      await repo.pick(
        'r1',
        const EditorSource(sourceType: 'blank', attachmentId: '', title: '', available: true, note: ''),
      );
      expect(api.bodies['POST $base/source'], {'source_type': 'blank'});
      final up = await repo.upload('r1', const WorkUpload(name: 'mening.docx', size: 3, bytes: [1, 2, 3]));
      expect(api.uploads.single.path, '$base/source-upload');
      expect(up.currentSource, 'attachment');
    });
  });
}
