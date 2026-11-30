// Tezkor advokat — so'rov sahifasi (2026-11-21, v3 — Buyurtma sahifasi uslubi):
//   flutter test test_preview/urgent_request_preview_test.dart
//   → build/previews/urgent_request_*.png
//
// Har holat haqiqiy sahifa va yo'llar bilan ("orqaga" ko'rinadi): nom va
// "Yuborildi", ish kartasi ichida holat qatori (qidirilmoqda — jonli lupa) va
// bitta amal; qidirilmoqda, qabul qilindi, belgilandi, guruh, jonli qo'ng'iroq,
// yakunlandi (baholash oynasi), baholangan, bekor qilingan, muddati o'tgan;
// qorong'i tema, 320 pt × ru / kirill × matn ×1,3 va ×2, bekor qilish oynasi.
// Ma'lumot — xotiradagi soxta backend (tarmoq yo'q), vaqt qotirilgan
// (`UrgentCaseCard.debugClock`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_request_detail_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';

import '../test/features/urgent/urgent_request_fixtures.dart';
import 'preview_harness.dart';

const _screen = Size(393, 852);

/// Daraxt yopiladi: jonli belgilar va soatlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Bitta sahifani chizib saqlaydi ([keep] — daraxt ochiq qoladi: bosish, oyna).
Future<void> _shot(
  WidgetTester tester,
  String name,
  String id, {
  Size size = _screen,
  bool dark = false,
  String lang = 'uz',
  double textScale = 1,
  bool keep = false,
}) async {
  final router = urgentPageRouter(id);
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: urgentPageOverrides(FakeUrgentBackend()),
    size: size,
    dark: dark,
    lang: lang,
    textScale: textScale,
  );
  if (!keep) await _close(tester);
}

/// Butun sahifa: avval ekran o'lchamida chiziladi, ro'yxat uzunligi o'lchanadi,
/// so'ng aynan shu balandlikda qayta chiziladi.
Future<void> _full(
  WidgetTester tester,
  String name,
  String id, {
  double width = 393,
  bool dark = false,
  String lang = 'uz',
  double textScale = 1,
}) async {
  await _shot(
    tester,
    '_urgent_probe',
    id,
    size: Size(width, 852),
    dark: dark,
    lang: lang,
    textScale: textScale,
    keep: true,
  );
  final pos = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
  final extent = pos.maxScrollExtent;
  await _close(tester);
  await _shot(tester, name, id, size: Size(width, 852 + extent), dark: dark, lang: lang, textScale: textScale);
}

