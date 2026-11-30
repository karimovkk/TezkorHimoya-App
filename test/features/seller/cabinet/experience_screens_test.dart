// "Ish tajribasi" sahifasi (2026-11-24 dizayn qoidalari va web
// `ExperiencePanel` ikkala turi bilan tenglik): kirishda «Hammasi» birinchi
// va tanlangan — ikkala bo'lim ko'rinadi; tur tanlansa faqat u va o'z
// "qo'shish" tugmasi; «Hammasi»da qo'shish turini so'raydi; bo'sh holat;
// yurist; tarix oynasi (versiyalar, qarorlar, tekshiruvchi); tekshiruvni
// bekor qilish; jonli qaror. Ma'lumot — xotiradagi soxta API.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/experience_live.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/experience_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/experience_history_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/experience_kind_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_empty_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_section_header.dart';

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
      const ExperienceScreen(),
      overrides: sellerMeritsOverrides(role: role, api: a),
    ),
  );
  await tester.pumpAndSettle();
  return a;
}

Finder _pill(String label) => find.descendant(of: find.byType(CapsuleFilterBar<String>), matching: find.text(label));

Future<void> _tapPill(WidgetTester tester, String label) async {
  await tester.ensureVisible(_pill(label));
  await tester.pumpAndSettle();
  await tester.tap(_pill(label));
  await tester.pumpAndSettle();
}

String _head(String title, int n) => '$title · $n';

