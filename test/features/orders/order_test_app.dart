import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';

/// Tarmoqsiz ApiClient: `"METHOD /path"` bo'yicha javob qaytaradi (javob
/// funksiyasi xato tashlashi ham mumkin) va har chaqiruvni yozib boradi.
class FakeOrdersApi extends ApiClient {
  FakeOrdersApi(this.routes) : super(tokens: SecureStore());

  final Map<String, Object? Function(Object? body, Map<String, dynamic>? query)> routes;
  final calls = <String>[];
  final bodies = <String, Object?>{};
  final queries = <String, Map<String, dynamic>?>{};
  final headers = <String, Map<String, String>?>{};

  int count(String call) => calls.where((c) => c == call).length;

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    final key = '$method $path';
    calls.add(key);
    bodies[key] = body;
    queries[key] = query;
    this.headers[key] = headers;
    final h = routes[key];
    if (h == null) throw ApiError(404, message: 'Not Found');
    return h(body, query);
  }

  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query, bool authorized = true}) async {
    calls.add('DOWNLOAD $path');
    return const DownloadedFile(bytes: [1, 2, 3], fileName: 'natija.pdf', contentType: 'application/pdf');
  }
}

List<Override> orderOverrides(FakeOrdersApi api) => [
      apiClientProvider.overrideWithValue(api),
      userSocketProvider.overrideWithValue(UserSocket(api)),
    ];

/// Ekranni GoRouter ichida, o'zbek tilida ochadi: boshqa yo'l ochilsa,
/// `route:<yo'l>` matni ko'rinadi (navigatsiyani tekshirish uchun).
Widget orderTestApp(FakeOrdersApi api, Widget child) {
  Widget target(GoRouterState s) => Scaffold(body: Text('route:${s.uri}'));
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, _) => child),
      GoRoute(path: '/:a', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b/:c', builder: (_, s) => target(s)),
    ],
  );
  return ProviderScope(
    retry: (retryCount, error) => null,
    overrides: orderOverrides(api),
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
  );
}