/// Joriy kadr (ochiq oyna bilan): `savePreview` qo'ygan tashqi `RepaintBoundary`.
Future<void> _snap(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Oyna ochilishi va rasmlar o'qilishi uchun haqiqiy vaqt bilan kadrlar.
Future<void> _settle(WidgetTester tester, [int ms = 1200]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

AppLocalizations _l(WidgetTester tester) => AppLocalizations.of(tester.element(find.byType(UrgentRequestDetailScreen)));

/// Kapsulani ochadi.
Future<void> _open(WidgetTester tester, String title) async {
  final f = find.descendant(of: find.byType(InfoCapsule), matching: find.text(title));
  await tester.ensureVisible(f);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(f);
  await _settle(tester, 600);
}

void main() {
  setUpAll(loadPreviewFonts);
  // Jonli belgilar aniq bir lahzada, vaqt qotirilgan — har safar bir xil rasm.
  setUp(() {
    IconBadge.debugPhaseOverride = 0.3;
    // ignore: invalid_use_of_visible_for_testing_member
    UrgentCaseCard.debugClock = () => urgentPageNow;
  });
  tearDown(() {
    IconBadge.debugPhaseOverride = null;
    // ignore: invalid_use_of_visible_for_testing_member
    UrgentCaseCard.debugClock = null;
  });
  tearDownAll(() {
    final probe = File('build/previews/_urgent_probe.png');
    if (probe.existsSync()) probe.deleteSync();
  });

  testWidgets('urgent request: every state', (tester) async {
    await _shot(tester, 'urgent_request_searching', UrgentPageIds.searching);
    await _shot(tester, 'urgent_request_accepted', UrgentPageIds.accepted);
    await _shot(tester, 'urgent_request_scheduled', UrgentPageIds.scheduled);
    await _shot(tester, 'urgent_request_group', UrgentPageIds.group);
    await _shot(tester, 'urgent_request_live', UrgentPageIds.live);
    await _full(tester, 'urgent_request_live_full', UrgentPageIds.live);
    await _shot(tester, 'urgent_request_live_video', UrgentPageIds.liveVideo);
    await _shot(tester, 'urgent_request_working', UrgentPageIds.working);
    await _shot(tester, 'urgent_request_done', UrgentPageIds.done);
    await _full(tester, 'urgent_request_done_full', UrgentPageIds.done);
    await _shot(tester, 'urgent_request_rated', UrgentPageIds.rated);
    await _shot(tester, 'urgent_request_cancelled', UrgentPageIds.cancelled);
    await _shot(tester, 'urgent_request_expired', UrgentPageIds.expired);
    await _shot(tester, 'urgent_request_long', UrgentPageIds.longId, size: const Size(320, 852));
  });

  testWidgets('urgent request: open capsules, rating, cancel sheet', (tester) async {
    // Guruh: hamma ism va tarix ochiq.
    await _shot(tester, '_urgent_probe', UrgentPageIds.group, size: const Size(393, 1900), keep: true);
    await _open(tester, _l(tester).urgentReqDetails);
    await _open(tester, _l(tester).urgentReqHistory);
    await tester.pumpAndSettle();
    await _snap(tester, 'urgent_request_group_details');
    await _close(tester);

    // Baholash: panelga surilgan, 4 yulduz tanlangan.
    await _shot(tester, '_urgent_probe', UrgentPageIds.done, keep: true);
    final star = find.byTooltip(_l(tester).urgentRateStar(4));
    await tester.ensureVisible(star);
    await _settle(tester, 600);
    await tester.tap(star);
    await _settle(tester, 600);
    await _snap(tester, 'urgent_request_rating');
    await _close(tester);

    // Bekor qilish — pastki oyna (sabab ixtiyoriy).
    await _shot(tester, '_urgent_probe', UrgentPageIds.searching, keep: true);
    await _open(tester, _l(tester).ordersReviewProblemTitle);
    final cancel = find.widgetWithText(WideButton, _l(tester).urgentCancelRequest);
    await tester.ensureVisible(cancel);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(cancel);
    await _settle(tester);
    await _snap(tester, 'urgent_request_cancel_sheet');
    await _close(tester);
  });

  testWidgets('urgent request: dark theme and 320 pt, ru, text ×1.3', (tester) async {
    await _shot(tester, 'urgent_request_live_dark', UrgentPageIds.live, dark: true);
    await _shot(tester, 'urgent_request_done_dark', UrgentPageIds.done, dark: true);
    await _shot(tester, 'urgent_request_searching_dark', UrgentPageIds.searching, dark: true);
    await _full(tester, 'urgent_request_live_320_ru13', UrgentPageIds.live, width: 320, lang: 'ru', textScale: 1.3);
    await _full(
      tester,
      'urgent_request_searching_320_ru2',
      UrgentPageIds.searching,
      width: 320,
      lang: 'ru',
      textScale: 2,
    );
    await _full(tester, 'urgent_request_group_320_ru13', UrgentPageIds.group, width: 320, lang: 'ru', textScale: 1.3);
    await _full(
      tester,
      'urgent_request_done_320_cyrl13',
      UrgentPageIds.done,
      width: 320,
      lang: 'uz_Cyrl',
      textScale: 1.3,
    );
  });
}
