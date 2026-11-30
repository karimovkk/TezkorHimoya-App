import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_page.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/config_option.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/labelled.dart';

Map<String, dynamic> _record(String id, String status, {Map<String, dynamic> extra = const {}}) => {
      'id': id,
      'root_id': 'root1',
      'source_id': null,
      'version': 1,
      'status': status,
      'process_stage': 'court',
      'result_scope': 'partial',
      'process_stage_label': 'Sud',
      'process_stage_label_i18n': {'uz_latn': 'Sud bosqichi', 'ru': 'Суд', 'en': ''},
      'category_id': 'c1',
      'category_title': 'Jinoyat',
      'achieved_at': '2025-06-01T00:00:00Z',
      'description': 'Ayblov yengilroq moddaga o\'zgartirildi',
      'public_description': '',
      'evidence': [
        {'id': 'e1', 'file_name': 'hukm.pdf', 'mime_type': 'application/pdf', 'size': 1000, 'download_url': ''},
      ],
      'ai_analysis_status': 'manual_review_required',
      'rejection_reason': '',
      ...extra,
    };

void main() {
  group('AchievementConfig', () {
    final cfg = AchievementConfig.fromJson({
      'process_stages': [
        {'value': 'pre_investigation', 'label': 'Tergovgacha', 'label_i18n': {'ru': 'До следствия', 'en': 'Pre-investigation'}},
        {'value': 'court', 'label': 'Sud'},
        {'label': 'no value'},
      ],
      'result_scopes': [
        {'value': 'full', 'label': "To'liq"},
        {'value': 'partial', 'label': 'Qisman', 'label_i18n': {'uz_latn': 'Qisman natija'}},
      ],
      'evidence': {'required': true, 'min_files': 1, 'max_files': 5, 'max_file_size_bytes': 20971520, 'allowed_extensions': ['pdf']},
      'description': {'min_length': 30, 'max_length': 2000},
      'warning': 'Soxta hujjat',
      'warning_i18n': {'ru': 'Поддельный документ'},
      'workflow': ['evidence_upload', 'submission', 'ai_advisory_analysis', 'operator_review', 'public_profile'],
    });

    test('reads the form config', () {
      expect(cfg.stages.map((o) => o.value), ['pre_investigation', 'court']);
      expect(cfg.results, hasLength(2));
      expect(cfg.evidence.maxFiles, 5);
      expect(cfg.descMin, 30);
      expect(cfg.descMax, 2000);
      expect(cfg.warning.textFor('ru'), 'Поддельный документ');
      expect(cfg.warning.textFor('uz'), 'Soxta hujjat');
      expect(cfg.workflow, hasLength(5));
    });

    test('labels: record label first, then config option', () {
      final own = Labelled.of('Sud', {'uz_latn': 'Sud bosqichi'});
      expect(cfg.labelOf('court', cfg.stages, own, 'uz'), 'Sud bosqichi');
      expect(cfg.labelOf('court', cfg.stages, own, 'en'), 'Sud');
      expect(cfg.labelOf('pre_investigation', cfg.stages, null, 'en'), 'Pre-investigation');
      expect(cfg.labelOf('partial', cfg.results, null, 'uz'), 'Qisman natija');
      expect(cfg.labelOf('unknown', cfg.results, null, 'uz'), '');
      expect(cfg.labelOf('', cfg.results, null, 'uz'), '');
    });
  });

  test('ConfigOption drops options without value', () {
    expect(ConfigOption.listOfJson([
      {'value': 'a', 'label': 'A'},
      {'label': 'B'},
    ]), hasLength(1));
  });

  group('Achievement', () {
    test('reads a record with labels and AI state', () {
      final a = Achievement.fromJson(_record('a1', 'changes_requested', extra: {'rejection_reason': 'Hujjat o\'qilmaydi'}))!;
      expect(a.rootId, 'root1');
      expect(a.status, 'changes_requested');
      expect(a.turnedBack, isTrue);
      expect(a.stageLabel!.textFor('ru'), 'Суд');
      expect(a.stageLabel!.textFor('en'), 'Sud', reason: 'blank i18n entries are dropped');
      expect(a.resultLabel, isNull);
      expect(a.achievedAt, '2025-06-01');
      expect(a.evidence.single.fileName, 'hukm.pdf');
      expect(a.ai, 'manual');
      expect(a.reason, 'Hujjat o\'qilmaydi');
    });

    test('status and AI mapping', () {
      expect(Achievement.fromJson({'id': 'x', 'status': 'weird'})!.status, 'other');
      expect(Achievement.fromJson({'id': 'x', 'ai_analysis_status': 'pending'})!.ai, 'running');
      expect(Achievement.fromJson({'id': 'x', 'ai_analysis_status': 'completed'})!.ai, 'done');
      expect(Achievement.fromJson({'id': 'x'})!.ai, '');
      expect(Achievement.fromJson({'id': 'x'})!.rootId, 'x');
      expect(Achievement.fromJson({'id': 'x', 'status': 'pending_review'})!.isPending, isTrue);
      expect(Achievement.fromJson({'status': 'approved'}), isNull);
      expect(Achievement.evidencePath('e 1'), '/marketplace/achievements/evidence/e%201');
    });
  });

  group('AchievementGroup and page', () {
    test('shown is pending, then latest, then current', () {
      final g = AchievementGroup.fromJson({
        'root_id': 'root1',
        'current': _record('a1', 'approved'),
        'pending_revision': _record('a2', 'pending_review'),
        'latest': _record('a2', 'pending_review'),
        'revision_count': 2,
      })!;
      expect(g.shown!.id, 'a2');
      expect(g.current!.id, 'a1');
      expect(g.revisionCount, 2);
      expect(AchievementGroup.fromJson({'root_id': 'r'}), isNull);
      expect(AchievementGroup.fromJson({'current': _record('a', 'approved')}), isNull);
    });

    test('page totals', () {
      final p = AchievementPage.fromJson({
        'groups': [
          {'root_id': 'root1', 'current': _record('a1', 'approved'), 'latest': _record('a1', 'approved')},
          {'root_id': 'bad'},
        ],
        'total': 4,
        'total_records': 6,
        'count': 1,
        'has_more': true,
      });
      expect(p.groups, hasLength(1));
      expect(p.total, 4);
      expect(p.totalRecords, 6);
      expect(p.hasMore, isTrue);
      expect(AchievementPage.fromJson({}).total, 0);
    });
  });

  test('AchievementInput body', () {
    final j = const AchievementInput(
      sourceId: '',
      stage: 'court',
      result: 'full',
      categoryId: 'c1',
      achievedOn: '2025-06-01T00:00:00Z',
      description: '  Natija  ',
      evidenceIds: ['e1', 'e2'],
    ).toJson();
    expect(j['source_id'], isNull);
    expect(j['achieved_at'], '2025-06-01');
    expect(j['description'], 'Natija');
    expect(j['evidence_ids'], ['e1', 'e2']);
    expect(j['process_stage'], 'court');
    expect(j['result_scope'], 'full');
  });
}
