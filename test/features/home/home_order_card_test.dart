import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/features/home/data/models/home_order.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_order_card.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

HomeOrder _order(
  String status, {
  String lawyer = 'Dilnoza Rahimova',
  bool chat = true,
  String message = '',
  String workId = 'MP-4821',
  String settlement = '',
}) => HomeOrder.fromJson({
  'id': 'o-1',
  'work_id': workId,
  'status': status,
  'payment_status': settlement,
  'service_title': 'Ijara shartnomasini tekshirish va xulosa',
  'lawyer_name': lawyer,
  'secure_chat_room_id': 'room-1',
  'can_start_chat': chat,
  'client_status_message': message,
});

/// Karta bosh sahifadagidek (ekran − 2 × 16) haqiqiy shrift va tema bilan;
/// bosilganda ochilgan yo'l `opened` ga yoziladi.
Future<List<String>> _pump(
  WidgetTester tester,
  HomeOrder order, {
  double width = 393,
  String lang = 'uz',
  double scale = 1,
  bool reduceMotion = false,
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width * 3, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final opened = <String>[];
  Widget target(GoRouterState s) {
    opened.add(s.uri.path);
    return const Scaffold(body: Text('opened'));
  }

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale), reduceMotion: reduceMotion, disableAnimations: reduceMotion),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: HomeOrderCard(order: order),
            ),
          ),
        ),
      ),
      GoRoute(path: '/:a/:b/:c', builder: (_, s) => target(s)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      theme: AppTheme.light(),
      locale: Locale(lang),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return opened;
}

/// Chiziqning hozirgi to'lishi (qadam birligida).
double _progress(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(find.descendant(of: _track, matching: find.byType(CustomPaint)).first);
  // ignore: avoid_dynamic_calls
  return (paint.painter! as dynamic).progress as double;
}

Finder get _track => find.byType(CaseStepTrack);

