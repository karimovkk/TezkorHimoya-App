import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/success_badge.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/client_groups.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/client_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/conflict_check_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_client_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_nav.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/seller_clients_screen.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_labels.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_order_card.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_tile.dart';

import '../../../test_preview/fakes/client_card_fakes.dart';
import '../../../test_preview/fakes/seller_clients_fakes.dart';

/// Ochilgan sahifalar (`route:/s/...`) — haqiqiy router o'rnida.
Future<void> _pump(WidgetTester tester, Widget child, {required List<Override> overrides, double height = 1600}) async {
  tester.view.physicalSize = Size(393 * 3, height * 3);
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

/// Ekrandagi hamma matnlar (bir qatorga).
String _texts(WidgetTester tester) => [
  for (final e in find.byType(RichText).evaluate())
    if ((e.renderObject! as RenderParagraph).attached) (e.renderObject! as RenderParagraph).text.toPlainText(),
].join('\n');

/// [_texts], bo'linmas bo'shliqlar oddiy bo'shliq bilan (summa va sanoqlar bo'linmaydi).
String _plain(WidgetTester tester) => _texts(tester).replaceAll('\u00A0', ' ');

/// Tizimning "orqaga"si (Android tugmasi / iOS surish).
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Formani natijasi bilan ochadigan sahifa (natija ekranda yoziladi).
class _FormHost extends StatefulWidget {
  const _FormHost();

  @override
  State<_FormHost> createState() => _FormHostState();
}

class _FormHostState extends State<_FormHost> {
  String _result = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        TextButton(
          onPressed: () async {
            final saved = await SellerClientsNav.openForm(context);
            setState(() => _result = 'saved:$saved');
          },
          child: const Text('open-form'),
        ),
        Text('result:$_result'),
      ],
    ),
  );
}

