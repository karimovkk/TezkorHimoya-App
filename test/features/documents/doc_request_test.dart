import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_contract_file.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_rating.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_request.dart';

void main() {
  group('DocRequest', () {
    test('reads a full GET /document-requests/{id} row', () {
      final r = DocRequest.fromJson({
        'id': '1da1b8d2-0f3c-4a51-9a52-7c1e0d3f1a11',
        'status': 'claimed',
        'template_id': 'ffe7690d-7b45-453d-b71f-ef15436eb283',
        'title': '_Ариза.docx',
        'work_id': 'LGD-20260928-F9D03095',
        'requested_document_type': 'Ijara shartnomasi',
        'assigned_lawyer': {'full_name': 'Advokat Aliyev'},
        'lawyer_request_active': true,
        'contract_file': {
          'id': 'f-1',
          'file_name': 'ariza.pdf',
          'file_base64': 'JVBERi0x',
          'download_url': '/files/f-1',
        },
        'rating_deadline_at': '2026-11-13T10:15:00Z',
        'rating_available': true,
        'rating_submitted': false,
        'rating_remaining_seconds': 600,
        'created_at': '2026-11-13 10:00:00',
      });
      expect(r.id, '1da1b8d2-0f3c-4a51-9a52-7c1e0d3f1a11');
      expect(r.status, 'claimed');
      expect(r.templateId, 'ffe7690d-7b45-453d-b71f-ef15436eb283');
      expect(r.title, 'Ариза');
      expect(r.requestedDocumentType, 'Ijara shartnomasi');
      expect(r.workId, 'LGD-20260928-F9D03095');
      expect(r.assignedLawyerName, 'Advokat Aliyev');
      expect(r.lawyerRequestActive, isTrue);
      expect(r.contractFile?.mimeType, 'application/pdf');
      expect(r.rating.isOpen, isTrue);
      expect(r.rating.remainingSeconds, 600);
      expect(r.createdAt, DateTime.utc(2026, 11, 13, 10));
      expect((r.held, r.cleared), (false, false));
    });

    test('fallback keys: templateId, lawyer_request', () {
      final a = DocRequest.fromJson({
        'id': 'r2',
        'templateId': 'tpl-2',
        'lawyer_request': {
          'work_id': 'LGD-1',
          'assigned_lawyer': {'name': 'Karimov'},
        },
      });
      expect(a.templateId, 'tpl-2');
      expect(a.workId, 'LGD-1');
      expect(a.assignedLawyerName, 'Karimov');
      expect(a.contractFile, isNull);

      final b = DocRequest.fromJson({'id': 'r3', 'assigned_lawyer_name': 'Olimov'});
      expect(b.assignedLawyerName, 'Olimov');
    });

    test('backend flags decide only whether the request is shown', () {
      expect(DocRequest.fromJson({'payment_required': true}).held, isTrue);
      expect(
        DocRequest.fromJson({
          'payment_gate': {'status': 'pending'},
        }).held,
        isTrue,
      );
      expect(DocRequest.fromJson({'paid': true}).cleared, isTrue);
      expect(DocRequest.fromJson({'requires_payment': false}).cleared, isTrue);
      expect(DocRequest.fromJson({'auto_confirm_payment': true}).cleared, isTrue);
      expect(DocRequest.fromJson({}).cleared, isFalse);
    });
  });

  test('DocRating: nested shape wins over flat keys', () {
    final nested = DocRating.fromJson(
      {
        'deadline_at': '2026-11-13T10:15:00Z',
        'available': true,
        'submitted': true,
        'value': {'rating': 4},
      },
      {'rating_available': false},
    );
    expect(nested.available, isTrue);
    expect(nested.submitted, isTrue);
    expect(nested.value, 4);
    expect(nested.isOpen, isFalse);
    final flat = DocRating.fromJson(5, {'rating': 5, 'rating_closed_reason': 'expired'});
    expect(flat.value, 5);
    expect(flat.closedReason, 'expired');
    expect(flat.available, isFalse);
  });

  test('DocContractFile guesses the mime type from the name', () {
    expect(DocContractFile.tryParse(null), isNull);
    final f = DocContractFile.tryParse({'file_name': 'shartnoma.docx', 'inline_url': '/i'})!;
    expect(f.mimeType, contains('wordprocessingml'));
    expect(f.inlineUrl, '/i');
  });
}
