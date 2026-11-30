// Advokatning "Kasbiy yutuqlar" va "Ish tajribasi" sahifalari (2026-11-24 —
// web bilan to'liq teng, ilova uslubida; egasi: "tajriba va yutuqlar webdagi
// bilan bir xil bo'lsin, dizayn moslab"): ro'yxatlar («Hammasi» birinchi va
// tanlangan, bitta qatorli filtr, glifli bosh), kartalar (holat, operator
// izohi, "Batafsil"), formalar (forma to'plami), tur tanlash va tarix
// oynalari — iPhone 11 Pro o'lchamida (375 × 812 pt, xavfsiz hudud 44 / 34),
// haqiqiy shriftlar bilan:
//
//   flutter test test_preview/seller_merits_preview_test.dart
//   → build/previews/seller_merits_*.png
//
// OLDIN / KEYIN taxtalari: seller_merits_before_after_*.png (oldingi rasmlar —
// build/previews/seller_merits_before/). Tarmoq yo'q.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievement_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/achievements_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/experience_screen.dart';

import 'fakes/seller_merits_fakes.dart';
import 'preview_harness.dart';

typedef _Phone = ({Size size, double top, double bottom});

const _Phone _iphone = (size: Size(375, 812), top: 44, bottom: 34);

void _insets(WidgetTester tester, _Phone phone) {
  final insets = FakeViewPadding(top: phone.top * 3, bottom: phone.bottom * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Joriy kadr (vaqtni surmasdan) — `build/previews/<name>.png`.
Future<void> _grab(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Sahifa boshqa sahifa ustida ochiladi ("orqaga" ko'rinadi), ilovadagidek.
class _Pushed extends StatefulWidget {
  const _Pushed(this.child);

  final Widget child;

  @override
  State<_Pushed> createState() => _PushedState();
}

class _PushedState extends State<_Pushed> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => widget.child));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget screen, {
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  String role = 'advokat',
  PreviewMeritsApi? api,
  Size? size,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  _insets(tester, _iphone);
  await savePreview(
    tester,
    name,
    _Pushed(screen),
    overrides: sellerMeritsOverrides(role: role, api: api),
    lang: lang,
    textScale: scale,
    dark: dark,
    size: size ?? _iphone.size,
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(f);
  await _settle(tester);
}

/// OLDIN (oldingi rasm) va KEYIN (shu kodning rasmi) — yonma-yon.
Widget _board(String before, String after, String beforeLabel, String afterLabel) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    Widget pane(String label, String path) => Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Expanded(child: Image.memory(File(path).readAsBytesSync(), fit: BoxFit.contain)),
        ],
      ),
    );
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [pane(beforeLabel, before), const SizedBox(width: 16), pane(afterLabel, after)]),
      ),
    );
  },
);

Future<void> _beforeAfter(WidgetTester tester, String name, String before, String after) async {
  final old = 'build/previews/seller_merits_before/$before.png';
  if (!File(old).existsSync()) return;
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await savePreview(
    tester,
    name,
    _board(old, 'build/previews/$after.png', 'Oldin', 'Keyin'),
    size: const Size(800, 900),
  );
}

final _config = AchievementConfig.fromJson(previewAchievementConfig);