void main() {
  group('list', () {
    testWidgets('cards: counts, masked phone or its lock, manual, active, conflict', (tester) async {
      final api = previewClientsApi();
      await _pump(tester, const SellerClientsScreen(), overrides: clientsOverrides(api));
      expect(find.byType(ClientTile), findsNWidgets(5));
      final text = _texts(tester);
      expect(text, contains('3 ta ish · 2 ta buyurtma'));
      expect(text, contains('+998 90 *** ** 67'));
      expect(text, contains('Telefon buyurtma tasdiqlangach ochiladi'));
      expect(text, contains("Qo'lda qo'shilgan"));
      expect(text, contains('2 ta faol ish'));
      expect(text, contains('Ziddiyat ehtimoli'));
      // So'nggi faollik — qator o'ng tomonida qisqa sana.
      expect(text, contains(ClientLabels.dayShort(DateTime(2026, 11, 20, 12), 'uz')));
      // To'liq raqam ekranda yo'q (faqat yashirilgan ko'rinish).
      expect(text, isNot(contains('901112267')));
      expect(text, isNot(contains('90 111 22 67')));
      // Nol sanoq yozilmaydi.
      expect(text, isNot(contains('0 ta ish')));
      expect(api.unexpected, isEmpty);
    });

    testWidgets('on entry «Hammasi» is selected (no automatic filter); one row', (tester) async {
      await _pump(tester, const SellerClientsScreen(), overrides: clientsOverrides(previewClientsApi()));
      final bar = tester.widget<CapsuleFilterBar<ClientGroup>>(find.byType(CapsuleFilterBar<ClientGroup>));
      expect(bar.value, ClientGroup.all);
      expect(bar.items.first.value, ClientGroup.all);
      expect(find.byType(ClientTile), findsNWidgets(5));
      // Kapsulalar bitta qatorda (hammasining tepasi bir xil).
      final tops = {
        for (final e
            in find
                .descendant(of: find.byType(CapsuleFilterBar<ClientGroup>), matching: find.byType(InkWell))
                .evaluate())
          (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy.round(),
      };
      expect(tops, hasLength(1));
    });

    testWidgets('filters and search', (tester) async {
      await _pump(tester, const SellerClientsScreen(), overrides: clientsOverrides(previewClientsApi()));
      await _tap(tester, find.text('Ziddiyatli'));
      expect(find.byType(ClientTile), findsOneWidget);
      expect(find.text('Saidova Madina'), findsOneWidget);
      await _tap(tester, find.text('Faol'));
      expect(find.byType(ClientTile), findsNWidgets(2));
      await _tap(tester, find.text('Hammasi'));
      await tester.enterText(find.byType(TextField), 'saidova');
      await tester.pumpAndSettle();
      expect(find.byType(ClientTile), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Zafar');
      await tester.pumpAndSettle();
      expect(find.byType(ClientTile), findsNothing);
      expect(find.text("Bu so'rov bo'yicha mijoz topilmadi"), findsOneWidget);
    });

    testWidgets('unverified: lock, no request, "Tasdiqdan o\'tish" opens onboarding', (tester) async {
      final api = previewClientsApi();
      await _pump(
        tester,
        const SellerClientsScreen(),
        overrides: clientsOverrides(api, session: () => ClientsSellerSession(limited: true)),
      );
      expect(find.text('Mijozlar bazasi hisobingiz tasdiqlangach ochiladi.'), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-clients-add')), findsNothing);
      expect(api.calls, isEmpty);
      await _tap(tester, find.text("Tasdiqdan o'tish"));
      expect(find.text('route:/s/onboarding'), findsOneWidget);
    });

    testWidgets('403: closed, no add button; error: retry', (tester) async {
      final forbidden = ClientsFakeApi({'GET /lawyers/me/clients': (_) => throw ApiError(403, code: 'forbidden')});
      await _pump(tester, const SellerClientsScreen(), overrides: clientsOverrides(forbidden));
      expect(find.text('Bu bo\'lim hisobingiz uchun yopilgan.'), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-clients-add')), findsNothing);

      var fail = true;
      final flaky = ClientsFakeApi({
        'GET /lawyers/me/clients': (_) => fail ? throw ApiError(500) : {'items': previewClientRows()},
      });
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, const SellerClientsScreen(), overrides: clientsOverrides(flaky));
      expect(find.text('Qayta urinish'), findsOneWidget);
      fail = false;
      await _tap(tester, find.text('Qayta urinish'));
      expect(find.byType(ClientTile), findsNWidgets(5));
    });

    testWidgets('empty base: explanation, conflict check and add', (tester) async {
      await _pump(tester, const SellerClientsScreen(), overrides: clientsOverrides(previewClientsApi(rows: const [])));
      expect(find.text("Hozircha mijoz yo'q"), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-clients-check')), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-clients-add')), findsOneWidget);
    });

    testWidgets('card opens the client; conflict check opens its page', (tester) async {
      await _pump(tester, const SellerClientsScreen(), overrides: clientsOverrides(previewClientsApi()));
      await _tap(tester, find.text('Karimova Dilfuza'));
      // Mijoz kartasi — router yo'li (`/s/clients/:id`).
      expect(find.textContaining('route:/s/clients/'), findsOneWidget);
      await _back(tester);
      await _tap(tester, find.byKey(const ValueKey('seller-clients-check')));
      expect(find.byType(ConflictCheckScreen), findsOneWidget);
    });

    testWidgets('add: saved client → short message and the list is read again', (tester) async {
      final api = previewClientsApi(conflict: clearJson);
      await _pump(tester, const SellerClientsScreen(), overrides: clientsOverrides(api));
      await _tap(tester, find.byKey(const ValueKey('seller-clients-add')));
      expect(find.byType(ClientFormScreen), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('seller-client-form-name')), 'Yusupov Jasur');
      await _tap(tester, find.byKey(const ValueKey('seller-client-form-save')));
      expect(find.byType(ClientFormScreen), findsNothing);
      expect(find.text("Mijoz qo'shildi"), findsOneWidget);
      expect(api.count('POST /lawyers/me/clients'), 1);
      expect(api.count('GET /lawyers/me/clients'), 2);
    });
  });

  group('detail', () {
    /// Bo'lim kartasi (`works`, `files`, `checklist`, `history`) — o'z sahifasini ochadi.
    Future<void> section(WidgetTester tester, String name) =>
        _tap(tester, find.byKey(ValueKey('seller-client-hub-$name')));

    testWidgets('head, conflict, notes, buttons, 4 tiles; sections open their pages; rows open theirs', (tester) async {
      final api = clientCardApi(detail: cardDetailJson(conflict: true, notes: 'Ajrashish ishi'));
      await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(api), height: 4200);
      final text = _plain(tester);
      expect(text, contains('Karimova Dilfuza'));
      expect(text, contains('Mijoz: 12.10.2026 dan'));
      expect(text, contains('+998 90 *** ** 67'));
      expect(text, contains('Toshkent shahri'));
      expect(text, contains("Manfaatlar to'qnashuvi ehtimoli"));
      expect(text, contains('Ajrashish ishi'));
      expect(text, isNot(contains('901112267')));
      // Kartada kapsula filtr va eski bo'limlar yo'q — 4 ta karta.
      expect(find.byWidgetPredicate((w) => '${w.runtimeType}'.startsWith('CapsuleFilterBar')), findsNothing);
      for (final key in ['seller-client-active', 'seller-client-payments', 'seller-client-services']) {
        expect(find.byKey(ValueKey(key)), findsNothing, reason: key);
      }
      for (final name in ['works', 'files', 'checklist', 'history']) {
        expect(find.byKey(ValueKey('seller-client-hub-$name')), findsOneWidget, reason: name);
      }

      await _tap(tester, find.byKey(const ValueKey('seller-client-chat')));
      expect(find.text('route:/s/chats/room1'), findsOneWidget);
      await _back(tester);

      await _tap(tester, find.byKey(const ValueKey('seller-client-request-doc')));
      expect(find.text('route:/s/doc-requests?client=c1'), findsOneWidget);
      await _back(tester);

      await _tap(tester, find.byKey(const ValueKey('seller-client-check')));
      expect(find.byType(ConflictCheckScreen), findsOneWidget);
      await _back(tester);

      // "Mijoz ishlari": xizmatlari, ishlar va hujjatlar.
      await section(tester, 'works');
      expect(find.text('Mijoz ishlari'), findsWidgets);
      await _tap(tester, find.byKey(const ValueKey('client-service-o2')));
      expect(find.text('route:/s/requests/orders/o2'), findsOneWidget);
      await _back(tester);
      expect(find.byKey(const ValueKey('seller-client-cases')), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('client-record-c-case1')));
      expect(find.text('route:/s/cases/case1'), findsOneWidget);
      await _back(tester);
      expect(find.byKey(const ValueKey('seller-client-documents')), findsOneWidget);
      expect(_plain(tester), contains('Hujjat tayyor · 19.11.2026'));
      await _back(tester);
      expect(find.byKey(const ValueKey('seller-client-hub-works')), findsOneWidget, reason: 'back on the card');
      expect(api.unexpected, isEmpty);
    });

    testWidgets('history page: order and case open, chat opens when chats are open', (tester) async {
      await _pump(
        tester,
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi()),
        height: 4200,
      );
      await section(tester, 'history');
      expect(find.byKey(const ValueKey('seller-client-history')), findsOneWidget);
      expect(find.text("Buyurtma: Oilaviy nizolar bo'yicha maslahat"), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('client-record-h-1-case-case1')));
      expect(find.text('route:/s/cases/case1'), findsOneWidget);
      await _back(tester);
      await _tap(tester, find.byKey(const ValueKey('client-record-h-2-secure_chat-room1')));
      expect(find.text('route:/s/chats/room1'), findsOneWidget);
    });

    // 2026-11-26 (egasi: "ish yakunlangandan keyin mijoz kartasida chatga o'tish bo'lsin").
    testWidgets('no chats on the card, but an order has its room: "Go to chat" opens that room', (tester) async {
      await _pump(
        tester,
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi(detail: cardDetailJson(chats: 0))),
        height: 4200,
      );
      expect(find.byKey(const ValueKey('seller-client-chat')), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('seller-client-chat')));
      expect(find.textContaining('route:/s/chats/'), findsOneWidget);
    });

    testWidgets('secure_chat closed: no chat buttons, chat history row does not open', (tester) async {
      await _pump(
        tester,
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi(), session: () => ClientsSellerSession(secureChat: false)),
        height: 4200,
      );
      expect(find.byKey(const ValueKey('seller-client-chat')), findsNothing);
      expect(find.text("Chatga o'tish"), findsNothing);
      await section(tester, 'checklist');
      expect(find.byKey(const ValueKey('client-order-o1')), findsOneWidget);
      expect(find.byKey(const ValueKey('client-order-chat-o1')), findsNothing);
      await _back(tester);
      await section(tester, 'history');
      await _tap(tester, find.byKey(const ValueKey('client-record-h-2-secure_chat-room1')));
      expect(find.textContaining('route:'), findsNothing);
    });

    testWidgets('lawyer_works hidden: cases are view-only', (tester) async {
      await _pump(
        tester,
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(
          clientCardApi(),
          session: () => ClientsSellerSession(hidden: {PageIds.lawyerWorks}),
        ),
        height: 4200,
      );
      await section(tester, 'works');
      await _tap(tester, find.byKey(const ValueKey('client-record-c-case1')));
      expect(find.textContaining('route:'), findsNothing);
    });

    testWidgets('several chats: "Chatga o\'tish" opens a sheet, chats named by their order', (tester) async {
      await _pump(
        tester,
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi(detail: cardDetailJson(chats: 4))),
      );
      expect(find.byKey(const ValueKey('seller-client-chat-room1')), findsNothing, reason: 'only after the tap');
      await _tap(tester, find.byKey(const ValueKey('seller-client-chat')));
      expect(find.byType(SheetFrame), findsOneWidget);
      expect(find.text('Qaysi chatni ochamiz?'), findsOneWidget);
      // Oynada hamma chat (avvalgi 3 ta cheklovi asosiy sahifadagi joy uchun edi).
      for (final id in ['room1', 'room2', 'room3', 'room4']) {
        expect(find.byKey(ValueKey('seller-client-chat-$id')), findsOneWidget, reason: id);
      }
      expect(find.text("Maxfiy chat: Oilaviy nizolar bo'yicha maslahat"), findsOneWidget);
      expect(find.text("Maxfiy chat: Da'vo arizasini tayyorlash${ClientLabels.sep}Yakunlangan"), findsOneWidget);
      expect(find.text('Maxfiy chat 3${ClientLabels.sep}Yakunlangan'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('seller-client-chat-room3')));
      expect(find.byType(SheetFrame), findsNothing);
      expect(find.text('route:/s/chats/room3'), findsOneWidget);
    });

    testWidgets('manual client: own base, no chat, no document request, no orders requested', (tester) async {
      final api = clientCardApi();
      await _pump(tester, const SellerClientScreen(clientId: 'm1'), overrides: clientCardOverrides(api), height: 2400);
      final text = _plain(tester);
      expect(text, contains("O'z bazangizdan"));
      expect(text, contains('"Ali Trade" MChJ'));
      expect(text, contains('Samarqand'));
      expect(text, isNot(contains('0 ta ish')));
      expect(find.byKey(const ValueKey('seller-client-request-doc')), findsNothing);
      expect(find.byKey(const ValueKey('seller-client-chat')), findsNothing);
      expect(find.byKey(const ValueKey('seller-client-files')), findsOneWidget);
      await section(tester, 'checklist');
      expect(find.byType(ClientOrderCard), findsNothing);
      expect(find.text("Faol ish yo'q. Nazorat ro'yxati faol buyurtmada chiqadi."), findsOneWidget);
      await _back(tester);
      await section(tester, 'history');
      expect(_plain(tester), contains("Mijoz qo'shildi: Yusupov Jasur"));
      expect(api.calls.where((c) => c.contains('/marketplace/')), isEmpty);
    });

    testWidgets('hidden phone: reason instead of the number', (tester) async {
      await _pump(
        tester,
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(clientCardApi(detail: clientDetailJson(phoneVisible: false))),
      );
      expect(find.text('Telefon buyurtma tasdiqlangach ochiladi'), findsOneWidget);
    });

    testWidgets('404 is not an error; 403 is closed; other errors retry', (tester) async {
      await _pump(tester, const SellerClientScreen(clientId: 'zz'), overrides: clientCardOverrides(clientCardApi()));
      expect(find.text('Bu mijoz bilan ish topilmadi.'), findsOneWidget);
      expect(find.text('Qayta urinish'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      final forbidden = ClientsFakeApi({
        'GET /lawyers/me/clients/c1': (_) => throw ApiError(403, code: 'role_page_access_denied'),
      });
      await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientsOverrides(forbidden));
      expect(find.text("Bu bo'lim hisobingiz uchun yopilgan."), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      var fail = true;
      final flaky = clientCardApi();
      final ok = flaky.routes['GET /lawyers/me/clients/c1']!;
      flaky.routes['GET /lawyers/me/clients/c1'] = (b) => fail ? throw ApiError(500) : ok(b);
      await _pump(tester, const SellerClientScreen(clientId: 'c1'), overrides: clientCardOverrides(flaky));
      fail = false;
      await _tap(tester, find.text('Qayta urinish'));
      expect(find.text('Karimova Dilfuza'), findsOneWidget);
    });

    testWidgets('unverified: lock without a request', (tester) async {
      final api = clientCardApi();
      await _pump(
        tester,
        const SellerClientScreen(clientId: 'c1'),
        overrides: clientCardOverrides(api, session: () => ClientsSellerSession(limited: true)),
      );
      expect(find.text('Mijozlar bazasi hisobingiz tasdiqlangach ochiladi.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });
  });

  group('form', () {
    Future<ClientsFakeApi> openForm(WidgetTester tester, ClientsFakeApi api) async {
      await _pump(tester, const _FormHost(), overrides: clientsOverrides(api));
      await _tap(tester, find.text('open-form'));
      expect(find.byType(ClientFormScreen), findsOneWidget);
      return api;
    }

    Future<void> type(WidgetTester tester, String key, String text) async {
      await tester.enterText(find.byKey(ValueKey(key)), text);
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) => _tap(tester, find.byKey(const ValueKey('seller-client-form-save')));

    testWidgets('local validation: name, phone, PINFL — nothing is sent', (tester) async {
      final api = await openForm(tester, previewClientsApi());
      await save(tester);
      expect(find.text("F.I.Sh. kamida 2 ta harfdan iborat bo'lsin"), findsOneWidget);
      await type(tester, 'seller-client-form-name', 'Yusupov Jasur');
      await type(tester, 'seller-client-form-phone', '90123');
      await type(tester, 'seller-client-form-pinfl', '3120');
      await save(tester);
      expect(find.text("Telefon raqamini to'liq kiriting (9 ta raqam)"), findsOneWidget);
      expect(find.text('JShShIR 14 ta raqamdan iborat'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('values: commas make capsules, × removes; pending text is sent too', (tester) async {
      final api = await openForm(tester, previewClientsApi(conflict: clearJson));
      await type(tester, 'seller-client-form-name', 'Yusupov Jasur');
      await type(tester, 'seller-client-form-opponents', 'Sharq Invest, Karimov Botir;');
      expect(find.text('Sharq Invest'), findsOneWidget);
      expect(find.text('Karimov Botir'), findsOneWidget);
      await _tap(tester, find.text('Karimov Botir'));
      expect(find.text('Karimov Botir'), findsNothing);
      await type(tester, 'seller-client-form-representatives', 'Rahimov Anvar');
      await save(tester);
      expect(find.text('result:saved:true'), findsOneWidget);
      final body = api.bodies.last! as Map;
      expect(body['opponents'], ['Sharq Invest']);
      expect(body['representatives'], ['Rahimov Anvar']);
      final check = api.bodies.first! as Map;
      expect(check['opponent'], 'Sharq Invest');
      expect(check['representatives'], ['Rahimov Anvar']);
    });

    testWidgets('conflict: sheet with reasons; "Tuzatish" keeps the form; "Baribir saqlash" saves', (tester) async {
      final api = await openForm(tester, previewClientsApi());
      await type(tester, 'seller-client-form-name', 'Yusupov Jasur');
      await type(tester, 'seller-client-form-phone', '935550011');
      await save(tester);
      expect(find.text('Qarshi tomon boshqa ishingizda uchraydi'), findsWidgets);
      expect(find.text('Telefon mijozlar bazangizda bor'), findsWidgets);
      expect(api.count('POST /lawyers/me/clients'), 0);
      expect((api.bodies.first! as Map)['phone'], '+998935550011');

      await _tap(tester, find.text('Tuzatish'));
      expect(find.byType(ClientFormScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('seller-client-form-matches')), findsOneWidget);
      expect(api.count('POST /lawyers/me/clients'), 0);

      await save(tester);
      await _tap(tester, find.text('Baribir saqlash'));
      expect(find.text('result:saved:true'), findsOneWidget);
      expect(api.count('POST /lawyers/me/clients'), 1);
    });

    testWidgets('editing a field clears the shown conflict', (tester) async {
      await openForm(tester, previewClientsApi());
      await type(tester, 'seller-client-form-name', 'Yusupov Jasur');
      await type(tester, 'seller-client-form-phone', '935550011');
      await save(tester);
      await _tap(tester, find.text('Tuzatish'));
      expect(find.byKey(const ValueKey('seller-client-form-matches')), findsOneWidget);
      await type(tester, 'seller-client-form-phone', '935550012');
      expect(find.byKey(const ValueKey('seller-client-form-matches')), findsNothing);
    });

    testWidgets('check error → still saved', (tester) async {
      final api = await openForm(
        tester,
        ClientsFakeApi({
          'POST /conflicts/check': (_) => throw ApiError.network(),
          'POST /lawyers/me/clients': (_) => {'id': 'm9'},
        }),
      );
      await type(tester, 'seller-client-form-name', 'Yusupov Jasur');
      await type(tester, 'seller-client-form-pinfl', '31203856420019');
      await save(tester);
      expect(find.text('result:saved:true'), findsOneWidget);
      expect(api.calls, ['POST /conflicts/check', 'POST /lawyers/me/clients']);
    });

    testWidgets('422 field error under the field; other errors at the end of the form', (tester) async {
      await openForm(
        tester,
        ClientsFakeApi({
          'POST /lawyers/me/clients': (_) =>
              throw ApiError(422, fieldErrors: {'body.name': "Ism juda uzun"}, data: const {}),
        }),
      );
      await type(tester, 'seller-client-form-name', 'Yusupov Jasur');
      await save(tester);
      expect(find.text('Ism juda uzun'), findsOneWidget);
      expect(find.byType(ClientFormScreen), findsOneWidget);
      await type(tester, 'seller-client-form-name', 'Yusupov J');
      expect(find.text('Ism juda uzun'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await openForm(tester, ClientsFakeApi({'POST /lawyers/me/clients': (_) => throw ApiError(500)}));
      await type(tester, 'seller-client-form-name', 'Yusupov Jasur');
      await save(tester);
      expect(find.byKey(const ValueKey('seller-client-form-error')), findsOneWidget);
      expect(find.text('Mijoz saqlanmadi'), findsOneWidget);
    });

    testWidgets('leaving with unsaved data asks first (red sheet)', (tester) async {
      await openForm(tester, previewClientsApi());
      await type(tester, 'seller-client-form-name', 'Yusupov');
      await _back(tester);
      expect(find.text("O'zgarishlar saqlanmasinmi?"), findsOneWidget);
      await _tap(tester, find.text('Orqaga'));
      expect(find.byType(ClientFormScreen), findsOneWidget);
      await _back(tester);
      await _tap(tester, find.text('Saqlamasdan yopish'));
      expect(find.byType(ClientFormScreen), findsNothing);
      expect(find.text('result:saved:false'), findsOneWidget);
    });
  });

  group('conflict check', () {
    testWidgets('needs one field; clear result is a blue state, not a success badge', (tester) async {
      final api = previewClientsApi(conflict: clearJson);
      await _pump(tester, const ConflictCheckScreen(), overrides: clientsOverrides(api));
      final run = find.byKey(const ValueKey('seller-clients-check-run'));
      expect(tester.widget<InkWell>(find.descendant(of: run, matching: find.byType(InkWell))).onTap, isNull);
      await tester.enterText(find.byKey(const ValueKey('seller-clients-check-phone')), '901112267');
      await tester.pumpAndSettle();
      await _tap(tester, run);
      expect(find.text("To'qnashuv topilmadi"), findsOneWidget);
      expect(find.byType(SuccessBadge), findsNothing);
      expect(api.bodies.single, {'phone': '+998901112267', 'representatives': <String>[]});
      // Maydon o'zgarsa eski natija yo'qoladi.
      await tester.enterText(find.byKey(const ValueKey('seller-clients-check-phone')), '90111226');
      await tester.pumpAndSettle();
      expect(find.text("To'qnashuv topilmadi"), findsNothing);
    });

    testWidgets('matches: reasons; case opens "Mening ishlarim", record opens the client', (tester) async {
      final api = previewClientsApi();
      await _pump(tester, const ConflictCheckScreen(), overrides: clientsOverrides(api));
      await tester.enterText(find.byKey(const ValueKey('seller-clients-check-opponent')), 'Sharq Invest');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('seller-clients-check-run')));
      expect(find.text('Qarshi tomon boshqa ishingizda uchraydi'), findsOneWidget);
      expect(find.text('Telefon mijozlar bazangizda bor'), findsOneWidget);
      await _tap(tester, find.text('"Sharq Invest" MChJ — ijara nizosi'));
      expect(find.text('route:/s/cases/case9'), findsOneWidget);
      await _back(tester);
      await _tap(tester, find.text('Yusupov Jasur'));
      // Bazadagi yozuv — mijoz kartasi yo'li (`/s/clients/<client_record_id>`).
      expect(find.textContaining('route:/s/clients/'), findsOneWidget);
    });

    testWidgets('more than 8 matches: "Yana N ta moslik"', (tester) async {
      await _pump(
        tester,
        const ConflictCheckScreen(),
        overrides: clientsOverrides(previewClientsApi(conflict: conflictJson(extra: 9))),
      );
      await tester.enterText(find.byKey(const ValueKey('seller-clients-check-opponent')), 'Sharq Invest');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('seller-clients-check-run')));
      expect(find.text('Yana 3 ta moslik'), findsOneWidget);
    });

    testWidgets('error stays on the page; invalid PINFL is not sent', (tester) async {
      final api = ClientsFakeApi({'POST /conflicts/check': (_) => throw ApiError(500)});
      await _pump(tester, const ConflictCheckScreen(), overrides: clientsOverrides(api));
      await tester.enterText(find.byKey(const ValueKey('seller-clients-check-pinfl')), '3120');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('seller-clients-check-run')));
      expect(find.text('JShShIR 14 ta raqamdan iborat'), findsOneWidget);
      expect(api.calls, isEmpty);
      await tester.enterText(find.byKey(const ValueKey('seller-clients-check-pinfl')), '31203856420019');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('seller-clients-check-run')));
      expect(find.text("Tekshirib bo'lmadi"), findsOneWidget);
    });

    testWidgets('lawyer_works hidden: case match does not open', (tester) async {
      await _pump(
        tester,
        const ConflictCheckScreen(),
        overrides: clientsOverrides(
          previewClientsApi(),
          session: () => ClientsSellerSession(hidden: {PageIds.lawyerWorks}),
        ),
      );
      await tester.enterText(find.byKey(const ValueKey('seller-clients-check-opponent')), 'Sharq Invest');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('seller-clients-check-run')));
      await _tap(tester, find.text('"Sharq Invest" MChJ — ijara nizosi'));
      expect(find.textContaining('route:'), findsNothing);
    });
  });
}
