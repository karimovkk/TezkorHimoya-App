import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_call.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_lock.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_room_header.dart';

import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

// Chat sarlavhasi (2026-11-23 tekshiruvi): nom va holat "…" bilan
// kesilmaydi; tor ekran va katta matnda qo'ng'iroqlar "⋮" ichida;
// buyurtma ruxsat bergan qo'ng'iroq turi; 404 — tugmalar qoladi, 403 —
// shu xonada yo'qoladi.

final _l = lookupAppLocalizations(const Locale('uz'));

/// Qo'ng'iroq yaratish [error] bilan tugaydi (berilsa).
class _Repo extends FakeChatRepository {
  ApiError? error;
  int starts = 0;

  @override
  Future<ChatCall> startCall(
    String roomId, {
    required bool video,
    required String title,
    List<String> invite = const [],
  }) async {
    starts++;
    final e = error;
    if (e != null) throw e;
    throw ApiError(500);
  }
}

SecureRoom _room() => SecureRoom.fromJson({
  'id': 'r1',
  'status': 'active',
  'order_id': 'o-1',
  'participants': [
    {'user_id': 'me', 'name': 'Men', 'role': 'client'},
    {'user_id': 'u2', 'name': 'Azizbek Karimov-Rahmonov', 'role': 'advokat'},
  ],
});

void main() {
  group('ChatHeaderLayout.of', () {
    const title = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.375);
    const sub = TextStyle(fontSize: 12, height: 1.33);

    ChatHeaderLayout fit(String name, String subtitle, double width, {double scale = 1}) => ChatHeaderLayout.of(
      title: name,
      subtitle: subtitle,
      titleStyle: title,
      subtitleStyle: sub,
      scaler: TextScaler.linear(scale),
      direction: TextDirection.ltr,
      maxWidth: width,
      maxHeight: double.infinity,
    );

    test('a short name: one line, full size, the whole status line', () {
      // Test shrifti (Ahem): har belgi eni = shrift o'lchami.
      final f = fit('Aziz', 'Mijoz · Himoyalangan', 300);
      expect((f.titleLines, f.titleScale, f.subtitle), (1, 1.0, 'Mijoz · Himoyalangan'));
    });

    test('a long name shrinks a little, then takes two lines and drops the status line', () {
      final small = fit('Aziz Karimov', 'Mijoz · Himoyalangan', 160);
      expect(small.titleLines, 1);
      expect(small.titleScale, inInclusiveRange(ChatHeaderLayout.oneLineMin, 1));
      final two = fit('Azizbek Karimov-Rahmonov Shavkatovich', 'Mijoz · Himoyalangan', 120);
      expect(two.titleLines, 2);
      expect(two.subtitle, '');
      expect(two.titleScale, greaterThanOrEqualTo(ChatHeaderLayout.twoLineMin));
    });

    test('the status line loses its tail parts, never gets "…"; big text hides it', () {
      final f = fit('Aziz', 'Mijoz · Himoyalangan', 100);
      expect(f.subtitle, 'Mijoz');
      expect(fit('Aziz', 'Mijoz · Himoyalangan', 70).subtitle, '', reason: 'birinchi bo‘lak ham sig‘masa — yo‘q');
      expect(fit('Aziz', 'Mijoz · Himoyalangan', 220, scale: 1.5).subtitle, '');
      expect(fit('Aziz', 'Mijoz · Himoyalangan', 220, scale: 1.3).subtitle, isNotEmpty);
    });
  });

  group('ChatRoomScreen header', () {
    late _Repo repo;
    late FakeWs ws;

    setUp(() {
      repo = _Repo()
        ..roomList = [_room()]
        ..lock = const ChatOrderLock(chatReadOnly: false, callsAllowed: true, callTypes: ['audio']);
      ws = FakeWs();
    });

    List<Override> overrides() => [
      sessionProvider.overrideWith(() => FakeSession(signedIn())),
      badgesProvider.overrideWith(FakeBadges.new),
      userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
      chatRepositoryProvider.overrideWithValue(repo),
      chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
    ];

    Future<void> pump(WidgetTester tester, {Size size = const Size(430, 900), double text = 1}) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        appHarness(
          MediaQuery.withClampedTextScaling(
            minScaleFactor: text,
            maxScaleFactor: text,
            child: const ChatRoomScreen(roomId: 'r1'),
          ),
          overrides: overrides(),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    void expectNoEllipsis(WidgetTester tester) {
      for (final t in tester.widgetList<Text>(
        find.descendant(of: find.byType(ChatRoomHeader), matching: find.byType(Text)),
      )) {
        expect(t.overflow, isNot(TextOverflow.ellipsis), reason: t.data);
        expect(t.data ?? '', isNot(contains('…')));
      }
    }

    testWidgets('only the call type the order allows (audio) is offered', (tester) async {
      await pump(tester);
      expect(find.byTooltip(_l.chatAudioCall), findsOneWidget);
      expect(find.byTooltip(_l.chatVideoCall), findsNothing);
      expectNoEllipsis(tester);
    });

    testWidgets('320 pt: calls move into "⋮" (first rows), the name is not cut', (tester) async {
      repo.lock = const ChatOrderLock(chatReadOnly: false, callsAllowed: true);
      await pump(tester, size: const Size(320, 640));
      expect(find.byTooltip(_l.chatAudioCall), findsNothing);
      expect(find.byTooltip(_l.chatVideoCall), findsNothing);
      expectNoEllipsis(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip(_l.chatToolsMenu));
      await tester.pumpAndSettle();
      final audio = tester.getTopLeft(find.text(_l.chatAudioCall)).dy;
      final video = tester.getTopLeft(find.text(_l.chatVideoCall)).dy;
      expect(audio, lessThan(video));
      expect(video, lessThan(tester.getTopLeft(find.text("Avtomatik o'chirish")).dy));
    });

    testWidgets('text ×2: only "⋮", the name in at most two lines, no overflow', (tester) async {
      await pump(tester, size: const Size(390, 800), text: 2);
      expect(find.byTooltip(_l.chatAudioCall), findsNothing);
      expectNoEllipsis(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('404 on start: a short message, the call button stays', (tester) async {
      repo.error = ApiError(404, message: 'Not Found');
      await pump(tester);
      await tester.tap(find.byTooltip(_l.chatAudioCall));
      await tester.pumpAndSettle();
      expect(repo.starts, 1);
      expect(find.text(_l.chatCallFailed), findsOneWidget);
      expect(find.byTooltip(_l.chatAudioCall), findsOneWidget);
      final c = ProviderScope.containerOf(tester.element(find.byType(ChatRoomScreen)));
      expect(c.read(callRefusalsProvider), isEmpty);
    });

    // 2026-11-23 (egasi): chatda belgilar doim turadi — har bosishda backend hal qiladi; buyurtma sahifasida
    // rad etilgan xonada tugma yo'q (`callRefusalsProvider`).
    testWidgets('403 on start: the chat keeps its call icons (the backend decides); the order page hides them', (
      tester,
    ) async {
      repo.error = ApiError(403);
      await pump(tester);
      await tester.tap(find.byTooltip(_l.chatAudioCall));
      await tester.pumpAndSettle();
      expect(find.byTooltip(_l.chatAudioCall), findsOneWidget);
      final c = ProviderScope.containerOf(tester.element(find.byType(ChatRoomScreen)));
      expect(c.read(callRefusalsProvider), {'r1'});
    });
  });
}
