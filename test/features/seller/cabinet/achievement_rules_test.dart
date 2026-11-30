// Yutuqlar (2026-11-24, web `AchievementsPanel` / `achievements.ts` bilan teng):
// yozuvning yangi maydonlari (ommaviy matn, sanalar), forma kamchiliklari
// tartibi, server rad javobining joyi, 422 maydonlari, filtr va yangi versiya
// qoidalari.
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_input.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievement_filters.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievement_rules.dart';

final _cfg = AchievementConfig.fromJson(const {
  'evidence': {
    'required': true,
    'min_files': 1,
    'max_files': 2,
    'allowed_extensions': ['.pdf'],
  },
  'description': {'min_length': 30, 'max_length': 60},
});

const _desc = "Apellyatsiyada ayblov yengilroq moddaga o'zgartirildi.";

String _issue({
  String stage = 'court',
  String result = 'full',
  String category = 'c1',
  String date = '2025-06-01',
  String desc = _desc,
  int done = 1,
  bool uploading = false,
  bool failed = false,
  AchievementConfig? cfg,
}) => achievementIssue(
  stage: stage,
  result: result,
  categoryId: category,
  achievedOn: date,
  description: desc,
  config: cfg ?? _cfg,
  today: '2026-11-24',
  filesDone: done,
  filesUploading: uploading,
  filesFailed: failed,
);

AchievementGroup _group(Map<String, dynamic> j) => AchievementGroup.fromJson(j)!;

Map<String, dynamic> _rec(String id, String status) => {'id': id, 'root_id': 'r', 'status': status};

