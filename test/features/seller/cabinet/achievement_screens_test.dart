// "Kasbiy yutuqlar" sahifasi (2026-11-24 dizayn qoidalari va web
// `AchievementsPanel` bilan tenglik): kirishda «Hammasi» birinchi va
// tanlangan, filtr bitta qatorda va silliq almashadi, kartaning bosh qismi
// "Batafsil"ni ochadi, yangi versiya qoidalari, qo'shish, 403 / yurist —
// qulf, bo'sh holat va jonli hodisalar. Ma'lumot — xotiradagi soxta API.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/achievement_live.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievement_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievements_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/achievement_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_empty_card.dart';

import '../../../../test_preview/fakes/seller_merits_fakes.dart';
import '../../../helpers/app_harness.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<PreviewMeritsApi> _pump(WidgetTester tester, {PreviewMeritsApi? api, String role = 'advokat'}) async {
  final a = api ?? PreviewMeritsApi();
  _tallView(tester);
  await tester.pumpWidget(
    appHarness(
      const AchievementsScreen(),
      overrides: sellerMeritsOverrides(role: role, api: a),
    ),
  );
  await tester.pumpAndSettle();
  return a;
}

CapsuleFilterBar<AchievementFilter> _bar(WidgetTester tester) =>
    tester.widget<CapsuleFilterBar<AchievementFilter>>(find.byType(CapsuleFilterBar<AchievementFilter>));

Future<void> _tapPill(WidgetTester tester, String label) async {
  final pill = find.descendant(of: find.byType(CapsuleFilterBar<AchievementFilter>), matching: find.text(label));
  await tester.ensureVisible(pill);
  await tester.pumpAndSettle();
  await tester.tap(pill);
}

