import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';

void main() {
  group('ApiError.fromResponse', () {
    test('string detail becomes message', () {
      final e = ApiError.fromResponse(400, {'detail': "Phone yoki password noto'g'ri"});
      expect(e.message, "Phone yoki password noto'g'ri");
      expect(e.errorCode, '');
      expect(e.serverText, "Phone yoki password noto'g'ri");
    });

    test('code-like string detail is the code, never shown', () {
      final e = ApiError.fromResponse(409, {'detail': 'rule_title_exists'});
      expect(e.code, 'rule_title_exists');
      expect(e.errorCode, 'rule_title_exists');
      expect(e.serverText, '');
    });

    test('map detail gives code and message', () {
      final e = ApiError.fromResponse(403, {
        'detail': {
          'code': 'platform_contact_blocked',
          'message': 'Kontakt mumkin emas',
          'filtered_preview': 'salom •••',
        },
      });
      expect(e.code, 'platform_contact_blocked');
      expect(e.message, 'Kontakt mumkin emas');
      expect(e.contactBlocked?.filteredPreview, 'salom •••');
    });

    test('2026-11-21: a top-level code (no detail.code) is read too; detail.code always wins', () {
      for (final code in ['region_invalid', 'category_not_found', 'not_participant', 'feature_limit_exhausted']) {
        final top = ApiError.fromResponse(422, {'code': code, 'message': 'Xato'});
        expect((top.code, top.errorCode, top.message), (code, code, 'Xato'), reason: code);
        final nested = ApiError.fromResponse(422, {
          'detail': {'code': code},
        });
        expect(nested.errorCode, code, reason: code);
      }
      final both = ApiError.fromResponse(402, {
        'code': 'other_code',
        'detail': {'code': 'feature_limit_exhausted'},
      });
      expect(both.errorCode, 'feature_limit_exhausted');
      final textDetail = ApiError.fromResponse(410, {'detail': 'service_closed', 'code': 'other_code'});
      expect(textDetail.errorCode, 'service_closed', reason: 'a code-like detail text wins');
      // Odam o'qiydigan matn yoki son — kod emas.
      expect(ApiError.fromResponse(400, {'code': 'Viloyat xato'}).errorCode, '');
      expect(ApiError.fromResponse(400, {'code': 402}).errorCode, '');
      // Qo'lda yasalgan xato ham: `data` dagi tepadagi kod.
      expect(ApiError(402, data: const {'code': 'feature_limit_exhausted'}).errorCode, 'feature_limit_exhausted');
      expect(
        ApiError(402, data: const {'detail': 'Matn', 'code': 'feature_limit_exhausted'}).errorCode,
        'feature_limit_exhausted',
      );
    });

    test('422 list: first non-empty message per field wins', () {
      final e = ApiError.fromResponse(422, {
        'detail': [
          {
            'loc': ['body', 'phone'],
            'msg': 'birinchi',
          },
          {
            'loc': ['body', 'phone'],
            'msg': 'ikkinchi',
          },
          {
            'loc': ['body', 'password'],
            'msg': '',
          },
        ],
      });
      expect(e.isValidation, isTrue);
      expect(e.fieldErrors, {'phone': 'birinchi'});
    });

    test('422 list item with code-like msg gives the code', () {
      final e = ApiError.fromResponse(422, {
        'detail': [
          {
            'loc': ['body', 'end'],
            'msg': 'Value error, experience_dates_invalid',
          },
        ],
      });
      expect(e.errorCode, 'experience_dates_invalid');
    });

    test('object detail without message → scalar fields as field errors', () {
      final e = ApiError.fromResponse(422, {
        'detail': {
          'service_id': 'x',
          'min_allowed': 1000,
          'nested': {'a': 1},
        },
      });
      expect(e.fieldErrors, {'service_id': 'x', 'min_allowed': '1000'});
    });

    test('top-level message/error fallbacks; backend_unreachable ignored', () {
      expect(ApiError.fromResponse(500, {'message': 'Xato'}).message, 'Xato');
      expect(ApiError.fromResponse(502, {'error': 'backend_unreachable'}).message, isNull);
    });

    test('Retry-After header seconds', () {
      expect(ApiError.fromResponse(429, {}, retryAfterHeader: '42').retryAfter, 42);
    });

    test('retry from body keys (detail first)', () {
      final e = ApiError.fromResponse(429, {
        'detail': {'cooldown_seconds': 30},
        'retry_after': 99,
      });
      expect(e.retryAfter, 99); // retry_after kaliti cooldown_seconds dan oldin tekshiriladi
      final e2 = ApiError.fromResponse(429, {
        'detail': {'lock_seconds': '15'},
      });
      expect(e2.retryAfter, 15);
    });

    test('retry from future timestamp', () {
      final at = DateTime.now().toUtc().add(const Duration(seconds: 120)).toIso8601String();
      final e = ApiError.fromResponse(429, {
        'detail': {'locked_until': at},
      });
      expect(e.retryAfter, inInclusiveRange(118, 121));
    });

    test('non-JSON body is safe', () {
      final e = ApiError.fromResponse(502, '<html>bad gateway</html>');
      expect(e.status, 502);
      expect(e.data, isEmpty);
    });
  });

  group('special errors', () {
    test('role page access denied', () {
      final e = ApiError.fromResponse(403, {
        'detail': {
          'code': 'role_page_access_denied',
          'page_id': 'urgent_jobs',
          'role_profile': 'advokat',
          'default_route': '/portal/advocate',
          'message': 'Yopiq',
        },
      });
      expect(e.isRoleDenied, isTrue);
      expect(e.roleDenied?.pageId, 'urgent_jobs');
    });

    test('guest AI limit', () {
      final e = ApiError.fromResponse(429, {
        'detail': {
          'code': 'guest_daily_limit_exceeded',
          'message': 'Limit',
          'register_offer': true,
          'remaining_today': 0,
          'remaining_total': 3,
        },
      });
      expect(e.guestLimit?.registerOffer, isTrue);
      expect(e.guestLimit?.remainingTotal, 3);
    });

    test('OTP expired vs wrong', () {
      expect(ApiError(410).isOtpExpired, isTrue);
      expect(ApiError(400, message: 'Tasdiqlash kodi muddati tugagan').isOtpExpired, isTrue);
      expect(ApiError(400, message: "Kod noto'g'ri yoki muddati tugagan").isOtpExpired, isFalse);
    });

    test('route missing', () {
      expect(ApiError(404).isRouteMissing, isTrue);
      expect(ApiError(404, message: 'Not Found').isRouteMissing, isTrue);
      expect(ApiError(404, message: 'Buyurtma topilmadi').isRouteMissing, isFalse);
      expect(ApiError(405).isRouteMissing, isTrue);
    });

    test('network vs aborted', () {
      expect(ApiError.network().isNetwork, isTrue);
      expect(ApiError.aborted().isNetwork, isFalse);
      expect(ApiError.aborted().isAborted, isTrue);
    });

    test('retryAfterSec reads minutes from message', () {
      expect(ApiError(429, message: '15 daqiqadan keyin urining').retryAfterSec(60), 900);
      expect(ApiError(429).retryAfterSec(60), 60);
    });
  });

  test('isCodeLike', () {
    expect(ApiError.isCodeLike('rule_title_exists'), isTrue);
    expect(ApiError.isCodeLike('seller.not_found'), isTrue);
    expect(ApiError.isCodeLike('forbidden'), isTrue);
    expect(ApiError.isCodeLike('Not Found'), isFalse);
    expect(ApiError.isCodeLike("Kod noto'g'ri"), isFalse);
  });
}