void main() {
  group('Achievement model (web achievementOf)', () {
    test('public text and dates are read with the contract names', () {
      final a = Achievement.fromJson(const {
        'id': 'a1',
        'status': 'approved',
        'public_description': " Apellyatsiyada oqlov. ",
        'submitted_at': '2025-10-02T09:15:00Z',
        'reviewed_at': '2025-10-04T11:20:00Z',
      })!;
      expect(a.publicDescription, 'Apellyatsiyada oqlov.');
      expect(a.submittedOn, DateTime.utc(2025, 10, 2, 9, 15));
      expect(a.reviewedOn, DateTime.utc(2025, 10, 4, 11, 20));
    });

    test('missing dates and text stay empty', () {
      final a = Achievement.fromJson(const {'id': 'a1', 'status': 'pending_review'})!;
      expect(a.publicDescription, '');
      expect(a.submittedOn, isNull);
      expect(a.reviewedOn, isNull);
    });

    test('the body is the web achievementBody (YYYY-MM-DD, trimmed, source_id null when new)', () {
      const input = AchievementInput(
        sourceId: '',
        stage: 'court',
        result: 'partial',
        categoryId: 'c1',
        achievedOn: '2025-06-01T00:00:00Z',
        description: '  $_desc  ',
        evidenceIds: ['e1', 'e2'],
      );
      expect(input.toJson(), {
        'source_id': null,
        'process_stage': 'court',
        'result_scope': 'partial',
        'category_id': 'c1',
        'achieved_at': '2025-06-01',
        'description': _desc,
        'evidence_ids': ['e1', 'e2'],
      });
    });
  });

  group('achievementIssue (web order)', () {
    test('ready', () => expect(_issue(), ''));
    test('stage → result → category → date', () {
      expect(_issue(stage: '', result: '', category: ''), 'stage');
      expect(_issue(result: '', category: ''), 'result');
      expect(_issue(category: '', date: ''), 'category');
      expect(_issue(date: ''), 'date');
      expect(_issue(date: '2026-11-25'), 'date', reason: 'not in the future');
      expect(_issue(date: '2026-11-24'), '', reason: 'today is fine');
    });
    test('description length from the config, then contacts', () {
      expect(_issue(desc: 'qisqa'), 'description');
      expect(_issue(desc: 'x' * 61), 'description', reason: 'over max_length');
      expect(_issue(desc: "Qo'ng'iroq: +998 90 123 45 67 orqali."), 'contacts');
    });
    test('files: uploading, failed, at least one, not over the maximum', () {
      expect(_issue(uploading: true), 'uploading');
      expect(_issue(failed: true), 'fileErrors');
      expect(_issue(done: 0), 'files', reason: 'one file at least, even when min_files is 0');
      expect(_issue(done: 3), 'tooMany');
      final none = AchievementConfig.fromJson(const {
        'evidence': {'min_files': 0},
        'description': {'min_length': 10},
      });
      expect(achievementMinFiles(none), 1);
      expect(_issue(done: 0, cfg: none), 'files');
    });
    test('each issue points at its field (web ISSUE_FIELD)', () {
      expect(achievementIssueField('stage'), 'process_stage');
      expect(achievementIssueField('result'), 'result_scope');
      expect(achievementIssueField('category'), 'category_id');
      expect(achievementIssueField('date'), 'achieved_at');
      expect(achievementIssueField('contacts'), 'description');
      for (final k in ['files', 'tooMany', 'fileErrors', 'uploading']) {
        expect(achievementIssueField(k), 'evidence', reason: k);
      }
    });
  });

  group('achievementErrorOf (web ACH_FIELD)', () {
    ApiError err(String code, [int status = 422]) => ApiError(
      status,
      code: code,
      data: {
        'detail': {'code': code},
      },
    );

    test('codes go to their field, the form, a file row or "missing"', () {
      expect(achievementErrorOf(err('achievement_future_date')), (
        code: 'achievement_future_date',
        field: 'achieved_at',
      ));
      expect(achievementErrorOf(err('achievement_category_invalid'))?.field, 'category_id');
      expect(achievementErrorOf(err('achievement_evidence_required'))?.field, 'evidence');
      expect(achievementErrorOf(err('achievement_evidence_invalid'))?.field, 'evidence');
      expect(achievementErrorOf(err('achievement_revision_already_pending', 409))?.field, 'form');
      expect(achievementErrorOf(err('achievement_not_found', 404))?.field, 'missing');
      expect(achievementErrorOf(err('achievement_evidence_too_large', 413))?.field, 'file');
      expect(achievementErrorOf(err('achievement_evidence_type_not_allowed', 415))?.field, 'file');
      expect(achievementErrorOf(err('achievement_something_new'))?.field, 'form');
    });

    test('other errors are not achievement refusals', () {
      expect(achievementErrorOf(err('validation_error')), isNull);
      expect(achievementErrorOf(ApiError.network()), isNull);
      expect(achievementErrorOf(StateError('x')), isNull);
    });

    test('422 field errors: evidence_ids belongs to the files section', () {
      expect(achievementFieldErrors(const {'evidence_ids': 'Kerak', 'description': 'Qisqa'}), {
        'evidence': 'Kerak',
        'description': 'Qisqa',
      });
    });
  });

  group('filters and revisions', () {
    final groups = [
      _group({'root_id': 'a', 'current': _rec('a', 'approved')}),
      _group({'root_id': 'b', 'pending_revision': _rec('b', 'ai_analysis_pending')}),
      _group({'root_id': 'c', 'latest': _rec('c', 'changes_requested')}),
    ];

    test('«Hammasi» matches every card; status filters by the shown version', () {
      expect(groups.where((g) => achievementMatches(g, AchievementFilter.all)), hasLength(3));
      expect(groups.where((g) => achievementMatches(g, AchievementFilter.pending)).single.rootId, 'b');
      expect(groups.where((g) => achievementMatches(g, AchievementFilter.returned)).single.rootId, 'c');
    });

    test('only filters with cards are offered, in order', () {
      expect(achievementFiltersPresent(groups), [
        AchievementFilter.approved,
        AchievementFilter.pending,
        AchievementFilter.returned,
      ]);
      expect(achievementFiltersPresent([groups.first]), [AchievementFilter.approved]);
      expect(achievementFiltersPresent(const []), isEmpty);
    });

    test('a new version: never while one is under review or for a superseded record', () {
      expect(achievementCanRevise(groups[0]), isTrue);
      expect(achievementCanRevise(groups[1]), isFalse, reason: 'pending');
      expect(achievementCanRevise(groups[2]), isTrue, reason: 'changes requested: fix and resend');
      final both = _group({
        'root_id': 'd',
        'current': _rec('d1', 'approved'),
        'pending_revision': _rec('d2', 'pending_review'),
      });
      expect(achievementCanRevise(both), isFalse);
      final old = _group({'root_id': 'e', 'latest': _rec('e', 'superseded')});
      expect(achievementCanRevise(old), isFalse);
    });

    test('the revision names the latest record (source_id)', () {
      final g = _group({'root_id': 'f', 'current': _rec('f1', 'approved'), 'latest': _rec('f2', 'rejected')});
      expect(achievementReviseSource(g)?.id, 'f2');
      expect(achievementReviseSource(groups[0])?.id, 'a');
    });
  });
}
