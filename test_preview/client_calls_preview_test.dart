// Mijozning buyurtmadan qo'ng'irog'i (2026-11-23):
//   flutter test test_preview/client_calls_preview_test.dart → build/previews/client_calls_*.png
//
// Buyurtma sahifasi (ishdagi buyurtma): ish kartasida "Chatni ochish" ostida
// 📞 Audio / 🎥 Video; tor ekran va katta matnda — ustma-ust; qorong'i tema;
// boshlanayotgan qo'ng'iroq (aylana); boshqa qo'ng'iroq davom etayotganda
// "Hozirgi qo'ng'iroq tugaydi" oynasi; backend rad etgach — tugmalarsiz va
// xabar. Tarmoqqa hech narsa ketmaydi: qo'ng'iroq boshlovchi soxta.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/orders/ui/order_detail_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/orders_fakes.dart';
import 'preview_harness.dart';

/// Soxta qo'ng'iroq boshlovchi: [answer] — natija (yoki xato); null —
/// javob hech qachon kelmaydi (aylana ko'rinsin).
class _PreviewStarter extends CallStarter {
  _PreviewStarter(this.answer) : super(ApiClient(tokens: SecureStore()));

  final Future<CallSession> Function()? answer;

  @override
  Future<CallSession> start({
    required String roomId,
    required bool video,
    required String title,
    required String peerName,
    List<String> invite = const [],
    String me = '',
  }) => answer?.call() ?? Completer<CallSession>().future;
}

const _otherCall = CallSession(
  sessionId: 'call-other',
  url: 'wss://lk.example',
  token: 't',
  room: 'lk-other',
  callType: 'audio',
  title: 'Boshqa suhbat',
  roomId: 'room-other',
  isCaller: true,
);

Future<List<Override>> _overrides({String lang = 'uz', Future<CallSession> Function()? answer}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  return [
    ...basePreviewOverrides(),
    prefsProvider.overrideWithValue(prefs),
    ...ordersPreviewOverrides(),
    callStarterProvider.overrideWithValue(_PreviewStarter(answer)),
  ];
}

Future<void> _detail(
  WidgetTester tester,
  String name, {
  Size size = const Size(393, 1100),
  String lang = 'uz',
  bool dark = false,
  double textScale = 1,
  Future<CallSession> Function()? answer,
}) async {
  await savePreview(
    tester,
    name,
    const OrderDetailScreen(orderId: ordersPreviewOrderId),
    overrides: await _overrides(lang: lang, answer: answer),
    size: size,
    lang: lang,
    dark: dark,
    textScale: textScale,
  );
}

/// Daraxt yopiladi: taymerlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(OrderDetailScreen)));

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('order page: audio and video under the chat', (tester) async {
    await _detail(tester, 'client_calls_detail');
    await _close(tester);
    await _detail(tester, 'client_calls_detail_dark', dark: true);
    await _close(tester);
    await _detail(tester, 'client_calls_detail_cyrl', lang: 'uz_Cyrl');
    await _close(tester);
    await _detail(tester, 'client_calls_detail_latn', lang: 'uz_Latn');
    await _close(tester);
    await _detail(tester, 'client_calls_detail_ru_375', lang: 'ru', size: const Size(375, 1100));
    await _close(tester);
    await _detail(tester, 'client_calls_detail_en_430', lang: 'en', size: const Size(430, 1100));
    await _close(tester);
  });

  testWidgets('order page: narrow screens and large text', (tester) async {
    await _detail(tester, 'client_calls_320', size: const Size(320, 1100));
    await _close(tester);
    await _detail(tester, 'client_calls_320_ru_13', lang: 'ru', size: const Size(320, 1300), textScale: 1.3);
    await _close(tester);
    await _detail(tester, 'client_calls_320_x2', size: const Size(320, 2000), textScale: 2);
    await _close(tester);
    await _detail(tester, 'client_calls_393_en_x2', lang: 'en', size: const Size(393, 2000), textScale: 2);
    await _close(tester);
  });

  testWidgets('starting a call: the pressed button spins, both are off', (tester) async {
    await _detail(tester, 'client_calls_detail');
    await tester.tap(find.byKey(const ValueKey('order-call-video')));
    await tester.pump();
    await captureCurrent(tester, 'client_calls_busy');
    await _close(tester);
  });

  testWidgets('another call is on: the "current call ends" sheet', (tester) async {
    await _detail(tester, 'client_calls_detail');
    unawaited(_container(tester).read(activeCallProvider.notifier).open(_otherCall));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('order-call-audio')));
    await tester.pumpAndSettle();
    await captureCurrent(tester, 'client_calls_end_current_sheet');
    await _close(tester);
    await _detail(tester, 'client_calls_detail_dark_ru', dark: true, lang: 'ru');
    unawaited(_container(tester).read(activeCallProvider.notifier).open(_otherCall));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('order-call-audio')));
    await tester.pumpAndSettle();
    await captureCurrent(tester, 'client_calls_end_current_sheet_dark_ru');
    await _close(tester);
  });

  testWidgets('refused by the backend: the buttons go, a short note says why', (tester) async {
    await _detail(tester, 'client_calls_detail', answer: () async => throw ApiError(403, message: 'Forbidden'));
    await tester.tap(find.byKey(const ValueKey('order-call-audio')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await captureCurrent(tester, 'client_calls_refused');
    await _close(tester);
  });
}
