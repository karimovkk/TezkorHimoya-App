import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/order_view/order_view.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_call_actions.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/orders_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../helpers/app_harness.dart';
import 'order_test_app.dart';

// Mijozning buyurtmadan qo'ng'irog'i (2026-11-23): ish kartasida "Chatni
// ochish" ostida Audio va Video — qachon ko'rinadi, bosilganda nima ketadi
// (soxta ApiClient, production'ga so'rov yo'q), xatolar, "Hozirgi qo'ng'iroq
// tugaydi" oynasi va 320–430 pt × 5 yozuv × matn ×1/1,3/2 × yorug'/qorong'i
// (haqiqiy shriftlar) — hech narsa kesilmaydi, bosiladigan joy ≥ 48 pt.

final l = lookupAppLocalizations(const Locale('uz'));

const _audio = ValueKey('order-call-audio');
const _video = ValueKey('order-call-video');

/// Pastki paneldagi dumaloq qo'ng'iroq tugmasi (2026-11-28, egasi namunasi).
const _round = ValueKey('order-call-round');

/// Dumaloq tugma → "Qanday qo'ng'iroq qilamiz?" → Audio yoki Video (oyna yopiladi, so'rov ketadi).
Future<void> _choose(WidgetTester tester, {required bool video}) async {
  // Sahifa tili (o'zbekcha bo'lmasligi ham mumkin).
  final loc = AppLocalizations.of(tester.element(find.byKey(_round)));
  await tester.tap(find.byKey(_round));
  await tester.pumpAndSettle();
  await tester.tap(find.text(video ? loc.ordersCallVideo : loc.ordersCallAudio).last);
}

const _room = 'room-2';
const _calls = 'GET /secure-chats/$_room/calls';
const _create = 'POST /secure-chats/$_room/calls';

class _ClientSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-client', 'role': 'client', 'name': 'Aziz Karimov'}),
  );
}

Map<String, dynamic> _working([Map<String, dynamic> extra = const {}]) => {
  'id': 'o2',
  'work_id': 'MP-20261102-0002',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': "Da'vo arizasi",
  'currency': 'UZS',
  'lawyer': {'id': 'u-9', 'name': 'Dilshod Rahimov'},
  'can_start_chat': true,
  'contact_unlocked': true,
  'secure_chat_room_id': _room,
  'started_at': '2026-11-02T10:00:00Z',
  'created_at': '2026-11-02T09:00:00Z',
  ...extra,
};

Map<String, dynamic> _created({String id = 'call-1', String type = 'audio'}) => {
  'id': id,
  'room_id': _room,
  'call_type': type,
  'status': 'ringing',
  'caller_user_id': 'u-client',
  'livekit_url': 'wss://lk.example',
  'livekit_token': 'tok-$id',
  'livekit_room': 'lk-$id',
};

CallSession _otherCall({String room = 'room-other', String id = 'call-other'}) => CallSession(
  sessionId: id,
  url: 'wss://lk.example',
  token: 't',
  room: 'lk-$id',
  callType: 'audio',
  title: 'Boshqa suhbat',
  roomId: room,
  isCaller: true,
);

