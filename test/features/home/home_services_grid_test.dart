import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_services_grid.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

class _ClientSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-client', 'role': 'client', 'name': 'Ali Valiyev'}),
  );
}

/// "Xizmatlar" kartalari ilovaning haqiqiy shriftlari (Inter/Onest) va
/// temasi bilan, bosh sahifadagi kenglikda (ekran − 2 × 16) o'lchanadi.
Future<void> _pump(WidgetTester tester, {required double width, required String lang, required double scale}) async {
  tester.view.physicalSize = Size(width * 3, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [sessionProvider.overrideWith(_ClientSession.new)],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: lang.contains('_')
            ? Locale.fromSubtags(languageCode: lang.split('_').first, scriptCode: lang.split('_').last)
            : Locale(lang),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: HomeServicesGrid(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('cards show the user-provided icons (tinted to the theme), AI keeps its glyph', (tester) async {
    await _pump(tester, width: 393, lang: 'uz', scale: 1);
    final images = [
      for (final e in find.descendant(of: find.byType(HomeServicesGrid), matching: find.byType(Image)).evaluate())
        e.widget as Image,
    ];
    final names = [for (final i in images) ((i.image as AssetImage).assetName)];
    expect(names, [
      // "Xizmatlar" birinchi; yettinchi — "Yuridik hujjatlarim".
      // 2026-11-19: "Tezkor navbatchi advokat" — uchinchi, "Hujjat tayyorlash" — eng oxirida.
      // 2026-11-21 (egasi): "Avtoavariya (YTH)" — ikkinchi, "Mutaxassislar" — oltinchi (joy almashgan);
      // YTH o'z belgisi bilan qoladi.
      // 2026-11-21 (egasi): "Buyurtmalar" pastki menyuda — o'rnida "Uchrashuv yozuvlari" (Phosphor belgisi).
      for (final n in ['all_services', 'traffic', 'urgent', 'specialists', 'my_documents', 'sos', 'documents'])
        'assets/images/services/$n.png',
    ]);
    final cs = Theme.of(tester.element(find.byType(HomeServicesGrid))).colorScheme;
    for (final i in images) {
      // SOS — qizil (2026-11-21, egasi: "shoshilinchligi bilinsin"), qolganlari brend ko'ki.
      final sos = (i.image as AssetImage).assetName.endsWith('/sos.png');
      expect(i.color, sos ? cs.error : cs.primary, reason: (i.image as AssetImage).assetName);
      expect(i.colorBlendMode, BlendMode.srcIn);
    }
    expect(find.descendant(of: find.byType(HomeServicesGrid), matching: find.byIcon(AppIcons.aiFill)), findsOneWidget);
    expect(
      find.descendant(of: find.byType(HomeServicesGrid), matching: find.byIcon(AppIcons.waveformFill)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('order (2026-11-21, the owner): [Xizmatlar, Avtoavariya (YTH), Tezkor navbatchi advokat] '
      '[Uchrashuv yozuvlari, Sun\'iy intellekt, Mutaxassislar] [Yuridik hujjatlarim, Shoshilinch yordam, Hujjat '
      'tayyorlash] — in every language', (tester) async {
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      final parts = lang.split('_');
      final locale = parts.length > 1 ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1]) : Locale(lang);
      await _pump(tester, width: 393, lang: lang, scale: 1);
      final l = await AppLocalizations.delegate.load(locale);
      final rows = [
        [l.homeServiceAll, l.homeLegalTraffic, l.homeServiceUrgent],
        [l.recordingsMenu, l.homeSvcAiTitle, l.homeQuickLawyers],
        [l.homeServiceMyDocs, l.homeServiceSos, l.homeServiceDocs],
      ];
      Rect card(String label) => tester.getRect(
        find.ancestor(
          of: find.descendant(of: find.byType(ServiceGrid), matching: find.text(label)),
          matching: find.byType(AppCard),
        ),
      );
      for (var r = 0; r < rows.length; r++) {
        for (var c = 0; c < rows[r].length; c++) {
          final at = card(rows[r][c]);
          final first = card(rows[0][c]);
          final left = card(rows[r][0]);
          expect(at.left, moreOrLessEquals(first.left, epsilon: 0.5), reason: '$lang: "${rows[r][c]}" column ${c + 1}');
          expect(at.top, moreOrLessEquals(left.top, epsilon: 0.5), reason: '$lang: "${rows[r][c]}" row ${r + 1}');
          if (c > 0) expect(at.left, greaterThan(card(rows[r][c - 1]).right), reason: lang);
          if (r > 0) expect(at.top, greaterThan(card(rows[r - 1][c]).bottom), reason: lang);
        }
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('only "Hujjat tayyorlash" has the "yangi" corner ribbon, in its top-right corner', (tester) async {
    await _pump(tester, width: 393, lang: 'uz', scale: 1);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final ribbon = find.text(l.homeBadgeNew);
    expect(ribbon, findsOneWidget);
    final card = find.ancestor(of: ribbon, matching: find.byType(AppCard));
    expect(find.descendant(of: card, matching: find.text(l.homeServiceDocs)), findsOneWidget);
    final c = tester.getRect(card), r = tester.getRect(ribbon);
    expect(r.center.dx, greaterThan(c.center.dx), reason: 'right half');
    expect(r.center.dy, lessThan(c.top + c.height / 3), reason: 'top third');
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Tezkor navbatchi advokat" has the "24/7" corner ribbon, in its top-right corner (2026-11-18)', (
    tester,
  ) async {
    for (final lang in ['uz', 'ru', 'en']) {
      await _pump(tester, width: 393, lang: lang, scale: 1);
      final l = await AppLocalizations.delegate.load(Locale(lang));
      final ribbon = find.text(l.homeBadge247);
      expect(ribbon, findsOneWidget, reason: lang);
      final card = find.ancestor(of: ribbon, matching: find.byType(AppCard));
      expect(
        find.descendant(of: card, matching: find.text(l.homeServiceUrgent)),
        findsOneWidget,
        reason: lang,
      );
      final c = tester.getRect(card), r = tester.getRect(ribbon);
      expect(r.center.dx, greaterThan(c.center.dx), reason: 'right half');
      expect(r.center.dy, lessThan(c.top + c.height / 3), reason: 'top third');
      expect(tester.takeException(), isNull);
    }
  });

  /// Nom joyining bo'yi (hamma kartada bir xil) — nomni o'rab turgan qat'iy bo'yli quti.
  double labelBox(WidgetTester tester, String label) {
    final box = find
        .ancestor(
          of: find.descendant(of: find.byType(HomeServicesGrid), matching: find.text(label)),
          matching: find.byWidgetPredicate((w) => w is SizedBox && w.height != null && w.width == null),
        )
        .first;
    return tester.getSize(box).height;
  }

  testWidgets('proportional cards (2026-11-28, owner sample): near-square on every phone, icon ~30 % of the width, '
      'one font and one name box in every card', (tester) async {
    final uz = await AppLocalizations.delegate.load(const Locale('uz'));
    Text label(String t) =>
        tester.widget<Text>(find.descendant(of: find.byType(HomeServicesGrid), matching: find.text(t)));
    for (final w in [375.0, 393.0, 430.0]) {
      await _pump(tester, width: w, lang: 'uz', scale: 1);
      final cards = [
        for (final e in find.descendant(of: find.byType(HomeServicesGrid), matching: find.byType(AppCard)).evaluate())
          (e.renderObject! as RenderBox).size,
      ];
      expect(cards, hasLength(9), reason: '$w');
      final card = cards.first;
      for (final c in cards) {
        expect(c.width, moreOrLessEquals(card.width, epsilon: 0.5), reason: '$w: same width');
        expect(c.height, moreOrLessEquals(card.height, epsilon: 0.5), reason: '$w: same height');
      }
      // Kvadratga yaqin — tor telefonda ham tik cho'zilmaydi.
      final aspect = card.width / card.height;
      expect(aspect, inInclusiveRange(0.95, 1.15), reason: '$w: $card');
      final icon = find.descendant(of: find.byType(HomeServicesGrid), matching: find.byType(Image)).first;
      expect(tester.getSize(icon).height, moreOrLessEquals((card.width * 0.3).clamp(24, 42), epsilon: 0.5));
      final fonts = {
        for (final t in [uz.homeLegalTraffic, uz.homeServiceMyDocs, uz.recordingsMenu, uz.homeServiceSos])
          label(t).style!.fontSize!.toStringAsFixed(2),
      };
      expect(fonts, hasLength(1), reason: '$w: one font for every name');
      expect(labelBox(tester, uz.recordingsMenu), labelBox(tester, uz.homeServiceUrgent), reason: 'same name box');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the narrowest phone at text ×2 (320 pt): two columns where a word would split in three — same order, '
      'every label whole; text ×1.3 there keeps three', (tester) async {
    for (final lang in ['uz', 'uz_Cyrl', 'ru']) {
      final parts = lang.split('_');
      final locale = parts.length > 1 ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1]) : Locale(lang);
      final l = await AppLocalizations.delegate.load(locale);
      Rect card(String label) => tester.getRect(
        find.ancestor(
          of: find.descendant(of: find.byType(ServiceGrid), matching: find.text(label)),
          matching: find.byType(AppCard),
        ),
      );
      await _pump(tester, width: 320, lang: lang, scale: 2);
      final rows = [
        [l.homeServiceAll, l.homeLegalTraffic],
        [l.homeServiceUrgent, l.recordingsMenu],
        [l.homeSvcAiTitle, l.homeQuickLawyers],
        [l.homeServiceMyDocs, l.homeServiceSos],
        [l.homeServiceDocs],
      ];
      for (var r = 0; r < rows.length; r++) {
        for (var c = 0; c < rows[r].length; c++) {
          final at = card(rows[r][c]);
          expect(at.left, moreOrLessEquals(card(rows[0][c]).left, epsilon: 0.5), reason: '$lang: "${rows[r][c]}"');
          expect(at.top, moreOrLessEquals(card(rows[r][0]).top, epsilon: 0.5), reason: '$lang: "${rows[r][c]}"');
          if (r > 0) expect(at.top, greaterThan(card(rows[r - 1][c]).bottom), reason: lang);
        }
      }
      expect(card(l.homeLegalTraffic).left, greaterThan(card(l.homeServiceAll).right), reason: lang);
      expect(tester.takeException(), isNull);

      await _pump(tester, width: 320, lang: lang, scale: 1.3);
      expect(card(l.homeServiceUrgent).top, moreOrLessEquals(card(l.homeServiceAll).top, epsilon: 0.5), reason: lang);
    }
  });

  testWidgets('no "See all" next to the "Xizmatlar" header (2026-11-18)', (tester) async {
    await _pump(tester, width: 393, lang: 'uz', scale: 1);
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.text(l.homeSeeAll), findsNothing);
    expect(find.text(l.homeServicesTitle), findsNWidgets(2), reason: 'the header and the first card');
  });

  for (final width in [320.0, 360.0, 375.0, 393.0, 430.0]) {
    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('labels are never clipped or split mid-word ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(tester, width: width, lang: lang, scale: scale);
          final cards = find.descendant(of: find.byType(HomeServicesGrid), matching: find.byType(AppCard));
          expect(cards, findsNWidgets(9));
          final l = await AppLocalizations.delegate.load(
            lang.contains('_')
                ? Locale.fromSubtags(languageCode: lang.split('_').first, scriptCode: lang.split('_').last)
                : Locale(lang),
          );
          final badges = {l.homeBadgeNew, l.homeBadge247};
          final labels = [
            // Nomlar (`Text`); belgilar ham `RichText` chizadi — ular olinmaydi; "yangi" va "24/7" lentalari ham.
            for (final e in find.descendant(of: cards, matching: find.byType(Text)).evaluate())
              if (!badges.contains((e.widget as Text).data)) e.renderObject! as RenderParagraph,
          ];
          expect(labels, hasLength(9));
          for (final p in labels) {
            final text = p.text.toPlainText();
            expect(p.didExceedMaxLines, isFalse, reason: '"$text" is cut');
            // Nom joyi matnga yetadi (katta matnda ham tepasi-pasti kesilmaydi).
            expect(p.getMinIntrinsicHeight(p.size.width), lessThanOrEqualTo(p.size.height + 0.5), reason: text);
            // Eng uzun so'z sig'adi — so'z o'rtasidan bo'linmaydi.
            expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: text);
          }
          // Hamma karta bir xil balandlikda (qatorlar tekis).
          final heights = {for (final e in cards.evaluate()) (e.renderObject! as RenderBox).size.height.round()};
          expect(heights, hasLength(1));
          // Ustunlar: oddiy va ×1,3 matnda doim 3; ×2 da so'z 3 ustunga sig'masa — 2 (2026-11-21).
          final columns = {
            for (final e in cards.evaluate()) (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dx.round(),
          };
          expect(columns.length, scale < 2 ? 3 : anyOf(2, 3), reason: 'columns');
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
