// "Mijozlarim" ko'rinishi (haqiqiy shriftlar bilan) — iPhone 11 Pro
// o'lchamida (375 × 812 pt, xavfsiz hudud 44 / 34):
//
//   flutter test test_preview/seller_clients_preview_test.dart
//   → build/previews/seller_clients_*.png
//
// 2026-11-24 (egasi: "mijoz kartasida faol buyurtma cheklistlari va ishlari —
// hammasi karta ichidan; dizayn sodda"):
// mijoz kartasi bo'limlar bilan (kapsula filtrsiz), nazorat ro'yxati
// kartaning o'zida, forma va ziddiyat tekshiruvi — forma to'plami bilan.
// OLDIN / KEYIN taxtalari: `seller_clients_before_after_*.png` (oldingi
// rasmlar — `build/previews/before_2026_11_24/`). Tarmoq yo'q.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/conflict_check_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_client_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_screen.dart';

import 'fakes/client_card_fakes.dart';
import 'fakes/seller_clients_fakes.dart';
import 'preview_harness.dart';

/// Telefon: o'lcham va xavfsiz hudud (tepada / pastda).
typedef _Phone = ({Size size, double top, double bottom});

const _Phone _iphone = (size: Size(375, 812), top: 44, bottom: 34);
const _Phone _se = (size: Size(320, 568), top: 20, bottom: 0);

/// Uzun sahifa — butunligicha (o'sha en, xavfsiz hudud bilan).
_Phone _tall(double height, {double width = 375}) => (size: Size(width, height), top: 44, bottom: 34);

void _insets(WidgetTester tester, _Phone phone) {
  final insets = FakeViewPadding(top: phone.top * 3, bottom: phone.bottom * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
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

/// Har ko'rinish yangi ProviderScope bilan: oldingi daraxt (va holat) tashlanadi.
Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget child, {
  List<Override> overrides = const [],
  String lang = 'uz',
  bool dark = false,
  _Phone phone = _iphone,
  double textScale = 1,
  bool pushed = true,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  _insets(tester, phone);
  await savePreview(
    tester,
    name,
    pushed ? _Pushed(child) : child,
    overrides: overrides,
    lang: lang,
    dark: dark,
    size: phone.size,
    textScale: textScale,
  );
}

/// Joriy kadr (vaqtni surmasdan).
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

/// Bir necha kadr (so'rovlar, oyna ochilishi va harakatlar tugasin).
Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  final field = find.byKey(ValueKey(key));
  // Uzun formada pastdagi maydon hali qurilmagan bo'lishi mumkin — avval unga suriladi.
  if (field.evaluate().isEmpty) {
    await tester.scrollUntilVisible(field, 160, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await tester.pump();
}

/// OLDIN va KEYIN — yonma-yon (oldingi rasm yo'q bo'lsa — faqat KEYIN).
Widget _board(String before, String after) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    Widget pane(String label, String path) => Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Expanded(
            child: File(path).existsSync()
                ? Image.memory(File(path).readAsBytesSync(), fit: BoxFit.contain, alignment: Alignment.topCenter)
                : const SizedBox(),
          ),
        ],
      ),
    );
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [pane('Oldin', before), const SizedBox(width: 16), pane('Keyin', after)]),
      ),
    );
  },
);

Future<void> _beforeAfter(WidgetTester tester, String name, String before, String after) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await savePreview(
    tester,
    name,
    _board('build/previews/before_2026_11_24/$before.png', 'build/previews/$after.png'),
    size: const Size(860, 1000),
  );
}