void main() {
  testWidgets('advocate entry: «Hammasi» is first and selected; both sections show with counts', (tester) async {
    await _pump(tester);

    final bar = tester.widget<CapsuleFilterBar<String>>(find.byType(CapsuleFilterBar<String>));
    expect(bar.value, '', reason: 'no auto-selected kind on entry');
    expect(bar.items.map((i) => (i.value, i.count)), [
      ('', 4),
      (ExperienceItem.categoryKind, 3),
      (ExperienceItem.preAdvocateKind, 1),
    ]);
    expect(find.text(_head(_l.sellerMeritsExpCategorySection, 3)), findsOneWidget);
    expect(find.text(_head(_l.sellerMeritsExpPreSection, 1)), findsOneWidget);
    expect(find.byType(ExperienceCard), findsNWidgets(4));
    expect(find.byType(FilterSwitcher), findsOneWidget);
    expect(find.text(_l.sellerCabinetExpAdd), findsOneWidget);
  });

  testWidgets('a kind capsule shows only its section and its own add button', (tester) async {
    await _pump(tester);

    await _tapPill(tester, _l.sellerCabinetExpTabPre);
    expect(find.byType(ExperienceCard), findsOneWidget);
    expect(find.text('Toshkent shahar prokuraturasi'), findsOneWidget);
    expect(find.byType(MeritSectionHeader), findsOneWidget);
    await tester.tap(find.text(_l.sellerCabinetPreAdd));
    await tester.pumpAndSettle();
    expect(tester.widget<ExperienceFormScreen>(find.byType(ExperienceFormScreen)).kind, ExperienceItem.preAdvocateKind);
    expect(find.byType(ExperienceKindSheet), findsNothing, reason: 'the kind is already chosen');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    await _tapPill(tester, _l.sellerCabinetExpTabCategory);
    expect(find.byType(ExperienceCard), findsNWidgets(3));
    await tester.tap(find.text(_l.sellerCabinetExpAdd));
    await tester.pumpAndSettle();
    expect(tester.widget<ExperienceFormScreen>(find.byType(ExperienceFormScreen)).kind, ExperienceItem.categoryKind);
  });

  testWidgets('«Hammasi»: add asks which kind first (sheet with two glyph cards)', (tester) async {
    await _pump(tester);
    await tester.tap(find.text(_l.sellerCabinetExpAdd));
    await tester.pumpAndSettle();
    expect(find.byType(ExperienceKindSheet), findsOneWidget);
    expect(find.text(_l.sellerMeritsKindTitle), findsOneWidget);

    await tester.tap(find.text(_l.sellerMeritsKindPreText));
    await tester.pumpAndSettle();
    expect(find.byType(ExperienceKindSheet), findsNothing);
    expect(tester.widget<ExperienceFormScreen>(find.byType(ExperienceFormScreen)).kind, ExperienceItem.preAdvocateKind);
  });

  testWidgets('empty advocate: no capsules, two compact empty cards; add still asks the kind', (tester) async {
    await _pump(tester, api: PreviewMeritsApi(experience: false, preEmployment: false));
    expect(find.byType(CapsuleFilterBar<String>), findsNothing);
    expect(find.byType(MeritEmptyCard), findsNWidgets(2));
    expect(find.text(_l.sellerCabinetExpEmptyTitle), findsOneWidget);
    expect(find.text(_l.sellerCabinetPreEmptyTitle), findsOneWidget);
    await tester.tap(find.text(_l.sellerCabinetExpAdd));
    await tester.pumpAndSettle();
    expect(find.byType(ExperienceKindSheet), findsOneWidget);
  });

  testWidgets('a yurist: category experience only, no capsules and no section heads', (tester) async {
    await _pump(tester, role: 'yurist');
    expect(find.byType(CapsuleFilterBar<String>), findsNothing);
    expect(find.byType(MeritSectionHeader), findsNothing);
    expect(find.byType(ExperienceCard), findsNWidgets(3));
    expect(find.text('Toshkent shahar prokuraturasi'), findsNothing);
    await tester.tap(find.text(_l.sellerCabinetExpAdd));
    await tester.pumpAndSettle();
    expect(tester.widget<ExperienceFormScreen>(find.byType(ExperienceFormScreen)).kind, ExperienceItem.categoryKind);
  });

  testWidgets('cards: years, revisions, the approved one stays during a review, the operator note', (tester) async {
    await _pump(tester);
    expect(find.text(_l.sellerCabinetExpApprovedYears('12')), findsOneWidget);
    expect(find.text(_l.sellerMeritsRevisions(3)), findsOneWidget);
    expect(find.text(_l.sellerMeritsExpPendingKeeps), findsOneWidget);
    expect(find.text("Ish joyidan ma'lumotnoma yuklang, sanalar ko'rinsin."), findsOneWidget);
    expect(find.text('${_l.sellerCabinetCatFamily} · Ajrashish'), findsOneWidget);
    expect(find.text(_l.sellerCabinetExpFixAndResend), findsOneWidget);
    expect(find.text(_l.sellerCabinetExpCancelPending), findsOneWidget);
    expect(find.text(_l.commonEdit), findsNWidgets(2), reason: 'approved records: a new version');
  });

  testWidgets('history: versions, operator decisions with the reviewer (no grey capitals)', (tester) async {
    await _pump(tester);
    await tester.tap(find.text(_l.sellerCabinetHistoryOpen).first);
    await tester.pumpAndSettle();
    final sheet = find.byType(ExperienceHistorySheet);
    expect(sheet, findsOneWidget);
    Finder inSheet(Finder f) => find.descendant(of: sheet, matching: f);
    expect(inSheet(find.text(_l.sellerCabinetHistoryVersions)), findsOneWidget);
    expect(find.text(_l.sellerCabinetHistoryVersions.toUpperCase()), findsNothing);
    expect(inSheet(find.text(_l.sellerCabinetVersionN('3'))), findsOneWidget);
    expect(inSheet(find.text(_l.sellerCabinetHistoryChanges)), findsOneWidget);
    expect(inSheet(find.textContaining('Kamola Usmonova')), findsNWidgets(2));
    expect(inSheet(find.text('Lavozim sanalarini aniqlashtiring.')), findsOneWidget);
  });

  testWidgets('cancel a review: asks first, then POST …/cancel and a message', (tester) async {
    final api = await _pump(tester);
    await tester.tap(find.text(_l.sellerCabinetExpCancelPending));
    await tester.pumpAndSettle();
    expect(find.text(_l.sellerProfileV3ExpCancelTitle), findsOneWidget);
    await tester.tap(find.text(_l.sellerCabinetExpCancelPending).last);
    await tester.pumpAndSettle();
    expect(
      api.calls.where((c) => c.method == 'POST' && c.path == '/marketplace/me/experience/x2/cancel'),
      hasLength(1),
    );
    expect(find.text(_l.sellerCabinetExpCancelled), findsOneWidget);
  });

  testWidgets('live decisions say what happened (web live.reviewed / live.chat)', (tester) async {
    final live = StreamController<ExperienceLive>.broadcast();
    addTearDown(live.close);
    _tallView(tester);
    await tester.pumpWidget(
      appHarness(
        const ExperienceScreen(),
        overrides: [...sellerMeritsOverrides(), experienceLiveProvider.overrideWith((ref) => live.stream)],
      ),
    );
    await tester.pumpAndSettle();
    live.add((kind: 'reviewed', seq: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(_l.sellerMeritsExpLiveReviewed), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    live.add((kind: 'review_chat_opened', seq: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(_l.sellerMeritsExpLiveChat), findsOneWidget);
  });
}
