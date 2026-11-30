import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_history.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_position.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_review.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_rating.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/position_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_rules.dart';

Map<String, dynamic> _item(String id, String status, {Map<String, dynamic> extra = const {}}) => {
  'id': id,
  'root_id': 'r1',
  'version': 1,
  'status': status,
  'experience_kind': 'category_experience',
  'category_id': 'c1',
  'subcategory_id': 'sc1',
  'workplace': '«Adolat» advokatlik byurosi',
  'positions': [
    {'title': 'Yurist', 'started_at': '2018-01-01T00:00:00Z', 'ended_at': '2020-12-31T00:00:00Z', 'is_current': false},
    {
      'title': 'Advokat',
      'started_at': '2021-01-01T00:00:00Z',
      'ended_at': null,
      'is_current': true,
      'description': 'Oila',
    },
    {'title': ''},
  ],
  'description': 'Oilaviy nizolar bo\'yicha sudda vakillik',
  'evidence': [
    {'id': 'ev1', 'file_name': 'buyruq.pdf'},
  ],
  'years': 5.5,
  'rejection_reason': '',
  'submitted_at': '2026-10-01T10:00:00Z',
  ...extra,
};

void main() {
  group('ExperienceItem', () {
    test('positions, period and kind', () {
      final it = ExperienceItem.fromJson(_item('x1', 'approved'))!;
      expect(it.positions.map((p) => p.title), ['Yurist', 'Advokat']);
      expect(it.isCurrent, isTrue);
      expect(it.startedAt, '2018-01-01T00:00:00Z');
      expect(it.endedAt, '', reason: 'current position => no end');
      expect(it.kind, ExperienceItem.categoryKind);
      expect(it.years, 5.5);
      expect(it.evidence.single.id, 'ev1');
    });

    test('legacy flat position and pre-advocate kind', () {
      final it = ExperienceItem.fromJson({
        'id': 'old',
        'status': 'superseded',
        'experience_kind': 'pre_advocate_employment',
        'workplace': 'Prokuratura',
        'position': 'Tergovchi',
        'started_at': '2010-01-01',
        'ended_at': '2015-01-01',
      })!;
      expect(it.kind, ExperienceItem.preAdvocateKind);
      expect(it.positions.single.title, 'Tergovchi');
      expect(it.positions.single.isCurrent, isFalse);
      expect(it.endedAt, '2015-01-01');
      expect(ExperienceItem.fromJson({'id': 'z', 'status': 'nope'})!.status, 'other');
      expect(ExperienceItem.fromJson({'status': 'approved'}), isNull);
    });

    test('position is_current defaults from the end date', () {
      expect(ExperiencePosition.fromJson({'title': 'A', 'started_at': '2020-01-01'})!.isCurrent, isTrue);
      expect(ExperiencePosition.fromJson({'title': 'A', 'ended_at': '2021-01-01'})!.isCurrent, isFalse);
      expect(ExperiencePosition.fromJson({'title': ' '}), isNull);
    });
  });

  group('ExperienceGroup', () {
    test('shown is current first; turned back only without pending', () {
      final groups = ExperienceGroup.listOfJson({
        'groups': [
          {
            'root_id': 'r1',
            'current': _item('a1', 'approved'),
            'latest': _item('a2', 'changes_requested', extra: {'rejection_reason': 'Hujjat yetarli emas'}),
            'revision_count': 2,
          },
          {'root_id': 'r2', 'pending_revision': _item('b2', 'pending_review'), 'latest': _item('b2', 'pending_review')},
          {'root_id': 'r3'},
        ],
      });
      expect(groups, hasLength(2));
      expect(groups[0].shown!.id, 'a1');
      expect(groups[0].turnedBack!.id, 'a2');
      expect(groups[0].revisionCount, 2);
      expect(groups[1].shown!.id, 'b2');
      expect(groups[1].turnedBack, isNull);
      expect(groups[1].kind, ExperienceItem.categoryKind);
    });
  });

  test('ExperienceHistory sorts by version and reads reviews', () {
    final h = ExperienceHistory.fromJson({
      'items': [
        _item('v2', 'pending_review', extra: {'version': 2}),
        _item('v1', 'approved', extra: {'version': 1}),
      ],
      'reviews': [
        {
          'id': 'rv1',
          'decision': 'approved',
          'decision_action': 'approve',
          'reason': '',
          'reviewed_at': '2026-10-02T09:00:00Z',
        },
        {'id': 'rv2', 'decision': 'whatever'},
      ],
    });
    expect(h.items.map((i) => i.id), ['v1', 'v2']);
    expect(h.reviews.first.decision, 'approved');
    expect(h.reviews.first.reviewedAt, isNotNull);
    expect(h.reviews.last.decision, '');
  });

  test('ExperienceReview keeps only known decisions', () {
    expect(ExperienceReview.fromJson({'decision': 'changes_requested', 'reason': ' Sana '}).reason, 'Sana');
  });

  group('ExperienceInput body', () {
    const positions = [
      PositionInput(title: ' Advokat ', startedOn: '2021-01-01', isCurrent: true, description: 'x'),
      PositionInput(title: 'Yurist', startedOn: '2018-01-01', endedOn: '2020-12-31', isCurrent: false),
    ];

    test('category experience with optional subcategory', () {
      final j = const ExperienceInput(
        sourceId: 'a2',
        kind: ExperienceItem.categoryKind,
        categoryId: 'c1',
        subcategoryId: '',
        workplace: ' Adolat ',
        positions: positions,
        description: 'd',
        evidenceIds: ['ev1'],
      ).toJson();
      expect(j['source_id'], 'a2');
      expect(j['category_id'], 'c1');
      expect(j.containsKey('subcategory_id'), isFalse);
      expect(j.containsKey('experience_kind'), isFalse);
      expect(j['workplace'], 'Adolat');
      final p = (j['positions'] as List).cast<Map<String, dynamic>>();
      expect(p[0], {
        'title': 'Advokat',
        'started_at': '2021-01-01T00:00:00Z',
        'ended_at': null,
        'is_current': true,
        'description': 'x',
      });
      expect(p[1]['ended_at'], '2020-12-31T00:00:00Z');
    });

    test('pre-advocate employment has its kind and no category', () {
      final j = const ExperienceInput(
        sourceId: null,
        kind: ExperienceItem.preAdvocateKind,
        categoryId: 'ignored',
        subcategoryId: 'ignored',
        workplace: 'Prokuratura',
        positions: positions,
        description: 'd',
        evidenceIds: [],
      ).toJson();
      expect(j['experience_kind'], 'pre_advocate_employment');
      expect(j.containsKey('category_id'), isFalse);
      expect(j.containsKey('subcategory_id'), isFalse);
      expect(j['source_id'], isNull);
    });
  });

  test('experienceIssue order matches the web form', () {
    const today = '2026-11-13';
    final desc = 'a' * 30;
    expect(
      experienceIssue(categoryId: '', workplace: 'w', positions: const [], description: desc, today: today)!.key,
      'category',
    );
    expect(
      experienceIssue(categoryId: null, workplace: ' ', positions: const [], description: desc, today: today)!.key,
      'workplace',
    );
    final noTitle = experienceIssue(
      categoryId: 'c',
      workplace: 'w',
      positions: const [PositionInput()],
      description: desc,
      today: today,
    )!;
    expect((noTitle.key, noTitle.position), ('position', 0));
    expect(
      experienceIssue(
        categoryId: 'c',
        workplace: 'w',
        positions: const [PositionInput(title: 't', startedOn: '2027-01-01')],
        description: desc,
        today: today,
      )!.key,
      'started',
    );
    expect(
      experienceIssue(
        categoryId: 'c',
        workplace: 'w',
        positions: const [PositionInput(title: 't', startedOn: '2020-01-01', endedOn: '2019-01-01', isCurrent: false)],
        description: desc,
        today: today,
      )!.key,
      'ended',
    );
    const ok = [PositionInput(title: 't', startedOn: '2020-01-01')];
    expect(
      experienceIssue(categoryId: 'c', workplace: 'w', positions: ok, description: 'short', today: today)!.key,
      'description',
    );
    expect(
      experienceIssue(
        categoryId: 'c',
        workplace: 'w',
        positions: ok,
        description: '$desc +998 90 123 45 67',
        today: today,
      )!.key,
      'contacts',
    );
    expect(experienceIssue(categoryId: 'c', workplace: 'w', positions: ok, description: desc, today: today), isNull);
  });

  test('ServiceCategory and CategoryNode lists', () {
    final cats = ServiceCategory.listOfJson({
      'categories': [
        {'id': 'c1', 'name': 'Oila', 'slug': 'family'},
        {'title': 'no id'},
      ],
    });
    expect(cats.single.title, 'Oila');
    final tree = CategoryNode.listOfJson({
      'items': [
        {
          'id': 'c1',
          'title': 'Oila',
          'children': [
            {'id': 'sc1', 'parent_id': 'c1', 'name': 'Ajrashish'},
          ],
        },
      ],
    });
    expect(tree.single.children.single.title, 'Ajrashish');
    expect(
      CategoryNode.listOfJson([
        {'id': 'x'},
      ]),
      hasLength(1),
    );
  });

  group('OwnRating', () {
    test('reads the rating with metrics (verified experience years)', () {
      final r = OwnRating.fromJson({
        'rating_status': 'rated',
        'public_rating': 4.7,
        'ranking_score': '81.5',
        'reviews_count': 12,
        'unrated_display': '',
        'components': {'client_reviews': 92, 'completion_rate': 88},
        'metrics': {
          'completed_orders': 30,
          'terminal_orders': 32,
          'average_response_seconds': 640,
          'verified_experience_years': 6.5,
        },
        'calculated_at': '2026-11-12T08:00:00Z',
        'policy_version': 3,
      });
      expect(r.rated, isTrue);
      expect(r.publicRating, 4.7);
      expect(r.rankingScore, 81.5);
      expect(r.reviews, 12);
      expect(r.completedOrders, 30);
      expect(r.terminalOrders, 32);
      expect(r.responseSeconds, 640);
      expect(r.experienceYears, 6.5);
      expect(r.calculatedAt, DateTime.utc(2026, 11, 12, 8));
    });

    test('unrated status, or no status and no reviews; missing metrics are null', () {
      final u = OwnRating.fromJson({'rating_status': 'UNRATED', 'reviews_count': 3, 'unrated_display': 'Yangi'});
      expect(u.rated, isFalse);
      expect(u.unratedText, 'Yangi');
      expect(u.experienceYears, isNull);
      expect(u.publicRating, isNull);
      expect(OwnRating.fromJson({'reviews_count': 0}).rated, isFalse);
      expect(OwnRating.fromJson({'reviews_count': 2}).rated, isTrue);
    });
  });
}
