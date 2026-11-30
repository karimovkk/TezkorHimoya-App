import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_requests_controller.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_request_sheet.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_repository.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_lock.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/secure_room.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_peer.dart';
import 'package:tezkor_himoya_app/features/chat/ui/chat_room_screen.dart';

import '../../core/doc_requests/doc_requests_fakes.dart' show DrFakeApi, drJson;
import '../../helpers/app_harness.dart';
import 'chat_fakes.dart';

// Chatdagi 📎 → "Hujjat so'rash" (2026-11-21, W-DR; 2026-11-28 dan pastki paneldagi band): faqat faol
// advokat/yurist, buyurtma xonasi va mijozi ma'lum bo'lsa; oyna — buyurtma
// sahifasidagi o'sha `DocRequestSheet`. Tarmoq soxta (DrFakeApi).

const _list = 'GET /workspace/document-requests';
const _create = 'POST /workspace/document-requests';
const _menuItem = "Hujjat so'rash";

SecureRoom _room({String? orderId = 'o-1', String? clientUserId = 'c-1', List<Map<String, dynamic>>? participants}) =>
    SecureRoom.fromJson({
      'id': 'r1',
      'status': 'active',
      'order_id': ?orderId,
      'client_user_id': ?clientUserId,
      'participants':
          participants ??
          [
            {'user_id': 'me', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
            {'user_id': 'c-1', 'name': 'Aziz Karimov', 'role': 'client'},
          ],
    });

SessionState _seller({String role = 'advokat'}) =>
    SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': 'me', 'role': role}));

void main() {
  late FakeChatRepository repo;
  late FakeWs ws;
  late DrFakeApi api;

  setUp(() {
    repo = FakeChatRepository()..lock = const ChatOrderLock(chatReadOnly: false, callsAllowed: true);
    ws = FakeWs();
    api = DrFakeApi({_list: (_) => [], _create: (_) => drJson('d1', client: 'c-1')});
  });

  Widget app({required SessionState session, bool enabled = true}) => appHarness(
    const ChatRoomScreen(roomId: 'r1'),
    overrides: <Override>[
      sessionProvider.overrideWith(() => FakeSession(session)),
      badgesProvider.overrideWith(FakeBadges.new),
      userSocketProvider.overrideWithValue(FakeUserSocket(offlineApi())),
      chatRepositoryProvider.overrideWithValue(repo),
      chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(ws)),
      apiClientProvider.overrideWithValue(api),
      docRequestsEnabledProvider.overrideWithValue(enabled),
    ],
  );

  Future<void> settle(WidgetTester tester, [int frames = 8]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openAttach(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Fayl biriktirish'));
    await settle(tester, 5);
    expect(find.text('Galereya'), findsOneWidget);
    expect(find.text('Fayl'), findsOneWidget);
  }

  testWidgets('a seller in an order room asks the client for a document from "+"', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    repo.roomList = [_room()];
    await tester.pumpWidget(app(session: _seller()));
    await settle(tester);
    expect(api.count(_list), 0, reason: 'menyu ro‘yxatni o‘zi so‘ramaydi');
    await openAttach(tester);
    expect(find.text(_menuItem), findsOneWidget);

    await tester.tap(find.text(_menuItem));
    await settle(tester);
    expect(find.byType(DocRequestSheet), findsOneWidget);
    expect(
      find.text('Aziz Karimov ilovada xabar oladi va hujjatni skanerlab yoki fayl qilib yuboradi.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Pasport nusxasi'));
    await settle(tester, 3);
    await tester.tap(find.text("So'rov yuborish"));
    await settle(tester, 3);
    expect(api.bodies[_create], {'client_user_id': 'c-1', 'title': 'Pasport nusxasi'});
    expect(find.byType(ProcessBadge), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
    await settle(tester, 4);
    expect(find.byType(DocRequestSheet), findsNothing);
    // Chatning o'zi o'zgarmaydi: xabar yuborilmaydi, yozish maydoni joyida.
    expect(ws.sent, isEmpty);
    expect(repo.restTexts, isEmpty);
    expect(find.byType(TextField), findsOneWidget);
    expect(api.unexpected, isEmpty);
  });

  testWidgets('not offered to a client, outside an order room, without a known client or when switched off', (
    tester,
  ) async {
    Future<void> expectNoItem(SessionState session, SecureRoom room, {bool enabled = true}) async {
      repo.roomList = [room];
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app(session: session, enabled: enabled));
      await settle(tester);
      await openAttach(tester);
      expect(find.text(_menuItem), findsNothing);
      await tester.tapAt(const Offset(10, 10));
      await settle(tester, 5);
    }

    // Mijoz.
    await expectNoItem(
      signedIn(),
      _room(
        participants: [
          {'user_id': 'me', 'name': 'Aziz Karimov', 'role': 'client'},
          {'user_id': 'u2', 'name': 'Dilnoza Rahimova', 'role': 'advokat'},
        ],
        clientUserId: 'me',
      ),
    );
    // Buyurtmasiz xona (masalan, Tezkor advokat).
    await expectNoItem(_seller(), _room(orderId: null));
    // Mijozi noma'lum (na `client_user_id`, na `client` ishtirokchi).
    await expectNoItem(
      _seller(role: 'yurist'),
      _room(
        clientUserId: null,
        participants: [
          {'user_id': 'me', 'name': 'Dilnoza Rahimova', 'role': 'yurist'},
          {'user_id': 'u3', 'name': 'Operator', 'role': 'call_center'},
        ],
      ),
    );
    // Imkoniyat o'chiq.
    await expectNoItem(_seller(), _room(), enabled: false);
    expect(api.count(_create), 0);
  });

  testWidgets('hidden once the backend says document requests are unavailable', (tester) async {
    api = DrFakeApi(); // GET — 404: "ishlamayapti" sessiya oxirigacha.
    repo.roomList = [_room()];
    await tester.pumpWidget(app(session: _seller()));
    await settle(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(ChatRoomScreen)));
    final list = await tester.runAsync(() => container.read(outgoingDocRequestsProvider.future));
    expect(list!.unavailable, isTrue);
    await settle(tester, 3);
    await openAttach(tester);
    expect(find.text(_menuItem), findsNothing);
  });

  test('the order client: room row first, then the client participant; never me', () {
    expect(chatOrderClient(_room(), 'me'), (id: 'c-1', name: 'Aziz Karimov'));
    expect(chatOrderClient(_room(clientUserId: null), 'me'), (id: 'c-1', name: 'Aziz Karimov'));
    expect(chatOrderClient(_room(participants: const []), 'me'), (
      id: 'c-1',
      name: '',
    ), reason: 'ismi noma‘lum — oyna "Mijoz" deydi');
    expect(chatOrderClient(_room(orderId: null), 'me'), isNull);
    expect(chatOrderClient(_room(orderId: '  '), 'me'), isNull);
    expect(chatOrderClient(_room(clientUserId: 'me'), 'me'), isNull);
    expect(chatOrderClient(null, 'me'), isNull);
  });
}
