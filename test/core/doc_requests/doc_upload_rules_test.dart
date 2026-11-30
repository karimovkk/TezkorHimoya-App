import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request_errors.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_upload_rules.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';

PickedDocFile _f(String name, int size) =>
    PickedDocFile(path: '/tmp/$name', name: name, size: size, source: DocPickSource.files);

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));

  group('DocUploadPolicy', () {
    test('defaults: PDF, Word and images up to 50 MB', () {
      const p = DocUploadPolicy.defaults;
      expect(p.maxMb, 50);
      for (final n in ['a.pdf', 'a.doc', 'A.DOCX', 'a.jpg', 'a.jpeg', 'a.png', 'a.webp']) {
        expect(p.check(_f(n, 10)), isNull, reason: n);
      }
      for (final n in ['a.exe', 'a.heic', 'a.zip', 'noext', 'a.']) {
        expect(p.check(_f(n, 10)), DocPickProblem.type, reason: n);
      }
    });

    test('the 50 MB edge and empty files', () {
      const p = DocUploadPolicy.defaults;
      expect(p.check(_f('a.pdf', 50 * 1024 * 1024)), isNull);
      expect(p.check(_f('a.pdf', 50 * 1024 * 1024 + 1)), DocPickProblem.tooBig);
      expect(p.check(_f('a.pdf', 0)), DocPickProblem.empty);
    });

    test('policy (GET /platform/policies → workspace) narrows the list and sets the size', () {
      final p = DocUploadPolicy.fromJson({
        'items': {
          'workspace': {
            'file_max_mb': 10,
            'allowed_extensions': ['.PDF', 'jpg', 'mp4'],
            'blocked_extensions': ['jpg'],
          },
        },
      });
      expect(p.maxMb, 10);
      expect(p.extensions, ['pdf']);
      expect(p.check(_f('a.pdf', 10 * 1024 * 1024 + 1)), DocPickProblem.tooBig);
      expect(
        DocUploadPolicy.fromJson({
          'workspace': {'file_max_mb': 0},
        }).maxMb,
        50,
      );
      expect(
        DocUploadPolicy.fromJson({
          'sections': {
            'workspace': {'file_max_mb': 25},
          },
        }).maxMb,
        25,
      );
      expect(DocUploadPolicy.fromJson('broken').maxMb, 50);
      // Kesishma bo'sh — ilova ro'yxati (backend o'zi 415 bilan rad etadi).
      expect(
        DocUploadPolicy.fromJson({
          'workspace': {
            'allowed_extensions': ['mp4'],
          },
        }).extensions,
        DocUploadPolicy.baseExtensions,
      );
    });
  });

  group('docRequestErrorOf', () {
    String? fulfil(ApiError e) => docRequestErrorOf(l, e, op: DocRequestOp.fulfil, maxMb: 50);
    String? create(ApiError e) => docRequestErrorOf(l, e, op: DocRequestOp.create);

    test('common', () {
      expect(fulfil(ApiError.network()), l.commonOffline);
      expect(fulfil(ApiError.aborted()), '');
      expect(create(ApiError(422, code: 'platform_contact_blocked')), l.commonContactBlocked);
      expect(create(ApiError(429, retryAfter: 42)), l.docRequestsErrTooMany(42));
      expect(fulfil(ApiError(429)), l.docRequestsErrTooMany(30));
      expect(fulfil(ApiError(500)), isNull);
    });

    test('create', () {
      expect(create(ApiError(403)), l.docRequestsErrSellerOnly);
      expect(create(ApiError(404)), l.docRequestsClientUnavailable);
      expect(create(ApiError(422, fieldErrors: {'client_user_id': 'x'})), l.docRequestsClientUnavailable);
      expect(create(ApiError(422, fieldErrors: {'title': 'Juda uzun'})), isNull);
    });

    test('fulfil: 404, 409, 413 size vs quota, 415, 422', () {
      expect(fulfil(ApiError(404)), l.docRequestsErrGone);
      expect(fulfil(ApiError(409)), l.docRequestsErrAlreadySent);
      expect(fulfil(ApiError(413)), l.docRequestsErrTooBig(50));
      expect(
        fulfil(
          ApiError(
            413,
            data: {
              'detail': {'quota_bytes': 1, 'used_bytes': 1},
            },
          ),
        ),
        l.docRequestsErrQuota,
      );
      expect(fulfil(ApiError(413, data: {'quota_bytes': 1})), l.docRequestsErrQuota);
      expect(fulfil(ApiError(415)), l.docRequestsErrType);
      expect(fulfil(ApiError(422)), l.docRequestsErrBroken);
      expect(fulfil(ApiError(403)), l.docRequestsUnavailable);
    });

    test('scanner', () {
      expect(
        docRequestErrorOf(l, const DocScanException('unavailable'), op: DocRequestOp.fulfil),
        l.docRequestsErrNoScanner,
      );
      expect(docRequestErrorOf(l, const DocScanException('busy'), op: DocRequestOp.fulfil), '');
      for (final c in ['scan', 'write', 'no_window']) {
        expect(docRequestErrorOf(l, DocScanException(c), op: DocRequestOp.fulfil), l.docRequestsErrScanner);
      }
    });

    test('never says "server"', () {
      final all = [
        l.docRequestsUnavailable,
        l.docRequestsErrGone,
        l.docRequestsErrQuota,
        l.docRequestsOpenFailed,
        l.docRequestsErrScanner,
      ];
      for (final s in all) {
        expect(s.toLowerCase().contains('server'), isFalse);
      }
    });
  });
}