void main() {
  testWidgets('entry: «Hammasi» is first and selected, every card shows, no stat tiles', (tester) async {
    await _pump(tester);

    final bar = _bar(tester);
    expect(bar.value, AchievementFilter.all, reason: 'no auto-selected filter on entry');
    expect(bar.items.map((i) => i.value), [
      AchievementFilter.all,
      AchievementFilter.approved,
      AchievementFilter.pending,
      AchievementFilter.returned,
    ]);
    expect(bar.items.map((i) => i.count), [5, 1, 2, 2]);
    expect(find.byType(AchievementCard), findsNWidgets(5));
    expect(find.byType(FilterSwitcher), findsOneWidget);
    expect(find.byType(Wrap), findsNothing, reason: 'no wrapped rows');
    expect(find.text(_l.sellerMeritsAchTitle), findsOneWidget, reason: 'glyph hero');
    expect(find.text(_l.sellerCabinetSumTotal), findsNothing);
    expect(find.text(_l.sellerCabinetAchAdd), findsOneWidget);
  });

  testWidgets('a status capsule changes the cards smoothly; «Hammasi» brings all back', (tester) async {
    await _pump(tester);

    await _tapPill(tester, _l.sellerProfileV3FilterReturned);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // O'tish paytida eski va yangi mazmun ustma-ust (eski so'nmoqda).
    expect(find.byType(AchievementCard), findsNWidgets(5 + 2));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementCard), findsNWidgets(2));
    expect(find.text("Qarorning to'liq nusxasini yuklang"), findsOneWidget);
    expect(find.text("Hujjatda natija ko'rinmaydi."), findsOneWidget);

    await _tapPill(tester, _l.commonAll);
    await tester.pumpAndSettle();
    expect(find.byType(AchievementCard), findsNWidgets(5));
  });

  testWidgets('the card head opens the details: your text, the public text, files, dates, steps', (tester) async {
    await _pump(tester);
    expect(find.text(_l.sellerMeritsYourText), findsNothing);

    await tester.tap(find.text('Sud').first);
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerMeritsYourText), findsOneWidget);
    expect(find.text(_l.sellerMeritsPublicText), findsOneWidget);
    expect(find.text("Apellyatsiya sudida himoyalanuvchi to'liq oqlandi."), findsOneWidget);
    expect(find.text('apellyatsiya_qarori.pdf'), findsOneWidget);
    expect(find.text('ajrim_nusxasi.jpg'), findsOneWidget);
    expect(find.text(_l.sellerMeritsSentOn('02.10.2025')), findsOneWidget);
    expect(find.text(_l.sellerMeritsDecidedOn('04.10.2025')), findsOneWidget);
    expect(find.text(_l.sellerProfileV3ReviewSteps), findsOneWidget);

    await tester.tap(find.text('Sud').first);
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerMeritsYourText), findsNothing);
  });

  testWidgets('notes on the card: software check skipped, the approved one stays while a new one is checked', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text(_l.sellerCabinetAchAiManual), findsOneWidget);
    expect(find.text(_l.sellerCabinetAchPendingKeeps), findsOneWidget);
    expect(find.text(_l.sellerCabinetAchStatusAi), findsOneWidget);
  });

  testWidgets('revisions: none while under review; "fix and resend" opens the form on the latest record', (
    tester,
  ) async {
    await _pump(tester);
    // a1 (tasdiqlangan) va a5 (rad etilgan) — yangi versiya; a4 — tuzatish; a2, a3 — tekshiruvda (amal yo'q).
    expect(find.text(_l.sellerCabinetAchRevise), findsNWidgets(2));
    expect(find.text(_l.sellerCabinetExpFixAndResend), findsOneWidget);
    expect(find.byType(InlineAction), findsNWidgets(3));

    await tester.ensureVisible(find.text(_l.sellerCabinetExpFixAndResend));
    await tester.tap(find.text(_l.sellerCabinetExpFixAndResend));
    await tester.pumpAndSettle();
    final form = tester.widget<AchievementFormScreen>(find.byType(AchievementFormScreen));
    expect(form.source?.id, 'a4');
    expect(form.config.stages, hasLength(4));
  });

  testWidgets('add: the form opens; a failed form config says so and the page stays', (tester) async {
    await _pump(tester);
    await tester.tap(find.text(_l.sellerCabinetAchAdd));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementFormScreen), findsOneWidget);
    expect(find.byType(FormScaffold), findsOneWidget);
  });

  testWidgets('add: the form config failed — an error message, no form', (tester) async {
    await _pump(tester, api: PreviewMeritsApi(configError: ApiError(500)));
    await tester.tap(find.text(_l.sellerCabinetAchAdd));
    await tester.pumpAndSettle();
    expect(find.byType(AchievementFormScreen), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('403 from the backend: a lock card and no add button (web "advocateOnly")', (tester) async {
    await _pump(tester, api: PreviewMeritsApi(listError: ApiError(403)));
    expect(find.text(_l.sellerCabinetAchAdvocateOnly), findsOneWidget);
    expect(find.text(_l.sellerCabinetAchAdd), findsNothing);
    expect(find.byType(CapsuleFilterBar<AchievementFilter>), findsNothing);
  });

  testWidgets('a yurist sees the lock card; nothing is requested', (tester) async {
    final api = await _pump(tester, role: 'yurist');
    expect(find.text(_l.sellerCabinetAchAdvocateOnly), findsOneWidget);
    expect(find.text(_l.sellerCabinetAchAdd), findsNothing);
    expect(api.calls.where((c) => c.path.startsWith('/marketplace/me/achievements')), isEmpty);
  });

  testWidgets('empty: a glyph card with the four stages, no filter', (tester) async {
    await _pump(tester, api: PreviewMeritsApi(achievements: false));
    expect(find.byType(MeritEmptyCard), findsOneWidget);
    expect(find.text(_l.sellerCabinetAchEmptyTitle), findsOneWidget);
    expect(find.byType(CapsuleFilterBar<AchievementFilter>), findsNothing);
    final card = tester.widget<MeritEmptyCard>(find.byType(MeritEmptyCard));
    expect(card.glyphs, hasLength(4));
  });

  testWidgets('live events say what happened (web live.*)', (tester) async {
    final live = StreamController<AchievementLive>.broadcast();
    addTearDown(live.close);
    _tallView(tester);
    await tester.pumpWidget(
      appHarness(
        const AchievementsScreen(),
        overrides: [...sellerMeritsOverrides(), achievementLiveProvider.overrideWith((ref) => live.stream)],
      ),
    );
    await tester.pumpAndSettle();

    live.add((kind: 'reviewed', seq: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(_l.sellerMeritsAchLiveReviewed), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    live.add((kind: 'ai_analysis_completed', seq: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(_l.sellerMeritsAchLiveAi), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    live.add((kind: 'review_chat_opened', seq: 3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(_l.sellerMeritsAchLiveChat), findsOneWidget);
  });
}
