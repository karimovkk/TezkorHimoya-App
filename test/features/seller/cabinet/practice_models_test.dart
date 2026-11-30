import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/advocate_practice.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_rules.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_evidence.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/license_fields.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_status.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/practice_suspension.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

void main() {
  group('AdvocatePractice', () {
    test('reads practice with suspensions and latest verification', () {
      final p = AdvocatePractice.fromJson({
        'seller_user_id': 'u1',
        'status_started_at': '2017-05-12T00:00:00Z',
        'verification_status': 'changes_requested',
        'verified_at': null,
        'active_experience_days': 3050,
        'active_experience_years': '8.36',
        'suspended_days': 45,
        'suspensions': [
          {'id': 's1', 'started_at': '2020-01-01', 'ended_at': '2020-02-15', 'reason': 'Ta\'til', 'days': 45, 'evidence_ids': ['e1']},
          {'id': 's2', 'started_at': ''},
        ],
        'certificate_number': 'AG-1234',
        'issuing_authority': 'Adliya vazirligi',
        'latest_verification': {'id': 'v7', 'status': 'changes_requested', 'reason': 'Sana noto\'g\'ri', 'version': 2},
        'legal_basis': {'text': 'Advokatura to\'g\'risidagi qonun', 'suspension_excluded': true},
      });
      expect(p.statusStartedAt, '2017-05-12');
      expect(p.verification, PracticeStatus.changesRequested);
      expect(p.activeYears, 8.36);
      expect(p.suspensions, hasLength(1));
      expect(p.suspensions.first.endedAt, '2020-02-15');
      expect(p.latestId, 'v7');
      expect(p.latestReason, 'Sana noto\'g\'ri');
      expect(p.resubmitSourceId, 'v7');
      expect(p.needsAction, isTrue);
      expect(p.suspensionExcluded, isTrue);
      expect(p.legalBasis, isNotEmpty);
    });

    test('empty answer means not submitted', () {
      final p = AdvocatePractice.fromJson({});
      expect(p.verification, PracticeStatus.notSubmitted);
      expect(p.activeYears, isNull);
      expect(p.resubmitSourceId, isNull);
      expect(p.latestStatus, '');
      expect(p.needsAction, isTrue);
      expect(p.pending, isFalse);
    });

    test('approved does not resubmit with source', () {
      final p = AdvocatePractice.fromJson({
        'verification_status': 'approved',
        'latest_verification': {'id': 'v1', 'status': 'approved'},
      });
      expect(p.approved, isTrue);
      expect(p.resubmitSourceId, isNull);
      expect(p.needsAction, isFalse);
    });
  });

  test('PracticeStatus maps unknown values to other', () {
    expect(PracticeStatus.of('weird'), PracticeStatus.other);
    expect(PracticeStatus.of(' '), PracticeStatus.notSubmitted);
    expect(PracticeStatus.of('pending_review'), PracticeStatus.pendingReview);
  });

  test('PracticeSuspension without start is dropped', () {
    expect(PracticeSuspension.fromJson({'id': 'x'}), isNull);
    expect(PracticeSuspension.fromJson({'started_at': '2021-03-01T00:00:00Z'})!.endedAt, '');
  });

  group('EvidenceRules', () {
    final rules = EvidenceRules.fromJson({
      'required': true,
      'min_files': 1,
      'max_files': 3,
      'max_file_size_bytes': 10485760,
      'allowed_mime_types': ['Application/PDF', 'image/jpeg'],
      'allowed_extensions': ['.PDF', 'jpg', '.jpeg'],
    });

    test('reads config.evidence', () {
      expect(rules.required, isTrue);
      expect(rules.maxFiles, 3);
      expect(rules.mimeTypes, ['application/pdf', 'image/jpeg']);
      expect(rules.extensions, ['pdf', 'jpg', 'jpeg']);
    });

    test('checks extension and size before upload', () {
      expect(rules.issueOf(const UploadFile(name: 'guvohnoma.PDF', size: 1000)), isNull);
      expect(rules.issueOf(const UploadFile(name: 'scan.png', size: 1000)), 'type');
      expect(rules.issueOf(const UploadFile(name: 'scan.pdf', size: 20 * 1024 * 1024)), 'size');
      expect(EvidenceRules.fromJson(null).issueOf(const UploadFile(name: 'x', size: 1)), isNull);
    });
  });

  test('EvidenceFile list drops items without id', () {
    final list = EvidenceFile.listOfJson([
      {'id': 'e1', 'file_name': 'qaror.pdf', 'mime_type': 'application/pdf', 'size': 2048, 'download_url': '/marketplace/achievements/evidence/e1'},
      {'file_name': 'no-id.pdf'},
    ]);
    expect(list, hasLength(1));
    expect(list.first.size, 2048);
    expect(list.first.downloadUrl, '/marketplace/achievements/evidence/e1');
  });

  group('License', () {
    test('LicenseEvidence reads extracted fields and download path', () {
      final ev = LicenseEvidence.fromJson({
        'id': 'ev 1',
        'status': 'analyzed',
        'file_name': 'guvohnoma.pdf',
        'extracted_fields': {
          'holder_name': 'Aliyev Vali',
          'certificate_number': '00123',
          'license_number': 'L-9',
          'issuing_authority': 'Adliya',
          'advocate_status_started_at': '2017-05-12T00:00:00Z',
        },
      });
      expect(ev.state, LicenseEvidence.analyzed);
      expect(ev.reading, isFalse);
      expect(ev.suggested.statusStartedAt, '2017-05-12');
      expect(ev.downloadPath, '/marketplace/advocate-license/evidence/ev%201/download');
      expect(LicenseEvidence.fromJson({'status': 'queued'}).state, LicenseEvidence.other);
      expect(LicenseEvidence.fromJson({'status': 'processing'}).reading, isTrue);
    });

    test('LicenseFields issue order and submit body', () {
      const today = '2026-11-13';
      expect(const LicenseFields().issue(today), 'holder_name');
      expect(const LicenseFields(holderName: 'Ali').issue(today), 'certificate_number');
      expect(const LicenseFields(holderName: 'Ali', certificateNumber: '1').issue(today), 'issuing_authority');
      expect(
        const LicenseFields(holderName: 'Ali', certificateNumber: '1', issuingAuthority: 'AV', statusStartedAt: '2027-01-01')
            .issue(today),
        'advocate_status_started_at',
      );
      const ok = LicenseFields(
        holderName: ' Ali ',
        certificateNumber: '1',
        issuingAuthority: 'AV',
        statusStartedAt: '2017-05-12',
      );
      expect(ok.issue(today), '');
      final body = ok.toSubmitJson(evidenceId: 'e1', sourceId: '');
      expect(body['source_id'], isNull);
      expect(body['holder_name'], 'Ali');
      expect(body['license_number'], '');
      expect(ok.toSubmitJson(evidenceId: 'e1', sourceId: 'v7')['source_id'], 'v7');
      expect(ok.withValue('license_number', 'L').valueOf('license_number'), 'L');
    });
  });
}
