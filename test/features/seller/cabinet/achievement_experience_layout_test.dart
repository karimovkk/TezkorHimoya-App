// "Kasbiy yutuqlar" va "Ish tajribasi" (2026-11-24) haqiqiy shriftlar bilan:
// 320 / 375 / 393 / 430 pt × uz / uz_Cyrl / ru / en × tizim matni ×1 / ×1,3 /
// ×2 — ro'yxatlar (kartalarning "Batafsil"i ochiq), formalar (yangi va
// tuzatish, ikki lavozim), tur tanlash va tarix oynalari: hech narsa "…"
// bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib ketmaydi; filtr
// kapsulalari bitta qatorda; bosiladigan joylar ≥ 48 pt. Ma'lumot — xotiradagi
// soxta API (tarmoq yo'q).
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievement_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievements_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/achievement_card.dart';

import '../../../../test_preview/fakes/seller_merits_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

final _config = AchievementConfig.fromJson(previewAchievementConfig);

Achievement _fix() =>
    Achievement.fromJson((previewAchievements['groups']! as List).cast<Map<String, dynamic>>()[3]['latest'])!;

final _edit = ExperienceItem.fromJson(const {
  'id': 'x1',
  'status': 'approved',
  'experience_kind': 'category_experience',
  'category_id': 'c-family',
  'subcategory_id': 's-divorce',
  'workplace': '"Adolat" advokatlik byurosi',
  'positions': [
    {'title': 'Advokat', 'started_at': '2016-02-01T00:00:00Z', 'is_current': true},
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

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
  String role = 'advokat',
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: sellerMeritsOverrides(role: role),
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan
/// (matn maydonlarining ichki yozuvlari bundan mustasno).
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Matn maydonlarining yorlig'i, yo'riqnomasi va xatosi ham "…" bilan kesilmaydi.
void _expectFieldsWhole(WidgetTester tester, String where) {
  for (final e in find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "${p.text.toPlainText()}" is cut');
  }
}

/// Filtr kapsulalari bitta qatorda (hammasining tepasi bir xil).
void _expectOneRow(WidgetTester tester, String where) {
  for (final bar in find.byWidgetPredicate((w) => w is CapsuleFilterBar).evaluate()) {
    final tops = <double>{};
    for (final t in find.descendant(of: find.byWidget(bar.widget), matching: find.byType(RichText)).evaluate()) {
      final box = t.renderObject! as RenderBox;
      if (!box.attached || !box.hasSize) continue;
      tops.add((box.localToGlobal(Offset.zero).dy).roundToDouble());
    }
    // Nom va son bir qatorda — yuqori chetlari bir necha pt farq qilishi mumkin.
    if (tops.isEmpty) continue;
    final spread = tops.reduce((a, b) => a > b ? a : b) - tops.reduce((a, b) => a < b ? a : b);
    expect(spread, lessThan(20), reason: '$where: capsules wrap to a second row');
  }
}

/// Kartalarning bosh qismi bosiladi — "Batafsil" ochiladi (ichi ham tekshirilsin).
Future<void> _openCards(WidgetTester tester) async {
  final cards = find.byType(AchievementCard);
  final n = cards.evaluate().length;
  for (var i = 0; i < n; i++) {
    final head = find.descendant(of: cards.at(i), matching: find.byType(InkWell)).first;
    await tester.ensureVisible(head);
    await tester.pumpAndSettle();
    await tester.tap(head, warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('pages and forms: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          Future<void> page(String where, Widget screen, double tall, {String role = 'advokat'}) async {
            await _pump(tester, screen, width: width, lang: lang, scale: scale, height: tall * scale + 600, role: role);
            if (screen is AchievementsScreen) await _openCards(tester);
            _expectWhole(tester, where);
            _expectFieldsWhole(tester, where);
            _expectOneRow(tester, where);
            await _close(tester);
          }

          await page('achievements', const AchievementsScreen(), 3400);
          await page('experience', const ExperienceScreen(), 3200);
          await page('experience (yurist)', const ExperienceScreen(), 2400, role: 'yurist');
          await page('achievement form', AchievementFormScreen(config: _config), 2600);
          await page('achievement fix', AchievementFormScreen(config: _config, source: _fix()), 2700);
          await page('experience form', ExperienceFormScreen(kind: ExperienceItem.categoryKind, source: _edit), 3400);
          await page('experience form (new)', const ExperienceFormScreen(kind: ExperienceItem.categoryKind), 2800);
          await page('pre-advocate form', const ExperienceFormScreen(kind: ExperienceItem.preAdvocateKind), 2600);
        });
      }
    }
  }

  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('sheets: kind chooser and history ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          Future<void> sheet(String where, String button) async {
            await _pump(tester, const ExperienceScreen(), width: width, lang: lang, scale: scale, height: 1400);
            final f = find.text(button).first;
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
            expect(find.byType(BottomSheet), findsOneWidget, reason: where);
            _expectWhole(tester, where);
            await _close(tester);
          }

          await sheet('kind sheet', l.sellerCabinetExpAdd);
          await sheet('history sheet', l.sellerCabinetHistoryOpen);
        });
      }
    }
  }

  testWidgets('tap targets are at least 48 pt', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (name, screen, tall) in <(String, Widget, double)>[
      ('achievements', const AchievementsScreen(), 3000),
      ('experience', const ExperienceScreen(), 3000),
    ]) {
      await _pump(tester, screen, width: 393, lang: 'uz', height: tall);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: name);
      await _close(tester);
    }
    semantics.dispose();
  });

  // Formalar: matn maydonining semantik to'rtburchagi `FormTextRow` ichidagi
  // maydonning o'zi (yadro to'plami — handoff), lekin bosiladigan joy butun
  // qator (≥ 56 pt). Qolgan hamma bosiladigan narsa — ≥ 48 pt.
  testWidgets('forms: every row and button is at least 48 pt (text rows — the whole row)', (tester) async {
    for (final (name, screen, tall) in <(String, Widget, double)>[
      ('achievement form', AchievementFormScreen(config: _config, source: _fix()), 2600),
      ('experience form', ExperienceFormScreen(kind: ExperienceItem.categoryKind, source: _edit), 3200),
    ]) {
      await _pump(tester, screen, width: 393, lang: 'uz', height: tall);
      // Tugma ichidagi `InkWell` (40 pt) — tugmaning o'zi 48 pt joy oladi (u alohida tekshiriladi).
      final inButtons = find.descendant(of: find.byType(IconButton), matching: find.byType(InkWell)).evaluate().toSet();
      for (final e in [
        ...find.byType(InkWell).evaluate().where((e) => !inButtons.contains(e)),
        ...find.byType(FormTextRow).evaluate(),
        ...find.byType(IconButton).evaluate(),
      ]) {
        final box = e.renderObject! as RenderBox;
        if (!box.attached || !box.hasSize || box.size.isEmpty) continue;
        expect(
          box.size.height,
          greaterThanOrEqualTo(48),
          reason: '$name: ${e.widget.runtimeType} is too short (${e.debugGetCreatorChain(4)})',
        );
        expect(box.size.width, greaterThanOrEqualTo(48), reason: '$name: ${e.widget.runtimeType} is too narrow');
      }
      await _close(tester);
    }
  });
}