void main() {
  setUpAll(loadPreviewFonts);

  group('client card', () {
    testWidgets('active orders with the checklist and services (uz, dark, ru, ×2, 320)', (tester) async {
      await _shot(
        tester,
        'seller_clients_card',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi(detail: cardDetailJson(conflict: true))),
      );
      await _shot(
        tester,
        'seller_clients_card_full',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(
          clientCardApi(detail: cardDetailJson(notes: 'Ajrashish ishi, ikki farzand. Mulk taqsimoti ham bor.')),
        ),
        phone: _tall(2900),
      );
      await _shot(
        tester,
        'seller_clients_card_dark',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi()),
        phone: _tall(2700),
        dark: true,
      );
      await _shot(
        tester,
        'seller_clients_card_ru',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi()),
        phone: _tall(2800),
        lang: 'ru',
      );
      await _shot(
        tester,
        'seller_clients_card_cyrl_x13',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi(detail: cardDetailJson(chats: 3))),
        phone: _tall(3600),
        lang: 'uz_Cyrl',
        textScale: 1.3,
      );
      await _shot(
        tester,
        'seller_clients_card_320_en_x2',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi()),
        phone: _tall(5200, width: 320),
        lang: 'en',
        textScale: 2,
      );
    });

    testWidgets('hub: profile with buttons, checklist page (2026-11-24 v2)', (tester) async {
      await _shot(
        tester,
        'seller_clients_hub_main',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi()),
      );
      await _tap(tester, find.byKey(const ValueKey('seller-client-hub-checklist')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_hub_checklist');
    });

    testWidgets('tick an item, comment sheet, more capsules open', (tester) async {
      await _shot(
        tester,
        'seller_clients_card_tick',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi()),
        phone: _tall(1700),
      );
      // Nazorat ro'yxati kartadagi «Nazorat ro'yxati» plitkasi ortida (alohida sahifa).
      await _tap(tester, find.byKey(const ValueKey('seller-client-hub-checklist')));
      await _frames(tester);
      await _tap(tester, find.byKey(const ValueKey('client-check-o1-i2')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_card_tick');
      await _tap(tester, find.byKey(const ValueKey('client-check-o1-i4')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_card_comment_sheet');
    });

    testWidgets('capsules open, manual client, not found, loading, checklist error', (tester) async {
      await _shot(
        tester,
        'seller_clients_card_capsules',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi()),
        phone: _tall(3400),
      );
      // Bo'limlar plitkalar ortida: «Mijoz ishlari» va «Tarix» sahifalari.
      await _tap(tester, find.byKey(const ValueKey('seller-client-hub-works')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_card_capsules');
      tester.state<NavigatorState>(find.byType(Navigator).last).pop();
      await _frames(tester);
      await _tap(tester, find.byKey(const ValueKey('seller-client-hub-history')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_card_history');
      await _shot(
        tester,
        'seller_clients_card_manual',
        const SellerClientScreen(clientId: 'm1'),
        overrides: clientCardOverrides(clientCardApi()),
      );
      await _shot(
        tester,
        'seller_clients_card_not_found',
        const SellerClientScreen(clientId: 'zz'),
        overrides: clientCardOverrides(clientCardApi()),
      );
      await _shot(
        tester,
        'seller_clients_card_checklist_error',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi(checklistFails: true)),
      );
      final slow = clientCardApi()..gate = Completer<void>();
      await _shot(
        tester,
        'seller_clients_card_loading',
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(slow),
      );
      slow.gate!.complete();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  });

  group('list', () {
    testWidgets('light / dark / languages / 320', (tester) async {
      await _shot(
        tester,
        'seller_clients_list',
        const SellerClientsScreen(),
        overrides: clientsOverrides(previewClientsApi()),
        pushed: true,
      );
      await _shot(
        tester,
        'seller_clients_list_dark',
        const SellerClientsScreen(),
        overrides: clientsOverrides(previewClientsApi()),
        dark: true,
      );
      await _shot(
        tester,
        'seller_clients_list_320_ru_x13',
        const SellerClientsScreen(),
        overrides: clientsOverrides(previewClientsApi()),
        phone: _se,
        lang: 'ru',
        textScale: 1.3,
      );
      await _shot(
        tester,
        'seller_clients_list_430_en_x2',
        const SellerClientsScreen(),
        overrides: clientsOverrides(previewClientsApi()),
        phone: _tall(2400, width: 430),
        lang: 'en',
        textScale: 2,
      );
      await _shot(
        tester,
        'seller_clients_list_cyrl',
        const SellerClientsScreen(),
        overrides: clientsOverrides(previewClientsApi()),
        lang: 'uz_Cyrl',
      );
    });

    testWidgets('filters switch smoothly, empty results, empty base, locked, error, loading', (tester) async {
      await _shot(
        tester,
        'seller_clients_list_switch',
        const SellerClientsScreen(),
        overrides: clientsOverrides(previewClientsApi()),
      );
      await _tap(tester, find.text('Ziddiyatli'));
      await tester.pump(const Duration(milliseconds: 90));
      await _grab(tester, 'seller_clients_list_switch_mid');
      await _frames(tester);
      await _grab(tester, 'seller_clients_list_conflict');
      await _tap(tester, find.text('Hammasi'));
      await _frames(tester);
      await tester.enterText(find.byType(TextField).first, 'Zafar');
      await _frames(tester);
      await _grab(tester, 'seller_clients_list_no_results');
      await _shot(
        tester,
        'seller_clients_empty',
        const SellerClientsScreen(),
        overrides: clientsOverrides(previewClientsApi(rows: const [])),
      );
      await _shot(
        tester,
        'seller_clients_locked',
        const SellerClientsScreen(),
        overrides: clientsOverrides(previewClientsApi(), session: () => ClientsSellerSession(limited: true)),
      );
      await _shot(
        tester,
        'seller_clients_error',
        const SellerClientsScreen(),
        overrides: clientsOverrides(ClientsFakeApi({'GET /lawyers/me/clients': (_) => throw ApiError.network()})),
      );
      final slow = previewClientsApi()..gate = Completer<void>();
      await _shot(tester, 'seller_clients_loading', const SellerClientsScreen(), overrides: clientsOverrides(slow));
      slow.gate!.complete();
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('form and conflict check', () {
    testWidgets('new client: empty, filled, conflict sheet and panel, errors, dark, ru ×1.3', (tester) async {
      await _shot(
        tester,
        'seller_clients_form',
        const ClientFormScreen(),
        overrides: clientsOverrides(previewClientsApi()),
      );
      await _type(tester, 'seller-client-form-name', 'Yusupov Jasur Akmalovich');
      await _type(tester, 'seller-client-form-phone', '935550011');
      await _type(tester, 'seller-client-form-pinfl', '31203856420019');
      await _type(tester, 'seller-client-form-company', '"Ali Trade" MChJ');
      await _type(tester, 'seller-client-form-opponents', '"Sharq Invest" MChJ, Karimov Botir,');
      await _type(tester, 'seller-client-form-representatives', 'Rahimov Anvar');
      await _frames(tester);
      await _grab(tester, 'seller_clients_form_filled');
      await _tap(tester, find.byKey(const ValueKey('seller-client-form-save')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_form_conflict_sheet');
      await _tap(tester, find.text('Tuzatish'));
      await _frames(tester);
      await _grab(tester, 'seller_clients_form_conflict_panel');

      await _shot(
        tester,
        'seller_clients_form_errors',
        const ClientFormScreen(),
        overrides: clientsOverrides(previewClientsApi()),
      );
      await _type(tester, 'seller-client-form-name', 'A');
      await _type(tester, 'seller-client-form-phone', '90123');
      await _type(tester, 'seller-client-form-pinfl', '3120');
      await _tap(tester, find.byKey(const ValueKey('seller-client-form-save')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_form_errors');

      await _shot(
        tester,
        'seller_clients_form_dark',
        const ClientFormScreen(),
        overrides: clientsOverrides(previewClientsApi()),
        dark: true,
      );
      await _shot(
        tester,
        'seller_clients_form_ru_x13',
        const ClientFormScreen(),
        overrides: clientsOverrides(previewClientsApi()),
        lang: 'ru',
        textScale: 1.3,
      );
    });

    testWidgets('conflict check: empty, found, clear', (tester) async {
      await _shot(
        tester,
        'seller_clients_check',
        const ConflictCheckScreen(),
        overrides: clientsOverrides(previewClientsApi()),
      );
      await _type(tester, 'seller-clients-check-opponent', '"Sharq Invest" MChJ');
      await _tap(tester, find.byKey(const ValueKey('seller-clients-check-run')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_check_found');
      await _shot(
        tester,
        'seller_clients_check_clear',
        const ConflictCheckScreen(),
        overrides: clientsOverrides(previewClientsApi(conflict: clearJson)),
      );
      await _type(tester, 'seller-clients-check-phone', '901112267');
      await _tap(tester, find.byKey(const ValueKey('seller-clients-check-run')));
      await _frames(tester);
      await _grab(tester, 'seller_clients_check_clear');
    });
  });

  testWidgets('before / after boards', (tester) async {
    await _beforeAfter(tester, 'seller_clients_before_after_card', 'seller_clients_detail', 'seller_clients_card');
    await _beforeAfter(tester, 'seller_clients_before_after_list', 'seller_clients_list', 'seller_clients_list');
    await _beforeAfter(tester, 'seller_clients_before_after_form', 'seller_clients_form', 'seller_clients_form');
    await _beforeAfter(tester, 'seller_clients_before_after_check', 'seller_clients_check', 'seller_clients_check');
  });
}
