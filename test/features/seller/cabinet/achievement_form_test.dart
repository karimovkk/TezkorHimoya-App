// Yutuq formasi (2026-11-24, forma to'plami; web `AchievementsPanel` formasi
// bilan teng): bosqich va natija — glifli kartalar, soha (qidiruvli oyna) va
// sana (bugundan kech emas), kamchilik maydon ostida va hech narsa
// yuborilmaydi, yangi versiya web tanasi bilan ketadi va ✓ bilan yopiladi,
// server rad javoblari (kod, 422, butun forma, o'chgan yozuv) o'z joyida.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievement_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_done_mark.dart';

import '../../../../test_preview/fakes/seller_merits_fakes.dart';
import '../../../helpers/app_harness.dart';

final _l = lookupAppLocalizations(const Locale('uz'));
final _config = AchievementConfig.fromJson(previewAchievementConfig);

/// Tuzatish so'ralgan yozuv (a4): hamma maydon to'la, bitta dalil fayl.
Achievement _fix() =>
    Achievement.fromJson((previewAchievements['groups']! as List).cast<Map<String, dynamic>>()[3]['latest'])!;

void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 5000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Forma boshqa sahifadan ochiladi; natija [result] ga yoziladi.
Future<List<bool?>> _open(WidgetTester tester, PreviewMeritsApi api, {Achievement? source}) async {
  _tallView(tester);
  final result = <bool?>[];
  await tester.pumpWidget(
    appHarness(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => result.add(await openAchievementForm(context, config: _config, source: source)),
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

int _done(WidgetTester tester) =>
    tester.widgetList<MeritDoneMark>(find.byType(MeritDoneMark)).where((m) => m.done).length;

Future<void> _send(WidgetTester tester) async {
  await tester.tap(find.text(_l.sellerCabinetSendToReview));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

List<MeritCall> _posts(PreviewMeritsApi api) =>
    api.calls.where((c) => c.method == 'POST' && c.path == '/marketplace/me/achievements').toList();

void main() {
  testWidgets('stage and result are glyph cards from the config; a pick marks its section done', (tester) async {
    final api = PreviewMeritsApi();
    await _open(tester, api);

    expect(find.byType(FormScaffold), findsOneWidget);
    expect(find.byType(FormChoiceCards<String>), findsNWidgets(2));
    for (final label in ['Tergovgacha tekshiruv', 'Surishtiruv', 'Dastlabki tergov', 'Sud']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text("To'liq ijobiy natija"), findsOneWidget);
    expect(find.text('Qisman ijobiy natija'), findsOneWidget);
    expect(_done(tester), 0);

    await tester.tap(find.text('Sud'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qisman ijobiy natija'));
    await tester.pumpAndSettle();
    expect(_done(tester), 2);
    final stages = tester.widget<FormChoiceCards<String>>(find.byType(FormChoiceCards<String>).first);
    expect(stages.value, 'court');
    expect(stages.choices.map((c) => c.image), [
      'assets/images/glyphs/policy.png',
      'assets/images/glyphs/merit_inquiry.png',
      'assets/images/glyphs/checklist.png',
      'assets/images/glyphs/gavel.png',
    ]);
  });

  testWidgets('area and date: a searchable sheet and a date wheel (never later than today)', (tester) async {
    final api = PreviewMeritsApi();
    await _open(tester, api);

    final row = find.byKey(const ValueKey('merit-category-row'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(_l.sellerCabinetCatCriminal)));
    await tester.pumpAndSettle();
    expect(find.descendant(of: row, matching: find.text(_l.sellerCabinetCatCriminal)), findsOneWidget);

    await tester.ensureVisible(find.text(_l.sellerCabinetAchDate));
    await tester.tap(find.text(_l.sellerCabinetAchDate));
    await tester.pumpAndSettle();
    final sheet = tester.widget<DateSheet>(find.byType(DateSheet));
    final now = DateTime.now();
    expect(sheet.max, DateTime(now.year, now.month, now.day));
    await tester.tap(find.text(_l.commonDone));
    await tester.pumpAndSettle();
    expect(find.text(formatDate(DateTime(now.year, now.month, now.day))), findsOneWidget);
  });

  testWidgets('send with gaps: the first missing thing is said under its field; nothing is sent', (tester) async {
    final api = PreviewMeritsApi();
    await _open(tester, api);

    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetAchIssueStage), findsOneWidget);
    expect(_posts(api), isEmpty);

    await tester.tap(find.text('Sud'));
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetAchIssueStage), findsNothing);
    expect(find.text(_l.sellerCabinetAchIssueResult), findsOneWidget, reason: 'the next gap after a re-check');
  });

  testWidgets('a fix sends the web body, shows ✓ and closes with "sent"', (tester) async {
    final api = PreviewMeritsApi();
    final result = await _open(tester, api, source: _fix());

    await _send(tester);
    expect(_posts(api), hasLength(1));
    expect(_posts(api).single.body, {
      'source_id': 'a4',
      'process_stage': 'inquiry',
      'result_scope': 'full',
      'category_id': 'c-family',
      'achieved_at': '2024-11-20',
      'description': "Surishtiruv bosqichida ish jinoyat tarkibi yo'qligi sababli tugatildi.",
      'evidence_ids': ['e1'],
    });
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<FormSaveBar>(find.byType(FormSaveBar)).state, FormSaveState.done);
    await tester.pumpAndSettle();
    expect(find.byType(AchievementFormScreen), findsNothing);
    expect(result, [true]);
  });

  testWidgets('server refusals land where they belong', (tester) async {
    final api = PreviewMeritsApi();
    await _open(tester, api, source: _fix());

    api.submitError = ApiError(
      422,
      code: 'achievement_future_date',
      data: {
        'detail': {'code': 'achievement_future_date'},
      },
    );
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetAchErrFutureDate), findsOneWidget);
    expect(tester.widget<FormSaveBar>(find.byType(FormSaveBar)).state, FormSaveState.idle);

    api.submitError = ApiError(
      409,
      code: 'achievement_revision_already_pending',
      data: {
        'detail': {'code': 'achievement_revision_already_pending'},
      },
    );
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerCabinetAchErrFutureDate), findsNothing);
    expect(find.text(_l.sellerCabinetAchErrRevisionPending), findsOneWidget);

    api.submitError = ApiError(
      422,
      fieldErrors: const {'description': 'Tavsif juda umumiy'},
      data: {
        'detail': [
          {
            'loc': ['body', 'description'],
            'msg': 'Tavsif juda umumiy',
          },
        ],
      },
    );
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text('Tavsif juda umumiy'), findsOneWidget);
  });

  testWidgets('a record removed meanwhile: the form closes and says so', (tester) async {
    final api = PreviewMeritsApi();
    final result = await _open(tester, api, source: _fix());
    api.submitError = ApiError(
      404,
      code: 'achievement_not_found',
      data: {
        'detail': {'code': 'achievement_not_found'},
      },
    );
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.byType(AchievementFormScreen), findsNothing);
    expect(result, [false]);
    expect(find.text(_l.sellerCabinetAchErrNotFound), findsOneWidget);
  });

  testWidgets('leaving with changes asks first (one discard sheet)', (tester) async {
    final api = PreviewMeritsApi();
    await _open(tester, api);
    await tester.tap(find.text('Sud'));
    await tester.pumpAndSettle();
    await tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
    await tester.pumpAndSettle();
    expect(find.text(_l.commonDiscardTitle), findsOneWidget);
    expect(find.byType(AchievementFormScreen), findsOneWidget);
  });
}
