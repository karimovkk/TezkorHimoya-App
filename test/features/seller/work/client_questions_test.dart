// MD 2026-11-26 §5: buyurtma sahifasida "Mijozga savollar · TH AI" — so'rov faqat tugma bosilganda
// (`POST /api/ai/client-questions {order_id, locale}`), savollar va "nega", belgilash, "Chatga qo'yish" —
// tanlanganlar chatning yozish maydoniga qoralama bo'lib tushadi (hech narsa yuborilmaydi); xato va
// "Qayta urinish"; 402 — tariflar. Tarmoq soxta.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/chat/chat_composer_draft.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/client_questions.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_order_screen.dart';

import 'work_fakes.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

String _in(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

Map<String, dynamic> _working() => {
  'id': 'mo-1',
  'work_id': 'MP-1',
  'status': 'in_progress',
  'payment_status': 'paid',
  'service_title': 'Ekspertiza',
  'price': 650000,
  'service_id': 's1',
  'client': {'id': 'c-1', 'name': 'Karimova Dilnoza'},
  'started_at': _in(const Duration(days: -1)),
  'expected_completed_at': _in(const Duration(days: 2)),
  'secure_chat_room_id': 'room-1',
  'can_start_chat': true,
};

class _ChatProbe extends ConsumerWidget {
  const _ChatProbe(this.roomId);

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      Scaffold(body: Text('chat $roomId: ${ref.watch(chatComposerDraftProvider)[roomId] ?? ''}'));
}

void main() {
  Future<void> pump(WidgetTester tester, FakeWorkApi api) async {
    await tester.binding.setSurfaceSize(const Size(400, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      initialLocation: '/order',
      routes: [
        GoRoute(
          path: '/order',
          builder: (_, _) => const SellerOrderScreen(orderId: 'mo-1'),
        ),
        GoRoute(path: '/s/chats/:roomId', builder: (_, s) => _ChatProbe(s.pathParameters['roomId']!)),
        GoRoute(
          path: '/plans',
          builder: (_, s) => Scaffold(body: Text('plans ${s.uri}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: workOverrides(api),
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> frames(WidgetTester tester, [int n = 6]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openCapsule(WidgetTester tester) async {
    final capsule = find.widgetWithText(InfoCapsule, _l.sellerWorkAiQuestionsTitle);
    await tester.ensureVisible(capsule);
    await tester.tap(find.descendant(of: capsule, matching: find.byType(InkWell)).first);
    await frames(tester);
  }

  testWidgets('asked only on tap; questions with reasons; untick one; "Put in chat" — a draft, nothing sent', (
    tester,
  ) async {
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
      'POST /api/ai/client-questions': (_, _) => {
        'questions': [
          {'text': 'Qaror qachon qo\'lingizga tegdi?', 'why': 'Sana muddatlarni aniqlash uchun kerak.'},
          {'text': 'Qaysi hujjatlar bor?', 'why': 'Advokatga dalillar kerak.'},
          {'text': ' ', 'why': 'bo\'sh'},
        ],
        'expires_at': '2026-11-26T12:10:00Z',
      },
    });
    await pump(tester, api);
    expect(find.text(_l.sellerWorkAiQuestionsTitle), findsOneWidget);
    expect(api.count('POST /api/ai/client-questions'), 0, reason: 'not on page open');
    await openCapsule(tester);
    await tester.tap(find.byKey(const ValueKey('client-questions-load')));
    await frames(tester);
    expect(api.count('POST /api/ai/client-questions'), 1);
    expect(api.bodies['POST /api/ai/client-questions'], {'order_id': 'mo-1', 'locale': 'uz'});
    expect(find.text('Qaror qachon qo\'lingizga tegdi?'), findsOneWidget);
    expect(find.text('Sana muddatlarni aniqlash uchun kerak.'), findsOneWidget);
    expect(find.byKey(const ValueKey('client-question-2')), findsNothing, reason: 'blank question dropped');
    expect(find.text(_l.sellerWorkAiQuestionsToChat(2)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('client-question-0')));
    await frames(tester, 3);
    expect(find.text(_l.sellerWorkAiQuestionsToChat(1)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('client-questions-to-chat')));
    await frames(tester, 8);
    expect(find.text('chat room-1: Qaysi hujjatlar bor?'), findsOneWidget);
    expect(api.calls.where((c) => c.contains('/messages')), isEmpty, reason: 'nothing is sent');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('503 — reason and retry; 402 — a neutral line, no action', (tester) async {
    var fail = true;
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
      'POST /api/ai/client-questions': (_, _) {
        if (fail) throw ApiError(503);
        return {
          'questions': [
            {'text': 'Shartnoma bormi?', 'why': ''},
          ],
        };
      },
    });
    await pump(tester, api);
    await openCapsule(tester);
    await tester.tap(find.byKey(const ValueKey('client-questions-load')));
    await frames(tester);
    expect(find.text(_l.commonProAiFailed), findsOneWidget);
    fail = false;
    await tester.tap(find.byKey(const ValueKey('client-questions-retry')));
    await frames(tester);
    expect(find.text('Shartnoma bormi?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    final off = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) => _working(),
      'POST /api/ai/client-questions': (_, _) => throw ApiError(402, code: 'ai_subscription_required'),
    });
    await pump(tester, off);
    await openCapsule(tester);
    await tester.tap(find.byKey(const ValueKey('client-questions-load')));
    await frames(tester);
    expect(find.text(_l.commonFeatureUnavailable), findsOneWidget);
    expect(find.byKey(const ValueKey('client-questions-retry')), findsNothing, reason: 'no call to action');
    await tester.pumpWidget(const SizedBox());
  });

  test('draft: one question as is, several — numbered', () {
    const one = ClientQuestionsState(items: [(text: 'A?', why: '')], picked: {0});
    expect(one.draft(), 'A?');
    const two = ClientQuestionsState(
      items: [(text: 'A?', why: ''), (text: 'B?', why: ''), (text: 'C?', why: '')],
      picked: {0, 2},
    );
    expect(two.draft(), '1. A?\n2. C?');
  });
}