List<Image> _stepIcons(WidgetTester tester) => [
  for (final e in find.descendant(of: _track, matching: find.byType(Image)).evaluate()) e.widget as Image,
];

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('status icons exist, are square and have a transparent background', (tester) async {
    for (final key in CaseStepTrack.keys) {
      final path = CaseStepTrack.image(key);
      final image = (await tester.runAsync(() async {
        final bytes = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        return frame.image;
      }))!;
      expect((image.width, image.height), (160, 160), reason: path);
      final rgba = (await tester.runAsync(() => image.toByteData()))!;
      for (final (x, y) in [(0, 0), (159, 0), (0, 159), (159, 159)]) {
        expect(rgba.getUint8((y * 160 + x) * 4 + 3), 0, reason: '$path ($x, $y)');
      }
      image.dispose();
    }
  });

  testWidgets('top: case number on the left, specialist on the right; bottom: the chat button', (tester) async {
    await _pump(tester, _order('in_progress'));
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final id = find.textContaining('#MP-4821', findRichText: true);
    expect(id, findsOneWidget);
    // Toza karta (foydalanuvchi talabi): ID ostida matn yo'q, "Ishni ochish" tugmasi yo'q.
    expect(find.text('Ijara shartnomasini tekshirish va xulosa'), findsNothing);
    expect(find.byType(FilledButton), findsOneWidget);
    final name = find.text('Dilnoza Rahimova');
    expect(name, findsOneWidget);
    expect(find.text(l.homeWorksSpecialist), findsOneWidget);
    expect(find.text('DR'), findsOneWidget);
    // Joylashuv: ID chapda tepada, mutaxassis o'ngda, tugmalar eng pastda.
    expect(tester.getTopLeft(id).dx, lessThan(tester.getTopLeft(name).dx));
    final chat = find.text(l.homeWorksChat);
    expect(tester.getTopLeft(chat).dy, greaterThan(tester.getBottomLeft(_track).dy));
  });

  testWidgets('no price or money icon on the card', (tester) async {
    await _pump(
      tester,
      HomeOrder.fromJson({'id': 'o-1', 'work_id': 'MP-4821', 'status': 'paid', 'price': 450000, 'lawyer_name': 'A B'}),
    );
    expect(find.textContaining('450'), findsNothing);
  });

  testWidgets('without a case number the service name is shown instead', (tester) async {
    await _pump(
      tester,
      HomeOrder.fromJson({'id': 'o-2', 'status': 'new', 'service_title': 'Ijara shartnomasini tekshirish'}),
    );
    expect(find.text('Ijara shartnomasini tekshirish'), findsOneWidget);
    expect(find.textContaining('#', findRichText: true), findsNothing);
  });

  testWidgets('no specialist yet: "being assigned" and no buttons', (tester) async {
    await _pump(tester, _order('new', lawyer: '', chat: false));
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    expect(find.text(l.homeWorksAssigning), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('the chat button opens the chat; tapping the card opens the case', (tester) async {
    final opened = await _pump(tester, _order('in_progress'));
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    await tester.tap(find.text(l.homeWorksChat));
    await tester.pumpAndSettle();
    expect(opened.last, Routes.clientChat('room-1'));
    GoRouter.of(tester.element(find.text('opened'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('#MP-4821', findRichText: true));
    await tester.pumpAndSettle();
    expect(opened.last, Routes.order('o-1'));
  });

  testWidgets('the backend message for the client is not shown (clean card)', (tester) async {
    await _pump(tester, _order('in_progress', message: "Call-center murojaatingizni ko'rib chiqmoqda"));
    expect(find.text("Call-center murojaatingizni ko'rib chiqmoqda"), findsNothing);
  });

  testWidgets('the case number sits on one line with the "Specialist" caption', (tester) async {
    await _pump(tester, _order('in_progress'));
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    double baseline(Finder f) {
      // Matnning o'zi bilan o'lchanadi (layout'dan tashqarida RenderBox'dan so'rab bo'lmaydi).
      final p = tester.renderObject<RenderParagraph>(f);
      final painter = TextPainter(text: p.text, textDirection: TextDirection.ltr, textScaler: p.textScaler)..layout();
      final b = painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      painter.dispose();
      return tester.getTopLeft(f).dy + b;
    }

    expect(
      baseline(find.textContaining('#MP-4821', findRichText: true)),
      closeTo(baseline(find.text(l.homeWorksSpecialist)), 0.5),
    );
  });

  for (final (status, step) in [('new', 1), ('sent_to_seller', 2), ('in_progress', 3), ('delivered', 4)]) {
    testWidgets('$status: done steps dark, the current one blue, later ones grey; read as "$step/4"', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _order(status));
      final cs = Theme.of(tester.element(_track)).colorScheme;
      final icons = _stepIcons(tester);
      final labels = [
        for (final e in find.descendant(of: _track, matching: find.byType(Text)).evaluate()) e.widget as Text,
      ];
      expect(
        [for (final i in icons) (i.image as AssetImage).assetName],
        [for (final k in CaseStepTrack.keys) CaseStepTrack.image(k)],
      );
      for (var i = 0; i < icons.length; i++) {
        expect(icons[i].colorBlendMode, BlendMode.srcIn);
        final current = i == step - 1;
        // Belgi doiraning ichida: doira rangi — o'tilgani to'q, hozirgisi ko'k, keyingisi och.
        final node = tester.widget<Container>(
          find.ancestor(of: find.byWidget(icons[i]), matching: find.byType(Container)).first,
        );
        final fill = (node.decoration! as BoxDecoration).color;
        expect(fill == cs.primary, current, reason: 'circle ${i + 1}');
        if (i < step - 1) expect(fill, cs.onSurface, reason: 'circle ${i + 1}');
        if (i >= step) expect(fill == cs.onSurface || fill == cs.primary, isFalse, reason: 'circle ${i + 1}');
        // Belgi: o'tilgan va hozirgi doirada oq (karta/onPrimary), keyingisida kulrang.
        if (current) expect(icons[i].color, cs.onPrimary, reason: 'icon ${i + 1}');
        if (i >= step) expect(icons[i].color?.a, lessThan(1), reason: 'icon ${i + 1}');
        expect(labels[i].style?.color == cs.primary, current, reason: 'label ${i + 1}');
        // O'tilgani to'q (asosiy matn rangi), keyingisi kulrang — nom to'liq kulrang (kontrast ≥ 4.5:1),
        // doira va belgi och (2026-11-20 rang tekshiruvi).
        if (i < step - 1) expect(labels[i].style?.color, cs.onSurface, reason: 'label ${i + 1}');
        if (i >= step) expect(labels[i].style?.color, cs.onSurfaceVariant, reason: 'label ${i + 1}');
      }
      expect(tester.getSemantics(_track).label, startsWith('$step/4 · '));
      handle.dispose();
    });
  }

  // Bitta jadval (Buyurtmalar bilan): mutaxassis javobi kutilayotgan ish — «Qabul» (2/4),
  // rasmiylashtirilgan — "Jarayonda" (3/4).
  testWidgets('a settled order is on step 3, one waiting for the specialist on step 2', (tester) async {
    final handle = tester.ensureSemantics();
    final cs = AppTheme.light().colorScheme;
    for (final (status, paid, step) in [('sent_to_seller', 'paid', 3), ('sent_to_seller', '', 2)]) {
      await _pump(tester, _order(status, settlement: paid));
      expect(tester.getSemantics(_track).label, startsWith('$step/4 · '), reason: '$status/$paid');
      final icons = _stepIcons(tester);
      final node = tester.widget<Container>(
        find.ancestor(of: find.byWidget(icons[step - 1]), matching: find.byType(Container)).first,
      );
      expect((node.decoration! as BoxDecoration).color, cs.primary, reason: '$status/$paid: current circle');
    }
    handle.dispose();
  });

  // Haqiqiy raqam 16 belgili: tor ekran va katta matnda ham raqam to'liq (kesilmaydi, bo'linmaydi).
  for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (393.0, 1.3)]) {
    testWidgets('a real 16-character case number is shown whole ($width pt, text ×$scale)', (tester) async {
      await _pump(
        tester,
        _order('in_progress', workId: 'MP-20261112-0418'),
        width: width,
        scale: scale,
      );
      expect(tester.takeException(), isNull);
      final id = find.textContaining('#MP-20261112-0418', findRichText: true);
      expect(id, findsOneWidget);
      final p = tester.renderObject<RenderParagraph>(id);
      expect(p.didExceedMaxLines, isFalse);
      // Raqam bitta qatorda ("ISH" undan oldingi qatorda qolishi mumkin).
      final text = p.text.toPlainText();
      final start = text.indexOf('#');
      final boxes = p.getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: text.length));
      expect(boxes.map((b) => b.top.round()).toSet(), hasLength(1), reason: 'the number is not split');
    });
  }

  testWidgets('the line fills in on first show; with reduced motion it is there at once', (tester) async {
    await _pump(tester, _order('in_progress'), settle: false);
    expect(_progress(tester), lessThan(0), reason: 'starts before the first step');
    await tester.pump(const Duration(milliseconds: 450));
    expect(_progress(tester), inExclusiveRange(0, 2));
    await tester.pumpAndSettle();
    expect(_progress(tester), 2, reason: 'ends on step 3');

    await _pump(tester, _order('in_progress', lawyer: 'A B'), reduceMotion: true, settle: false);
    expect(_progress(tester), 2);
  });

  testWidgets('steps spread from edge to edge: icon inside its circle on the line, short name below', (tester) async {
    for (final width in [320.0, 393.0, 430.0]) {
      await _pump(tester, _order('in_progress'), width: width);
      final track = tester.getRect(_track);
      final icons = find.descendant(of: _track, matching: find.byType(Image));
      final labels = find.descendant(of: _track, matching: find.byType(Text));
      final line = tester.getRect(find.descendant(of: _track, matching: find.byType(CustomPaint)).first);
      Rect glyphs(int i) {
        // Harflarning o'zi (yozuv qutisi emas).
        final p = tester.renderObject<RenderParagraph>(labels.at(i));
        final boxes = p.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: p.text.toPlainText().length));
        return boxes
            .map((b) => b.toRect())
            .reduce((a, b) => a.expandToInclude(b))
            .shift(tester.getTopLeft(labels.at(i)));
      }

      Rect circle(int i) => tester.getRect(find.ancestor(of: icons.at(i), matching: find.byType(Container)).first);
      // Chetdan chetga: birinchi qadam chap chetda, oxirgisi o'ng chetda (siqilmagan).
      final first = circle(0).left < glyphs(0).left ? circle(0) : glyphs(0);
      final last = circle(3).right > glyphs(3).right ? circle(3) : glyphs(3);
      expect(
        first.left - track.left,
        lessThan(CaseStepTrack.halo + 4),
        reason: '$width pt: first step at the left edge',
      );
      expect(
        track.right - last.right,
        lessThan(CaseStepTrack.halo + 4),
        reason: '$width pt: last step at the right edge',
      );
      for (var i = 0; i < 4; i++) {
        final icon = tester.getRect(icons.at(i));
        // Belgi doiraning o'rtasida, doira chiziq ustida, nom ostida o'rtada.
        expect(icon.center.dx, closeTo(circle(i).center.dx, 0.5), reason: '$width pt, step ${i + 1}');
        expect(icon.center.dy, closeTo(circle(i).center.dy, 0.5), reason: '$width pt, step ${i + 1}');
        expect(circle(i).center.dy, closeTo(line.center.dy, 0.5), reason: 'circle on the line');
        expect(glyphs(i).center.dx, closeTo(icon.center.dx, 1.5), reason: '$width pt, step ${i + 1}');
        expect(glyphs(i).top, greaterThanOrEqualTo(circle(i).bottom), reason: 'name below the circle');
      }
    }
  });

  testWidgets('uz/en: every short name fits on one line on 375 pt+ screens', (tester) async {
    for (final lang in ['uz', 'en']) {
      for (final width in [375.0, 393.0, 430.0]) {
        await _pump(tester, _order('in_progress'), width: width, lang: lang);
        for (final e in find.descendant(of: _track, matching: find.byType(Text)).evaluate()) {
          final p = e.renderObject! as RenderParagraph;
          expect(p.size.height, closeTo(p.getMinIntrinsicHeight(double.infinity), 0.5), reason: '$lang $width pt');
        }
      }
    }
  });

  for (final width in [320.0, 375.0, 393.0, 430.0]) {
    for (final lang in ['uz', 'ru', 'en']) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('nothing is cut or split mid-word ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(
            tester,
            _order('in_progress', message: 'Hujjatlar tekshirilmoqda'),
            width: width,
            lang: lang,
            scale: scale,
          );
          expect(tester.takeException(), isNull);
          final labels = [
            for (final e in find.descendant(of: _track, matching: find.byType(Text)).evaluate())
              e.renderObject! as RenderParagraph,
          ];
          expect(labels, hasLength(4));
          for (final p in labels) {
            final text = p.text.toPlainText();
            expect(p.didExceedMaxLines, isFalse, reason: '"$text" is cut');
            expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: text);
          }
          // Chat tugmasi yozuvi to'liq ko'rinadi.
          final l = await AppLocalizations.delegate.load(Locale(lang));
          final chat = tester.renderObject<RenderParagraph>(find.text(l.homeWorksChat));
          expect(chat.didExceedMaxLines, isFalse, reason: 'chat button text is cut');
        });
      }
    }
  }
}
