// Tajriba (2026-11-24, web `ExperiencePanel` / `experience.ts` bilan teng):
// rad javobining joyi (`experienceErrorOf`), 422 maydonlari lavozim tartibi
// bilan, lavozim davomiyligi (`spanOf`), ko'rinish (tur) qoidasi, tarixdagi
// tekshiruvchi ismi va qaror sanasi.
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_review.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_rules.dart';

ApiError _err(int status, {String? code, Map<String, dynamic> detail = const {}}) => ApiError(
  status,
  code: code,
  data: {
    'detail': {'code': ?code, ...detail},
  },
);

void main() {
  group('experienceRefusalOf (web experienceErrorOf)', () {
    test('category checks: their own words and field', () {
      final r = experienceRefusalOf(_err(422, code: 'experience_category_required'))!;
      expect((r.field, r.key), ('category_id', 'experience_category_required'));
      final sub = experienceRefusalOf(_err(422, code: 'experience_subcategory_invalid'))!;
      expect((sub.field, sub.key), ('subcategory_id', 'subcategory'));
      final cat = experienceRefusalOf(_err(422, code: 'experience_category_invalid'))!;
      expect((cat.field, cat.key), ('category_id', 'category'));
    });

    test('detail.field (or fields[0]) names the input', () {
      final r = experienceRefusalOf(
        _err(422, code: 'experience_dates_invalid', detail: {'field': 'positions.1.ended_at'}),
      )!;
      expect((r.field, r.key), ('positions.1.ended_at', 'experience_dates_invalid'));
      final f = experienceRefusalOf(
        _err(
          422,
          code: 'experience_future_date',
          detail: {
            'fields': ['positions.0.started_at', 'positions.1.started_at'],
          },
        ),
      )!;
      expect(f.field, 'positions.0.started_at');
    });

    test('413 / 415 without a code are still the file size / type', () {
      expect(experienceRefusalOf(ApiError(413))!.code, 'experience_evidence_too_large');
      expect(experienceRefusalOf(ApiError(415))!.code, 'experience_evidence_type_not_allowed');
    });

    test('form-level codes have no field; foreign codes are not refusals', () {
      final pending = experienceRefusalOf(_err(409, code: 'experience_revision_already_pending'))!;
      expect(pending.field, '');
      expect(experienceRefusalOf(_err(404, code: 'evidence_not_found'))!.key, 'evidence_not_found');
      expect(experienceRefusalOf(_err(400, code: 'verification_checklist_incomplete')), isNotNull);
      expect(experienceRefusalOf(_err(403, code: 'role_page_access_denied')), isNull);
      expect(experienceRefusalOf(ApiError.network()), isNull);
    });
  });

  group('experienceFieldErrors (422)', () {
    test('positions keep their index; body is dropped; code-like text is not shown', () {
      final e = ApiError(
        422,
        data: {
          'detail': [
            {
              'loc': ['body', 'positions', 0, 'title'],
              'msg': 'Lavozim nomi kerak',
            },
            {
              'loc': ['body', 'positions', 1, 'started_at'],
              'msg': 'Value error, Sana kelajakda',
            },
            {
              'loc': ['body', 'workplace'],
              'msg': "Ish joyi bo'sh",
            },
            {
              'loc': ['body', 'description'],
              'msg': 'experience_description_short',
            },
          ],
        },
      );
      expect(experienceFieldErrors(e, 'uz'), {
        'positions.0.title': 'Lavozim nomi kerak',
        'positions.1.started_at': 'Sana kelajakda',
        'workplace': "Ish joyi bo'sh",
      });
    });

    test('not a validation error — nothing', () {
      expect(experienceFieldErrors(ApiError(409), 'uz'), isEmpty);
      expect(experienceFieldErrors(StateError('x'), 'uz'), isEmpty);
    });
  });

  group('experienceSpan (web spanOf)', () {
    final today = DateTime(2026, 11, 24);
    test('whole years and months; an open period counts to today', () {
      expect(experienceSpan('2013-09-02', '2016-01-31', today), (years: 2, months: 4));
      expect(experienceSpan('2016-02-01', '', today), (years: 10, months: 9));
      expect(experienceSpan('2026-11-01', '', today), (years: 0, months: 0));
      expect(experienceSpan('2025-11-24', '2026-11-24', today), (years: 1, months: 0));
    });
    test('no start, a broken date or a reversed period — no hint', () {
      expect(experienceSpan('', '', today), isNull);
      expect(experienceSpan('2020-xx-01', '', today), isNull);
      expect(experienceSpan('2020-05-01', '2019-01-01', today), isNull);
    });
  });

  test('view: «Hammasi» shows both kinds, a kind shows only itself', () {
    final cat = ExperienceGroup.fromJson(const {
      'root_id': 'x',
      'current': {'id': 'x', 'status': 'approved', 'experience_kind': 'category_experience'},
    })!;
    final pre = ExperienceGroup.fromJson(const {
      'root_id': 'p',
      'current': {'id': 'p', 'status': 'approved', 'experience_kind': 'pre_advocate_employment'},
    })!;
    expect(experienceAllKinds, '');
    expect([cat, pre].where((g) => experienceInView(g, experienceAllKinds)), hasLength(2));
    expect([cat, pre].where((g) => experienceInView(g, ExperienceItem.categoryKind)).single.rootId, 'x');
    expect([cat, pre].where((g) => experienceInView(g, ExperienceItem.preAdvocateKind)).single.rootId, 'p');
  });

  group('history and dates', () {
    test('the reviewer name comes from any of the web keys; an id alone is not shown', () {
      expect(
        ExperienceReview.fromJson(const {
          'reviewer': {'name': ' Kamola '},
        }).reviewer,
        'Kamola',
      );
      expect(
        ExperienceReview.fromJson(const {
          'reviewed_by': {'name': 'Aziz'},
        }).reviewer,
        'Aziz',
      );
      expect(ExperienceReview.fromJson(const {'reviewer_name': 'Olim'}).reviewer, 'Olim');
      expect(ExperienceReview.fromJson(const {'reviewed_by_name': 'Lola'}).reviewer, 'Lola');
      expect(ExperienceReview.fromJson(const {'reviewed_by_user_id': 'u-9'}).reviewer, '');
    });

    test('the record keeps its decision time', () {
      final it = ExperienceItem.fromJson(const {
        'id': 'x',
        'status': 'rejected',
        'reviewed_at': '2025-04-03T10:00:00Z',
      })!;
      expect(it.reviewedOn, DateTime.utc(2025, 4, 3, 10));
      expect(ExperienceItem.fromJson(const {'id': 'y'})!.reviewedOn, isNull);
    });
  });
}
