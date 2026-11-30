// Tajriba formasi (2026-11-24, forma to'plami; web `ExperiencePanel`
// formasi bilan teng): bo'limlar, lavozim davri ("Hozir ishlayman / Ish
// tugagan"), lavozim qo'shish va olib tashlash, davomiylik izohi, kamchilik
// maydon ostida (hech narsa yuborilmaydi), yangi versiya va oldingi faoliyat
// web tanasi bilan ketadi, server rad javoblari (`detail.field`, 422
// `positions.N.*`, butun forma) o'z joyida.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_form_screen.dart';

import '../../../../test_preview/fakes/seller_merits_fakes.dart';
import '../../../helpers/app_harness.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

/// Tasdiqlangan tajriba (x1): ikki lavozim, subkategoriya, bitta dalil.
final _source = ExperienceItem.fromJson(const {
  'id': 'x1',
  'root_id': 'x1',
  'status': 'approved',
  'experience_kind': 'category_experience',
  'category_id': 'c-family',
  'subcategory_id': 's-divorce',
  'workplace': ' "Adolat" advokatlik byurosi ',
  'positions': [
    {'title': 'Advokat', 'started_at': '2016-02-01T00:00:00Z', 'is_current': true, 'description': 'Sudda vakillik'},
    {
      'title': 'Advokat yordamchisi',
      'started_at': '2013-09-02T00:00:00Z',
      'ended_at': '2016-01-31T00:00:00Z',
      'is_current': false,
    },
  ],
  'description': "Ajrashish, aliment va mol-mulk bo'linishi bo'yicha 300 dan ortiq ishni yuritganman.",
  'evidence': [
    {'id': 'xe1', 'file_name': 'mehnat_daftarchasi.pdf'},
  ],
})!;

