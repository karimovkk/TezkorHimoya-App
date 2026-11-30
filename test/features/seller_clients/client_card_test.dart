import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;

import 'dart:ui' show CheckedState;

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folder_memory.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_client_screen.dart';

import '../../../test_preview/fakes/client_card_fakes.dart';

// Mijoz kartasi (2026-11-24, yangi dizayn): profil boshi, 2 tugma (chat, fayllar)
// va 4 kichik karta. Nazorat ro'yxati (belgilash, izohli band, buyurtma sahifasiga
// o'tadigan bandlar) — "Nazorat ro'yxati" sahifasida, voqealar — "Tarix"
// sahifasida, "Fayllar" — "Fayllarim"dagi mijoz papkasi.

Future<void> _pump(WidgetTester tester, Widget child, {required List<Override> overrides}) async {
  tester.view.physicalSize = const Size(393 * 3, 4200 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  Widget page(GoRouterState s) => Scaffold(appBar: AppBar(), body: Text('route:${s.uri}'));
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, _) => child),
      GoRoute(path: '/s/:a', builder: (_, s) => page(s)),
      GoRoute(path: '/s/:a/:b', builder: (_, s) => page(s)),
      GoRoute(path: '/s/:a/:b/:c', builder: (_, s) => page(s)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: const Locale('uz'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Ekrandagi hamma matnlar (bo'linmas bo'shliq — oddiy bo'shliq).
String _texts(WidgetTester tester) => [
  for (final e in find.byType(RichText).evaluate())
    if ((e.renderObject! as RenderParagraph).attached) (e.renderObject! as RenderParagraph).text.toPlainText(),
].join('\n').replaceAll(' ', ' ');

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Bo'lim kartasini bosib, uning sahifasini ochadi (`works`, `files`, `checklist`, `history`).
Future<void> _section(WidgetTester tester, String name) =>
    _tap(tester, find.byKey(ValueKey('seller-client-hub-$name')));

Finder _item(String id) => find.byKey(ValueKey('client-check-o1-$id'));

bool? _checked(WidgetTester tester, String id) {
  final state = tester.getSemantics(_item(id)).getSemanticsData().flagsCollection.isChecked;
  return state == CheckedState.none ? null : state == CheckedState.isTrue;
}

void main() {
  testWidgets('active orders: card and list rows merged, states, the checklist; other clients hidden', (tester) async {
    final api = clientCardApi();
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(api));
    // Asosiy sahifada ro'yxat yo'q — faqat kartadagi sanoq.
    expect(find.byKey(const ValueKey('client-order-o1')), findsNothing);
    expect(_texts(tester), contains('2 ta faol ish'));
    await _section(tester, 'checklist');
    expect(find.text("Nazorat ro'yxati"), findsWidgets);
    expect(find.byKey(const ValueKey('client-order-o1')), findsOneWidget);
    expect(find.byKey(const ValueKey('client-order-o3')), findsOneWidget, reason: 'new order of this client');
    expect(find.byKey(const ValueKey('client-order-o2')), findsNothing, reason: 'completed — only in services');
    final text = _texts(tester);
    expect(text, contains('Jarayonda'));
    expect(text, contains('Javobingiz kutilmoqda'));
    expect(text, isNot(contains('Birinchi bosqich')), reason: 'no pay stages');
    expect(text, contains('1 / 4 bajarildi'));
    expect(text, contains('Fayl buyurtma sahifasida biriktiriladi.'));
    expect(text, isNot(contains('Boshqa mijoz buyurtmasi')));
    await _back(tester);
    await _section(tester, 'works');
    expect(find.byKey(const ValueKey('client-service-o3')), findsOneWidget);
    expect(_texts(tester), isNot(contains('Boshqa mijoz buyurtmasi')));
    expect(api.calls, contains('GET /marketplace/orders/o1/checklist'));
    expect(api.calls, isNot(contains('GET /marketplace/orders/o3/checklist')), reason: 'no checklist before work');
    expect(api.unexpected, isEmpty);
  });

  testWidgets('tick and untick from the card: PATCH body, checked state, progress', (tester) async {
    final api = clientCardApi();
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(api));
    await _section(tester, 'checklist');
    expect(_checked(tester, 'i2'), isFalse);
    await _tap(tester, _item('i2'));
    expect(api.calls.last, 'PATCH /marketplace/orders/o1/checklist/i2');
    expect(api.bodies.last, {'status': 'done', 'comment': '', 'files': <Object>[]});
    expect(_checked(tester, 'i2'), isTrue);
    expect(_texts(tester), contains('2 / 4 bajarildi'));

    await _tap(tester, _item('i1'));
    expect(api.bodies.last, {'status': 'pending', 'comment': '', 'files': <Object>[]});
    expect(_checked(tester, 'i1'), isFalse);
    expect(_texts(tester), contains('1 / 4 bajarildi'));
  });

  testWidgets('comment item: the sheet asks for a comment; empty is not sent; the comment is sent', (tester) async {
    final api = clientCardApi();
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(api));
    await _section(tester, 'checklist');
    await _tap(tester, _item('i4'));
    expect(find.byType(ActionSheet), findsOneWidget);
    expect(find.text('Bu band uchun izoh majburiy. Nima qilinganini qisqa yozing.'), findsOneWidget);
    final calls = api.calls.length;
    await _tap(tester, find.text('Bajarildi deb belgilash'));
    expect(find.text('Izohni yozing'), findsOneWidget);
    expect(api.calls.length, calls);
    await tester.enterText(find.byKey(const ValueKey('client-check-comment')), 'Xulosa mijozga yuborildi');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Bajarildi deb belgilash'));
    expect(find.byType(ActionSheet), findsNothing);
    expect(api.bodies.last, {'status': 'done', 'comment': 'Xulosa mijozga yuborildi', 'files': <Object>[]});
    expect(_checked(tester, 'i4'), isTrue);
    expect(_texts(tester), contains('Xulosa mijozga yuborildi'));
  });

  testWidgets('a file item opens the order page (nothing is sent)', (tester) async {
    final api = clientCardApi();
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(api));
    await _section(tester, 'checklist');
    await _tap(tester, _item('i3'));
    expect(find.text('route:/s/requests/orders/o1'), findsOneWidget);
    expect(api.calls.where((c) => c.startsWith('PATCH')), isEmpty);
  });

  testWidgets('save error: the item goes back and a short message explains', (tester) async {
    final api = clientCardApi();
    api.routes['PATCH /marketplace/orders/o1/checklist/i2'] = (_) => throw ApiError(500);
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(api));
    await _section(tester, 'checklist');
    await _tap(tester, _item('i2'));
    expect(_checked(tester, 'i2'), isFalse);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('review: the checklist is shown but cannot be changed', (tester) async {
    final api = clientCardApi();
    api.routes['GET /marketplace/me/orders'] = (_) => {
      'items': [cardOrderJson('o1', status: 'cancellation_review')],
    };
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(api));
    await _section(tester, 'checklist');
    expect(_texts(tester), contains("Hozir bandlarni o'zgartirib bo'lmaydi"));
    await _tap(tester, _item('i2'));
    expect(api.calls.where((c) => c.startsWith('PATCH')), isEmpty);
    expect(find.textContaining('route:'), findsNothing);
  });

  testWidgets('checklist error: a retry inside the card', (tester) async {
    var fail = true;
    final api = clientCardApi();
    final ok = api.routes['GET /marketplace/orders/o1/checklist']!;
    api.routes['GET /marketplace/orders/o1/checklist'] = (b) => fail ? throw ApiError(500) : ok(b);
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(api));
    await _section(tester, 'checklist');
    expect(find.text('Nazorat ro\'yxati yuklanmadi'), findsOneWidget);
    fail = false;
    await _tap(tester, find.byKey(const ValueKey('client-checklist-retry-o1')));
    expect(_item('i1'), findsOneWidget);
  });

  testWidgets('order buttons: chat opens the order room; "Buyurtmani ochish" opens the order', (tester) async {
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(clientCardApi()));
    await _section(tester, 'checklist');
    expect(find.byKey(const ValueKey('client-order-chat-o3')), findsNothing, reason: 'no room yet');
    await _tap(tester, find.byKey(const ValueKey('client-order-chat-o1')));
    expect(find.text('route:/s/chats/room1'), findsOneWidget);
    await _back(tester);
    await _tap(tester, find.byKey(const ValueKey('client-order-open-o3')));
    expect(find.text('route:/s/requests/orders/o3'), findsOneWidget);
  });

  testWidgets('"Fayllar": folders on — the client folder opens (made once); off — Fayllarim with a message', (
    tester,
  ) async {
    final api = clientCardApi();
    final folders = <Map<String, dynamic>>[];
    var n = 0;
    api.routes['GET /workspace/tree'] = (_) => {'folders': folders, 'files': <Object>[]};
    api.routes['POST /workspace/folders'] = (body) {
      final b = body! as Map;
      final f = {'id': 'wf-${++n}', 'name': b['name'], 'parent_id': b['parent_id']};
      folders.add(f);
      return f;
    };
    final memory = MemoryClientFolderMemory();
    await _pump(
      tester,
      const SellerClientScreen(clientId: 'c1'),
      overrides: clientCardOverrides(api, folders: true, memory: memory),
    );
    // Karta ochilganda papka fonda tayyorlandi.
    expect(folders.map((f) => f['name']), ['Mijozlar', 'Karimova Dilfuza · TH-418205']);
    expect(_texts(tester), contains('Mijoz papkasi'), reason: 'izohda papka nomi emas — oddiy "Mijoz papkasi"');
    await _tap(tester, find.byKey(const ValueKey('seller-client-files')));
    expect(find.text('route:/s/files?folder=wf-2'), findsOneWidget);
    expect(api.count('POST /workspace/folders'), 2);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(clientCardApi()));
    // "Fayllar" kartasi — tugma bilan bir xil.
    await _section(tester, 'files');
    expect(find.text('route:/s/files'), findsOneWidget);
    expect(find.text("Mijoz papkasi hali tayyor emas. Fayllarim ochildi."), findsOneWidget);
  });

  testWidgets('the section rows in order: works, files, checklist, history', (tester) async {
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(clientCardApi()));
    Offset at(String name) => tester.getTopLeft(find.byKey(ValueKey('seller-client-hub-$name')));
    final works = at('works'), files = at('files'), check = at('checklist'), pay = at('history');
    // 2026-11-26: oddiy o'lchamdagi ro'yxat — bitta ustun, tepadan pastga.
    expect(works.dy, lessThan(files.dy));
    expect(files.dy, lessThan(check.dy));
    expect(check.dy, lessThan(pay.dy));
    expect(works.dx, pay.dx);
    // "Mijoz ishlari" izohi ro'yxatdagidek: ishlar va buyurtmalar alohida.
    expect(_texts(tester), isNot(contains('5 ta ish')));
    // Tugmalar kartalardan oldin.
    expect(tester.getTopLeft(find.byKey(const ValueKey('seller-client-chat'))).dy, lessThan(works.dy));
    expect(tester.getTopLeft(find.byKey(const ValueKey('seller-client-files'))).dy, lessThan(works.dy));
  });

  testWidgets('a done checklist item is struck through; an open one is not', (tester) async {
    await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(clientCardApi()));
    await _section(tester, 'checklist');
    TextDecoration? decoration(String id, String title) =>
        tester.widget<Text>(find.descendant(of: _item(id), matching: find.text(title))).style?.decoration;
    expect(decoration('i1', "Mijoz hujjatlarini o'rganish"), TextDecoration.lineThrough);
    expect(decoration('i2', "Mijoz bilan dastlabki suhbat o'tkazish"), isNot(TextDecoration.lineThrough));
  });
}
