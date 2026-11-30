import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_request.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_errors.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_stage.dart';

DocRequest _req(Map<String, dynamic> j) => DocRequest.fromJson({'id': 'r', ...j});

/// Hali rasmiylashtirilmagan (sayt tomonida kutilayotgan) backend holatlari.
const _onHold = [
  'awaiting_payment',
  'payment_pending',
  'pending_payment',
  'payment_required',
  'payment_cancelled',
  'payment_rejected',
];

void main() {
  group('stageFor (view only)', () {
    test('visible lifecycle', () {
      expect(stageFor(_req({'status': 'ready_to_generate'})), DocStage.generating);
      expect(stageFor(_req({'status': 'open_pool'})), DocStage.lawyerReview);
      expect(stageFor(_req({'status': 'lawyer_review_requested'})), DocStage.lawyerReview);
      expect(stageFor(_req({'status': 'claimed'})), DocStage.claimed);
      expect(stageFor(_req({'status': 'lawyer_review'})), DocStage.claimed);
      expect(stageFor(_req({'status': 'in_review'})), DocStage.claimed);
      expect(stageFor(_req({'status': 'file_ready'})), DocStage.done);
      expect(stageFor(_req({'status': 'rated'})), DocStage.done);
      expect(stageFor(_req({'status': 'cancelled'})), DocStage.closed);
    });

    test('drafts and requests still waiting on the website are hidden', () {
      for (final s in ['', 'questionnaire', 'draft', ..._onHold, 'something_new']) {
        expect(stageFor(_req({'status': s})), DocStage.hidden, reason: s);
      }
      // Bayroq bilan — advokat kutilayotgan bo'lsa ham.
      expect(stageFor(_req({'status': 'open_pool', 'payment_required': true})), DocStage.hidden);
    });

    test('a settled request is being prepared', () {
      expect(stageFor(_req({'status': _onHold.first, 'paid': true})), DocStage.generating);
      expect(stageFor(_req({'status': _onHold.first, 'auto_confirm_payment': true})), DocStage.generating);
    });

    test('polling stages', () {
      expect(isPolledStage(DocStage.generating), isTrue);
      expect(isHumanWait(DocStage.claimed), isTrue);
      expect(isHumanWait(DocStage.lawyerReview), isTrue);
      expect(isPolledStage(DocStage.hidden), isFalse);
      expect(isPolledStage(DocStage.done), isFalse);
      expect(isPolledStage(DocStage.closed), isFalse);
    });
  });

  group('case kind and step (4-step track)', () {
    test('request page: every stage has one kind and one step', () {
      const want = {
        DocStage.hidden: (DocCaseKind.hidden, 0),
        DocStage.generating: (DocCaseKind.preparing, 3),
        DocStage.lawyerReview: (DocCaseKind.lawyerWait, 2),
        DocStage.claimed: (DocCaseKind.lawyerWork, 3),
        DocStage.done: (DocCaseKind.ready, 4),
        DocStage.closed: (DocCaseKind.closed, 0),
      };
      for (final stage in DocStage.values) {
        final kind = docKindOfStage(stage);
        expect((kind, docCaseStep(kind)), want[stage], reason: '$stage');
      }
    });

    test('list rows: status, file and hold flag', () {
      DocCaseKind k(String status, {bool file = false, bool held = false, bool lawyer = false}) =>
          docKindOfStatus(status: status, fileReady: file, held: held, lawyerFlow: lawyer);
      for (final s in ['', 'questionnaire', ..._onHold, 'something_new']) {
        expect(k(s), DocCaseKind.hidden, reason: s);
      }
      expect(k('open_pool', held: true), DocCaseKind.hidden);
      expect(k('ready_to_generate'), DocCaseKind.preparing);
      expect(k('open_pool'), DocCaseKind.lawyerWait);
      expect(k('claimed'), DocCaseKind.lawyerWork);
      expect(k('in_review'), DocCaseKind.lawyerWork);
      expect(k('file_ready'), DocCaseKind.ready);
      // Fayl tayyor bo'lsa — holatdan qat'i nazar tayyor (yopilgan bo'lsa ham).
      expect(k('closed', file: true), DocCaseKind.ready);
      expect(k('cancelled'), DocCaseKind.closed);
      expect(k('something_new', lawyer: true), DocCaseKind.lawyerWait);
    });

    test('docFlowVisible filters list rows', () {
      DocFlowItem row(Map<String, dynamic> j) => DocFlowItem.fromJson({'id': 'x', ...j});
      expect(docFlowVisible(row({'status': 'claimed'})), isTrue);
      expect(
        docFlowVisible(
          row({
            'status': 'questionnaire',
            'file': {'ready': true},
          }),
        ),
        isTrue,
        reason: 'a ready file is always shown',
      );
      expect(docFlowVisible(row({'status': 'questionnaire'})), isFalse);
      expect(docFlowVisible(row({'status': _onHold.first})), isFalse);
      expect(
        docFlowVisible(
          row({
            'status': 'open_pool',
            'payment_gate': {'status': 'pending'},
          }),
        ),
        isFalse,
      );
    });

    test('finished kinds', () {
      expect(
        [
          for (final k in DocCaseKind.values)
            if (docFinished(k)) k,
        ],
        [DocCaseKind.ready, DocCaseKind.closed],
      );
    });
  });

  test('isDocFeatureOff: any 402, nothing else', () {
    expect(isDocFeatureOff(ApiError(402, code: 'feature_limit_exhausted')), isTrue);
    expect(isDocFeatureOff(ApiError(402)), isTrue);
    expect(isDocFeatureOff(ApiError(403)), isFalse);
    expect(isDocFeatureOff(Exception('x')), isFalse);
  });
}