void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<List<bool?>> _open(
  WidgetTester tester,
  PreviewMeritsApi api, {
  String kind = ExperienceItem.categoryKind,
  ExperienceItem? source,
}) async {
  _tallView(tester);
  final result = <bool?>[];
  await tester.pumpWidget(
    appHarness(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => result.add(await openExperienceForm(context, kind: kind, source: source)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      overrides: sellerMeritsOverrides(api: api),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return result;
}

Future<void> _send(WidgetTester tester) async {
  await tester.ensureVisible(find.text(_l.sellerCabinetSendToReview));
  await tester.tap(find.text(_l.sellerCabinetSendToReview));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

List<MeritCall> _posts(PreviewMeritsApi api) =>
    api.calls.where((c) => c.method == 'POST' && c.path == '/marketplace/me/experience').toList();

void main() {
  testWidgets('category form: glyph hero, area, workplace, one position, story, files and why', (tester) async {
    await _open(tester, PreviewMeritsApi());
    expect(find.byType(FormScaffold), findsOneWidget);
    expect(find.byType(FormHero), findsOneWidget);
    for (final t in [
      _l.sellerMeritsExpArea,
      _l.sellerMeritsExpWork,
      _l.sellerCabinetPositionN(1),
      _l.sellerMeritsExpStory,
      _l.sellerCabinetEvidenceTitle,
      _l.sellerMeritsWhyCheck,
      _l.sellerMeritsWhyGain,
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // Yangi lavozim — "Hozir ishlayman": tugash sanasi o'rnida "Hozirgacha davom etmoqda".
    expect(find.text(_l.sellerMeritsStillHere), findsOneWidget);
    expect(find.text(_l.sellerMeritsDescLeft(30)), findsOneWidget);
  });

  testWidgets('positions: period chips swap the end date; add up to ten, remove asks nothing', (tester) async {
    await _open(tester, PreviewMeritsApi());

    await tester.tap(find.text(_l.sellerMeritsPeriodEnded));
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerMeritsStillHere), findsNothing);
    expect(find.text(_l.sellerCabinetEndedAt), findsOneWidget);

    await tester.ensureVisible(find.text(_l.sellerCabinetAddPosition));
    await tester.tap(find.text(_l.sellerCabinetAddPosition));
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetPositionN(2)), findsOneWidget);
    expect(find.byTooltip(_l.sellerMeritsRemovePosition(2)), findsOneWidget);

    await tester.tap(find.byTooltip(_l.sellerMeritsRemovePosition(2)));
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetPositionN(2)), findsNothing);
    expect(find.byTooltip(_l.sellerMeritsRemovePosition(1)), findsNothing, reason: 'the last one stays');
  });

  testWidgets('send with gaps: the category first, under its row; nothing is sent', (tester) async {
    final api = PreviewMeritsApi();
    await _open(tester, api);
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetAchIssueCategory), findsOneWidget);
    expect(_posts(api), isEmpty);
  });

  testWidgets('a new version sends the web body and closes with "sent"', (tester) async {
    final api = PreviewMeritsApi();
    final result = await _open(tester, api, source: _source);
    // Lavozim davomiyligi — faqat izoh (backend hisoblaydi).
    final span = experienceSpan('2013-09-02', '2016-01-31', DateTime.now())!;
    expect(find.text(_l.sellerProfileV3YearsMonths(span.years, span.months)), findsOneWidget);

    await _send(tester);
    expect(_posts(api), hasLength(1));
    expect(_posts(api).single.body, {
      'source_id': 'x1',
      'category_id': 'c-family',
      'workplace': '"Adolat" advokatlik byurosi',
      'positions': [
        {
          'title': 'Advokat',
          'started_at': '2016-02-01T00:00:00Z',
          'ended_at': null,
          'is_current': true,
          'description': 'Sudda vakillik',
        },
        {
          'title': 'Advokat yordamchisi',
          'started_at': '2013-09-02T00:00:00Z',
          'ended_at': '2016-01-31T00:00:00Z',
          'is_current': false,
          'description': '',
        },
      ],
      'description': "Ajrashish, aliment va mol-mulk bo'linishi bo'yicha 300 dan ortiq ishni yuritganman.",
      'evidence_ids': ['xe1'],
      'subcategory_id': 's-divorce',
    });
    await tester.pumpAndSettle();
    expect(find.byType(ExperienceFormScreen), findsNothing);
    expect(result, [true]);
  });

  testWidgets('pre-advocate: no area; the body carries the kind and no category', (tester) async {
    final api = PreviewMeritsApi();
    final source = ExperienceItem.fromJson(const {
      'id': 'p1',
      'status': 'approved',
      'experience_kind': 'pre_advocate_employment',
      'workplace': 'Toshkent shahar prokuraturasi',
      'positions': [
        {
          'title': 'Prokuror yordamchisi',
          'started_at': '2009-08-01T00:00:00Z',
          'ended_at': '2011-02-15T00:00:00Z',
          'is_current': false,
        },
      ],
      'description': "Fuqarolik ishlari bo'yicha nazorat va sudlarda davlat ayblovini qo'llab-quvvatladim.",
    })!;
    await _open(tester, api, kind: ExperienceItem.preAdvocateKind, source: source);
    expect(find.text(_l.sellerMeritsExpArea), findsNothing);
    expect(find.text(_l.sellerMeritsPreWork), findsOneWidget);
    expect(find.text(_l.sellerMeritsWhyGain), findsNothing, reason: 'not for the earlier work');

    await _send(tester);
    final body = _posts(api).single.body! as Map;
    expect(body['experience_kind'], ExperienceItem.preAdvocateKind);
    expect(body.containsKey('category_id'), isFalse);
    expect(body.containsKey('subcategory_id'), isFalse);
    expect(body['source_id'], 'p1');
  });

  testWidgets('server refusals: detail.field, 422 positions and a form-level code', (tester) async {
    final api = PreviewMeritsApi();
    await _open(tester, api, source: _source);

    api.submitError = ApiError(
      422,
      code: 'experience_future_date',
      data: {
        'detail': {'code': 'experience_future_date', 'field': 'positions.1.ended_at'},
      },
    );
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_l.commonErrExperienceFutureDate), findsOneWidget);

    api.submitError = ApiError(
      422,
      data: {
        'detail': [
          {
            'loc': ['body', 'positions', 0, 'title'],
            'msg': 'Lavozim nomi juda qisqa',
          },
        ],
      },
    );
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_l.commonErrExperienceFutureDate), findsNothing);
    expect(find.text('Lavozim nomi juda qisqa'), findsOneWidget);

    api.submitError = ApiError(
      409,
      code: 'experience_revision_already_pending',
      data: {
        'detail': {'code': 'experience_revision_already_pending'},
      },
    );
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetExpErrRevisionPending), findsOneWidget);
    expect(tester.widget<FormSaveBar>(find.byType(FormSaveBar)).state, FormSaveState.idle);
  });
}
