import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/sos/data/sos_api.dart';
import 'package:tezkor_himoya_app/features/sos/data/sos_repository.dart';
import 'package:tezkor_himoya_app/features/sos/ui/sos_screen.dart';

/// Shoshilinch yordam testlari uchun soxta obyektlar: tarmoqqa hech narsa
/// chiqmaydi (production'ga so'rov ketmaydi).

/// Xotiradagi `GET /sos/me`: qatorlar [history] da (standart: bo'sh —
/// "Murojaatlarim" tugmasi yo'q), xato — [historyError].
class FakeSosApi extends SosApi {
  FakeSosApi() : super(ApiClient(tokens: SecureStore()));

  List<Map<String, dynamic>> history = [];
  Object? historyError;
  var historyReads = 0;

  @override
  Future<dynamic> mine({int limit = 20, int offset = 0}) async {
    historyReads++;
    if (historyError != null) throw historyError!;
    return {'items': history, 'total': history.length, 'limit': limit, 'offset': offset, 'has_more': false};
  }
}

/// `/ws/users/me` o'rniga: hodisalar [emit] bilan yuboriladi (tarmoq yo'q).
class FakeSosSocket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  final _events = StreamController<Map<String, dynamic>>.broadcast();

  void emit(Map<String, dynamic> event) => _events.add(event);

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;
  @override
  Stream<Map<String, dynamic>> on(String prefix) => events.where((m) => '${m['event']}'.startsWith(prefix));
  @override
  Stream<void> get reconnected => const Stream.empty();
  @override
  Stream<WsStatus> get statusChanges => const Stream.empty();
  @override
  bool get isOpen => true;
  @override
  void start() {}
  @override
  void stop() {}
  @override
  Future<void> reconnectNow() async {}
  @override
  Future<void> dispose() async => _events.close();
}

List<Override> sosOverrides(FakeSosApi api, {UserSocket? socket}) => [
  sosRepositoryProvider.overrideWithValue(SosRepository(api)),
  userSocketProvider.overrideWithValue(socket ?? FakeSosSocket()),
];

/// SOS ekrani GoRouter ichida: chat yo'li `chat:<roomId>` matnini
/// ko'rsatadi. [textScale] — tizimdagi matn kattaligi; [reduceMotion] —
/// "Harakatni kamaytirish".
Widget sosTestApp(
  FakeSosApi api, {
  Locale locale = const Locale('uz'),
  double textScale = 1,
  bool reduceMotion = false,
}) {
  final router = GoRouter(
    initialLocation: Routes.sos,
    routes: [
      GoRoute(path: Routes.sos, builder: (_, _) => const SosScreen()),
      GoRoute(
        path: '${Routes.clientChats}/:roomId',
        builder: (_, s) => Scaffold(body: Text('chat:${s.pathParameters['roomId']}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  return ProviderScope(
    retry: (retryCount, error) => null,
    overrides: sosOverrides(api),
    child: MaterialApp.router(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reduceMotion),
        child: child!,
      ),
      routerConfig: router,
    ),
  );
}

/// url_launcher: so'ralgan havolalar yoziladi, javob — [opens] (testda
/// telefon ilovasi yo'q).
List<String> mockLauncher(WidgetTester tester, {bool opens = false}) {
  final launched = <String>[];
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method == 'canLaunch' || call.method == 'supportsMode' || call.method == 'supportsCloseForMode') {
      return true;
    }
    launched.add('${(call.arguments as Map)['url']}');
    return opens;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
  return launched;
}