/// Buyurtma sahifasi (o'zbekcha, 393 pt, uzun ekran) soxta ApiClient bilan.
Future<FakeOrdersApi> _open(
  WidgetTester tester,
  Map<String, dynamic> order, {
  Map<String, Object? Function(Object? body, Map<String, dynamic>? query)> routes = const {},
}) async {
  tester.view.physicalSize = const Size(393 * 3, 1600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final api = FakeOrdersApi({'GET /marketplace/me/orders/${order['id']}': (_, _) => order, ...routes});
  await tester.pumpWidget(
    appHarness(
      OrderDetailScreen(orderId: order['id'] as String),
      overrides: [...orderOverrides(api), sessionProvider.overrideWith(_ClientSession.new)],
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(OrderDetailScreen)));

/// Daraxt yopiladi: taymerlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  group('when the call buttons show', () {
    testWidgets('a paid order at work: one round call button left of «Open chat» in the bottom bar', (tester) async {
      await _open(tester, _working());
      final bar = find.byType(OrderBottomBar);
      expect(find.descendant(of: bar, matching: find.byKey(_round)), findsOneWidget);
      expect(find.byKey(_audio), findsNothing, reason: 'one round button, not the pair');
      final round = tester.getRect(find.byKey(_round));
      final chat = tester.getRect(find.descendant(of: bar, matching: find.text(l.ordersOpenChat)));
      expect(round.right, lessThan(chat.left), reason: 'left of the chat');
      expect(round.height, greaterThanOrEqualTo(48));
      // Ikkala tur ruxsat etilgan — tanlov oynasi.
      await tester.tap(find.byKey(_round));
      await tester.pumpAndSettle();
      expect(find.text(l.ordersCallChoose), findsOneWidget);
      expect(find.text(l.ordersCallAudio), findsOneWidget);
      expect(find.text(l.ordersCallVideo), findsOneWidget);
      await _close(tester);
    });

    testWidgets('the screen reader hears the full name, the button keeps its tap', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _working());
      expect(find.bySemanticsLabel(l.ordersCallRound), findsOneWidget);
      handle.dispose();
      await _close(tester);
    });

    testWidgets('started, delivered and the cancellation review also call; awaiting only with the chat open', (
      tester,
    ) async {
      for (final o in [
        _working({'status': 'paid', 'started_at': null}),
        _working({'status': 'delivered'}),
        _working({'status': 'cancellation_review'}),
        _working({
          'status': 'sent_to_seller',
          'started_at': null,
          'details': {
            'assignment_status': 'waiting_seller_acceptance',
            'acceptance_deadline_at': DateTime.now().toUtc().add(const Duration(minutes: 20)).toIso8601String(),
          },
        }),
      ]) {
        await _open(tester, o);
        expect(find.byKey(_round), findsOneWidget, reason: '${o['status']}');
        await _close(tester);
      }
    });

    testWidgets('no buttons: unpaid, closed, chat shut, no specialist, operator deciding', (tester) async {
      for (final o in [
        _working({'status': 'pending_payment', 'payment_status': 'pending', 'started_at': null}),
        _working({'status': 'completed', 'can_start_chat': false, 'chat_read_only': true}),
        _working({'status': 'cancelled', 'can_start_chat': false}),
        _working({'can_start_chat': false}),
        _working({'contact_unlocked': false}),
        _working({'secure_chat_room_id': '', 'can_start_chat': false}),
        _working({'lawyer': null}),
        _working({'waiting_replacement_acceptance': true}),
        _working({'status': 'resolution_required', 'started_at': null}),
      ]) {
        await _open(tester, o);
        expect(find.byKey(_round), findsNothing, reason: '$o');
        expect(find.byKey(_audio), findsNothing, reason: '$o');
        await _close(tester);
      }
    });

    test('OrderCallActions.shows: kinds, specialist and refusals', () {
      bool shows(Map<String, dynamic> o, {bool refused = false}) =>
          OrderCallActions.shows(OrderCase.of(MarketOrder.fromJson(o)), refused: refused);
      expect(shows(_working()), isTrue);
      expect(shows(_working(), refused: true), isFalse);
      expect(shows(_working({'lawyer': null})), isFalse);
      expect(shows(_working({'payment_status': 'pending', 'status': 'pending_payment', 'started_at': null})), isFalse);
      final facts = OrderCallActions.factsOf(MarketOrder.fromJson(_working()));
      expect(facts.roomId, _room);
      expect(facts.lawyerUserId, 'u-9');
      expect(facts.settled, isTrue);
      expect(facts.chatOpen, isTrue);
      expect(facts.gate, CallGate.ok);
    });
  });

  group('starting a call', () {
    testWidgets('Audio: the specialist is invited, the call opens with his name', (tester) async {
      final api = await _open(
        tester,
        _working(),
        routes: {
          _calls: (_, _) => {'calls': <Object>[]},
          _create: (_, _) => _created(),
        },
      );
      await _choose(tester, video: false);
      await tester.pump();
      await tester.pump();
      expect(api.calls.where((c) => c.contains('/secure-chats/')), [_calls, _create]);
      expect(api.bodies[_create], {
        'call_type': 'audio',
        'title': "Da'vo arizasi",
        'participant_user_ids': ['u-9'],
      });
      final active = _container(tester).read(activeCallProvider);
      expect(active, isNotNull);
      expect(active!.session.sessionId, 'call-1');
      expect(active.session.roomId, _room);
      expect(active.session.isCaller, isTrue);
      expect(active.session.isVideo, isFalse);
      expect(active.session.title, OrderCase.of(MarketOrder.fromJson(_working())).seller);
      expect(active.session.canJoin, isTrue);
      await _close(tester);
    });

    testWidgets('Video: a video call', (tester) async {
      final api = await _open(
        tester,
        _working(),
        routes: {
          _calls: (_, _) => const <Object>[],
          _create: (_, _) => _created(type: 'video'),
        },
      );
      await _choose(tester, video: true);
      await tester.pump();
      await tester.pump();
      expect((api.bodies[_create]! as Map)['call_type'], 'video');
      expect(_container(tester).read(activeCallProvider)!.session.isVideo, isTrue);
      await _close(tester);
    });

    testWidgets('while starting: a spinner in the round button, it is off, one request only', (tester) async {
      final answer = Completer<Object?>();
      final api = await _open(
        tester,
        _working(),
        routes: {_calls: (_, _) => const <Object>[], _create: (_, _) => answer.future},
      );
      await _choose(tester, video: false);
      await tester.pump();
      expect(find.descendant(of: find.byKey(_round), matching: find.byType(CircularProgressIndicator)), findsOneWidget);
      // Tanlov oynasi yopilib bo'ldi (so'rov hali kutilmoqda — aylana to'xtamaydi, shuning uchun vaqt bilan).
      await tester.pump(const Duration(milliseconds: 600));
      // Kutishda bosilsa — oyna ham, ikkinchi so'rov ham yo'q.
      await tester.tap(find.byKey(_round), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(l.ordersCallChoose), findsNothing);
      expect(api.count(_create), 1);
      answer.complete(_created());
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(_container(tester).read(activeCallProvider)?.session.sessionId, 'call-1');
      await _close(tester);
    });

    testWidgets('refused (403): the call button goes for this room, a note says to write in the chat', (tester) async {
      final api = await _open(
        tester,
        _working(),
        routes: {
          _calls: (_, _) => const <Object>[],
          _create: (_, _) => throw ApiError(403, message: 'Forbidden'),
        },
      );
      await _choose(tester, video: false);
      await tester.pump();
      await tester.pump();
      expect(find.text(l.ordersCallUnavailable), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byKey(_round), findsNothing);
      expect(find.text(l.ordersOpenChat), findsWidgets, reason: 'the chat stays');
      expect(_container(tester).read(callRefusalsProvider), {_room});
      expect(_container(tester).read(activeCallProvider), isNull);
      expect(api.count(_create), 1);
      await _close(tester);
    });

    testWidgets('offline: the offline note, the call button stays', (tester) async {
      await _open(
        tester,
        _working(),
        routes: {_calls: (_, _) => throw ApiError.network(), _create: (_, _) => _created()},
      );
      await _choose(tester, video: true);
      await tester.pump();
      await tester.pump();
      expect(find.text(l.commonOffline), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byKey(_round), findsOneWidget);
      expect(_container(tester).read(callRefusalsProvider), isEmpty);
      await _close(tester);
    });

    testWidgets('a server error: "could not start", the call button stays', (tester) async {
      await _open(
        tester,
        _working(),
        routes: {_calls: (_, _) => const <Object>[], _create: (_, _) => throw ApiError(500)},
      );
      await _choose(tester, video: false);
      await tester.pump();
      await tester.pump();
      expect(find.text(l.ordersCallFailed), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byKey(_round), findsOneWidget);
      await _close(tester);
    });

    testWidgets('another call is on: the sheet asks first; "Back" sends nothing, confirming switches', (tester) async {
      final api = await _open(
        tester,
        _working(),
        routes: {_calls: (_, _) => const <Object>[], _create: (_, _) => _created()},
      );
      final calls = _container(tester).read(activeCallProvider.notifier);
      unawaited(calls.open(_otherCall()));
      await tester.pump();

      await _choose(tester, video: false);
      await tester.pumpAndSettle();
      expect(find.byType(ActionSheet), findsOneWidget);
      expect(find.text(l.ordersCallEndCurrentTitle), findsOneWidget);
      expect(find.text(l.ordersCallEndCurrentText), findsOneWidget);
      await tester.tap(find.text(l.ordersKeep));
      await tester.pumpAndSettle();
      expect(api.count(_create), 0);
      expect(_container(tester).read(activeCallProvider)?.session.sessionId, 'call-other');

      await _choose(tester, video: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.ordersCallEndCurrentConfirm));
      await tester.pumpAndSettle();
      expect(api.count(_create), 1);
      expect(_container(tester).read(activeCallProvider)?.session.sessionId, 'call-1', reason: 'one call at a time');
      await _close(tester);
    });

    testWidgets('this room\'s call is already on: back to its screen, nothing sent', (tester) async {
      final api = await _open(tester, _working(), routes: {_create: (_, _) => _created()});
      final calls = _container(tester).read(activeCallProvider.notifier);
      unawaited(calls.open(_otherCall(room: _room, id: 'call-live')));
      await tester.pump();
      final before = _container(tester).read(activeCallProvider)!.showSeq;
      await _choose(tester, video: true);
      await tester.pumpAndSettle();
      expect(find.byType(ActionSheet), findsNothing);
      expect(api.calls.where((c) => c.contains('/secure-chats/')), isEmpty);
      expect(_container(tester).read(activeCallProvider)!.showSeq, before + 1);
      await _close(tester);
    });

    testWidgets('the call ends: the order is read again', (tester) async {
      final api = await _open(
        tester,
        _working(),
        routes: {_calls: (_, _) => const <Object>[], _create: (_, _) => _created()},
      );
      await _choose(tester, video: false);
      await tester.pump();
      await tester.pump();
      final reads = api.count('GET /marketplace/me/orders/o2');
      final active = _container(tester).read(activeCallProvider)!;
      _container(tester).read(activeCallProvider.notifier).finish(active.session);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(api.count('GET /marketplace/me/orders/o2'), reads + 1);
      await _close(tester);
    });
  });

  group('layout with real fonts', () {
    setUpAll(loadPreviewFonts);

    Future<void> pump(
      WidgetTester tester, {
      required double width,
      required String lang,
      double scale = 1,
      bool dark = false,
      double height = 1500,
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
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({'locale': lang});
      FlutterSecureStorage.setMockInitialValues({});
      final prefs = Prefs(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [...basePreviewOverrides(), prefsProvider.overrideWithValue(prefs), ...ordersPreviewOverrides()],
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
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
            home: const OrderDetailScreen(orderId: ordersPreviewOrderId),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan, hech narsa toshmagan.
    void expectWhole(WidgetTester tester, String where) {
      expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
      for (final e in find.byType(RichText).evaluate()) {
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

    /// Pastki panel (2026-11-28): dumaloq qo'ng'iroq ≥ 48 pt va chat tugmasidan chapda.
    void expectButtons(WidgetTester tester, String where) {
      final round = tester.getRect(find.byKey(_round));
      final chat = tester.getRect(find.byKey(const ValueKey('order-chat-cta')));
      expect(round.height, greaterThanOrEqualTo(48), reason: where);
      expect(chat.height, greaterThanOrEqualTo(48), reason: where);
      expect(round.right, lessThan(chat.left), reason: '$where: the call is left of the chat');
    }

    /// Juft tugmalar (chatsiz holat — panelning o'zi): to'g'ridan-to'g'ri [OrderCallActions].
    Future<void> pumpPair(WidgetTester tester, {required double width, required String lang, double scale = 1}) async {
      tester.view.physicalSize = Size(width * 3, 600 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [...basePreviewOverrides(), ...ordersPreviewOverrides()],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: previewLocale(lang),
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
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: OrderCallActions(c: OrderCase.of(MarketOrder.fromJson(_working()))),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    const widths = [320.0, 375.0, 393.0, 430.0];
    const langs = ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en'];
    const scales = [1.0, 1.3, 2.0];

    for (final width in widths) {
      for (final lang in langs) {
        testWidgets('nothing cut, buttons whole ($width pt, $lang, text ×1/×1.3/×2)', (tester) async {
          for (final scale in scales) {
            final where = '$width pt, $lang, ×$scale';
            await pump(tester, width: width, lang: lang, scale: scale, height: 1500 * scale + 600);
            expect(find.byKey(_round), findsOneWidget, reason: where);
            expectWhole(tester, where);
            expectButtons(tester, where);
            await _close(tester);
          }
        });
      }
    }

    for (final width in [320.0, 430.0]) {
      testWidgets('dark theme: nothing cut ($width pt, every script, ×1/×2)', (tester) async {
        for (final lang in langs) {
          for (final scale in [1.0, 2.0]) {
            final where = 'dark, $width pt, $lang, ×$scale';
            await pump(tester, width: width, lang: lang, scale: scale, dark: true, height: 1500 * scale + 600);
            expectWhole(tester, where);
            expectButtons(tester, where);
            await _close(tester);
          }
        }
      });
    }

    testWidgets('labels: the full name when it fits beside, the short one with its icon, stacked when tight', (
      tester,
    ) async {
      // 430 pt, ingliz — to'liq nom yonma-yon.
      await pumpPair(tester, width: 430, lang: 'en');
      final en = lookupAppLocalizations(const Locale('en'));
      expect(find.descendant(of: find.byKey(_audio), matching: find.text(en.ordersCallAudio)), findsOneWidget);
      await _close(tester);
      // 393 pt, o'zbek — qisqa nom (belgi bilan) yonma-yon.
      await pumpPair(tester, width: 393, lang: 'uz');
      expect(find.descendant(of: find.byKey(_audio), matching: find.text(l.ordersCallAudioShort)), findsOneWidget);
      expect(find.descendant(of: find.byKey(_audio), matching: find.byType(Icon)), findsOneWidget);
      expect(tester.getRect(find.byKey(_audio)).top, tester.getRect(find.byKey(_video)).top);
      await _close(tester);
      // 320 pt, rus, ×2 — ustma-ust, to'liq nom.
      await pumpPair(tester, width: 320, lang: 'ru', scale: 2);
      final ru = lookupAppLocalizations(const Locale('ru'));
      expect(find.descendant(of: find.byKey(_audio), matching: find.text(ru.ordersCallAudio)), findsOneWidget);
      expect(tester.getRect(find.byKey(_video)).top, greaterThan(tester.getRect(find.byKey(_audio)).bottom));
      await _close(tester);
    });

    testWidgets('tap targets are at least 48 pt', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, width: 393, lang: 'uz', height: 2400);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
      await _close(tester);
    });

    for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
      testWidgets('the "current call ends" sheet is whole (320 pt, $lang, text ×2)', (tester) async {
        await pump(tester, width: 320, lang: lang, scale: 2, height: 3600);
        final calls = ProviderScope.containerOf(tester.element(find.byType(OrderDetailScreen)));
        unawaited(calls.read(activeCallProvider.notifier).open(_otherCall()));
        await tester.pump();
        await _choose(tester, video: false);
        await tester.pumpAndSettle();
        expect(find.byType(ActionSheet), findsOneWidget);
        expectWhole(tester, 'sheet, $lang');
        await _close(tester);
      });
    }
  });
}