void main() {
  setUpAll(loadPreviewFonts);

  group('achievements', () {
    testWidgets('list: «Hammasi» selected, one-row filter, cards (uz, ru, ×1.3, dark)', (tester) async {
      await _shot(tester, 'seller_merits_ach', const AchievementsScreen());
      await _shot(tester, 'seller_merits_ach_ru', const AchievementsScreen(), lang: 'ru');
      await _shot(tester, 'seller_merits_ach_x1.3', const AchievementsScreen(), scale: 1.3);
      await _shot(tester, 'seller_merits_ach_dark', const AchievementsScreen(), dark: true);
      await _shot(tester, 'seller_merits_ach_full', const AchievementsScreen(), size: const Size(375, 2900));
    });

    testWidgets('card details, filter switching frames, empty, locked', (tester) async {
      await _shot(tester, 'seller_merits_ach_open', const AchievementsScreen(), size: const Size(375, 1500));
      final l = lookupAppLocalizations(const Locale('uz'));
      await _tap(tester, find.text('Sud').first);
      await _grab(tester, 'seller_merits_ach_details');

      await _shot(tester, 'seller_merits_ach_switch_0', const AchievementsScreen());
      await tester.ensureVisible(find.text(l.sellerProfileV3FilterReturned));
      await _settle(tester);
      await tester.tap(find.text(l.sellerProfileV3FilterReturned));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      await _grab(tester, 'seller_merits_ach_switch_1');
      await tester.pump(const Duration(milliseconds: 90));
      await _grab(tester, 'seller_merits_ach_switch_2');
      await _settle(tester);
      await _grab(tester, 'seller_merits_ach_switch_3');

      await _shot(
        tester,
        'seller_merits_ach_empty',
        const AchievementsScreen(),
        api: PreviewMeritsApi(achievements: false),
      );
      await _shot(tester, 'seller_merits_ach_yurist', const AchievementsScreen(), role: 'yurist');
    });

    testWidgets('form: new, scrolled, errors, revision', (tester) async {
      await _shot(tester, 'seller_merits_ach_form', AchievementFormScreen(config: _config));
      await _shot(tester, 'seller_merits_ach_form_ru', AchievementFormScreen(config: _config), lang: 'ru');
      await _shot(
        tester,
        'seller_merits_ach_form_full',
        AchievementFormScreen(config: _config),
        size: const Size(375, 2700),
      );
      final l = lookupAppLocalizations(const Locale('uz'));
      await _tap(tester, find.text(l.sellerCabinetSendToReview));
      await _grab(tester, 'seller_merits_ach_form_errors');

      final source = Achievement.fromJson(
        (previewAchievements['groups']! as List).cast<Map<String, dynamic>>()[3]['latest'],
      );
      await _shot(
        tester,
        'seller_merits_ach_form_fix',
        AchievementFormScreen(config: _config, source: source),
        size: const Size(375, 2700),
      );
    });
  });

  group('experience', () {
    testWidgets('list: both sections under «Hammasi», a kind filter, empty, yurist', (tester) async {
      await _shot(tester, 'seller_merits_exp', const ExperienceScreen());
      await _shot(tester, 'seller_merits_exp_full', const ExperienceScreen(), size: const Size(375, 3300));
      await _shot(tester, 'seller_merits_exp_ru', const ExperienceScreen(), lang: 'ru');
      await _shot(tester, 'seller_merits_exp_dark', const ExperienceScreen(), dark: true);
      final l = lookupAppLocalizations(const Locale('uz'));
      await _shot(tester, 'seller_merits_exp_pre_0', const ExperienceScreen());
      await _tap(tester, find.text(l.sellerCabinetExpTabPre));
      await _grab(tester, 'seller_merits_exp_pre');
      await _shot(
        tester,
        'seller_merits_exp_empty',
        const ExperienceScreen(),
        api: PreviewMeritsApi(experience: false, preEmployment: false),
      );
      await _shot(tester, 'seller_merits_exp_yurist', const ExperienceScreen(), role: 'yurist');
    });

    testWidgets('sheets: kind chooser and history', (tester) async {
      final l = lookupAppLocalizations(const Locale('uz'));
      await _shot(tester, 'seller_merits_exp_host', const ExperienceScreen());
      await _tap(tester, find.text(l.sellerCabinetExpAdd));
      await _grab(tester, 'seller_merits_exp_kind_sheet');
      await _shot(tester, 'seller_merits_exp_host', const ExperienceScreen());
      await _tap(tester, find.text(l.sellerCabinetHistoryOpen).first);
      await _grab(tester, 'seller_merits_exp_history');
      await _shot(tester, 'seller_merits_exp_host', const ExperienceScreen(), dark: true);
      await _tap(tester, find.text(l.sellerCabinetHistoryOpen).first);
      await _grab(tester, 'seller_merits_exp_history_dark');
      File('build/previews/seller_merits_exp_host.png').deleteSync();
    });

    testWidgets('forms: category, pre-advocate, revision with two positions', (tester) async {
      await _shot(tester, 'seller_merits_exp_form', const ExperienceFormScreen(kind: ExperienceItem.categoryKind));
      await _shot(
        tester,
        'seller_merits_exp_form_full',
        const ExperienceFormScreen(kind: ExperienceItem.categoryKind),
        size: const Size(375, 2600),
      );
      await _shot(
        tester,
        'seller_merits_exp_form_pre',
        const ExperienceFormScreen(kind: ExperienceItem.preAdvocateKind),
        size: const Size(375, 2300),
      );
      await _shot(
        tester,
        'seller_merits_exp_form_pre_top',
        const ExperienceFormScreen(kind: ExperienceItem.preAdvocateKind),
      );
      final groups = (await PreviewMeritsApi().get('/marketplace/me/experience') as Map)['groups'] as List;
      final source = ExperienceItem.fromJson((groups.first as Map)['current']);
      await _shot(
        tester,
        'seller_merits_exp_form_edit',
        ExperienceFormScreen(kind: ExperienceItem.categoryKind, source: source),
        size: const Size(375, 3000),
      );
      final l = lookupAppLocalizations(const Locale('uz'));
      await _shot(
        tester,
        'seller_merits_exp_form_errors',
        const ExperienceFormScreen(kind: ExperienceItem.categoryKind),
      );
      await _tap(tester, find.text(l.sellerCabinetSendToReview));
      await _grab(tester, 'seller_merits_exp_form_errors');
    });
  });

  testWidgets('before / after boards', (tester) async {
    await _beforeAfter(tester, 'seller_merits_before_after_ach', 'seller_cabinet_achievements', 'seller_merits_ach');
    await _beforeAfter(tester, 'seller_merits_before_after_exp', 'seller_cabinet_experience', 'seller_merits_exp');
    await _beforeAfter(
      tester,
      'seller_merits_before_after_ach_form',
      'seller_cabinet_achievement_form',
      'seller_merits_ach_form',
    );
    await _beforeAfter(
      tester,
      'seller_merits_before_after_exp_form',
      'seller_cabinet_experience_form',
      'seller_merits_exp_form_pre_top',
    );
  });
}
