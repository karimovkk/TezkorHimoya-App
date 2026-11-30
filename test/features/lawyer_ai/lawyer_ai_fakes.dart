import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_api.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/lawyer_ai_repository.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_artifact.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_context.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_reply.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/data/models/lawyer_ai_save_result.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/lawyer_ai_controller.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/lawyer_ai_screen.dart';

/// TH AI testlari uchun umumiy soxta qismlar (test emas — `_test.dart` bilan tugamaydi).

/// Tarmoqsiz TH AI: savollarni yozib boradi. [answer] — har savolga javob
/// (JSON); [error] — bir marta tashlanadi; [hold] — javob shu tugaguncha kutadi
/// (bekor qilinsa — `ApiError.aborted`).
class FakeLawyerAiRepository implements LawyerAiRepository {
  FakeLawyerAiRepository({this.answer, this.error, this.hold});

  Map<String, dynamic> Function(LawyerAiQuestion q)? answer;
  Object? error;
  Completer<void>? hold;
  final asked = <LawyerAiQuestion>[];
  final cancelled = <String>[];

  @override
  Future<LawyerAiReply> ask(LawyerAiQuestion q, {CancelToken? cancelToken}) async {
    asked.add(q);
    final wait = hold;
    if (wait != null) {
      final aborted = Completer<void>();
      unawaited(
        cancelToken?.whenCancel.then((_) {
          cancelled.add(q.requestId);
          if (!aborted.isCompleted) aborted.complete();
        }),
      );
      await Future.any([wait.future, aborted.future]);
      if (aborted.isCompleted) throw ApiError.aborted();
    }
    final e = error;
    if (e != null) {
      error = null;
      throw e;
    }
    final json = answer?.call(q) ?? {'answer': 'Javob: ${q.message}'};
    return LawyerAiReply.fromJson(json, requestId: q.requestId, sessionId: q.sessionId);
  }

  /// Saqlash so'rovlari va javobi (standart — saqlandi).
  final saved = <LawyerAiSaveInput>[];
  Object? Function(LawyerAiSaveInput i)? saveReply;

  @override
  Future<LawyerAiSaveResult> save(LawyerAiSaveInput input) async {
    saved.add(input);
    final r = saveReply?.call(input) ?? const {'status': 'saved', 'artifact_id': 'art-1'};
    if (r is Exception || r is Error) throw r;
    return LawyerAiSaveResult.fromJson(r);
  }

  /// Qoralamalar ro'yxati so'rovlari (ish kaliti) va javobi.
  final draftQueries = <String>[];
  List<LawyerAiArtifact> draftItems = const [];
  Object? draftsError;
  Completer<void>? draftsHold;

  @override
  Future<List<LawyerAiArtifact>> drafts(LawyerAiEntity? entity, {CancelToken? cancelToken}) async {
    draftQueries.add(entity?.key ?? 'none');
    await draftsHold?.future;
    final e = draftsError;
    if (e != null) {
      draftsError = null;
      throw e;
    }
    return draftItems;
  }

  /// Baholar: (request_id, baho, foydali, izoh).
  final feedbacks = <({String requestId, int rating, bool? useful, String comment})>[];
  Object? feedbackError;

  @override
  Future<void> feedback(String requestId, int rating, {bool? useful, String comment = ''}) async {
    final e = feedbackError;
    if (e != null) {
      feedbackError = null;
      throw e;
    }
    feedbacks.add((requestId: requestId, rating: rating, useful: useful, comment: comment));
  }

  /// "Matn bo'yicha" so'rovlari va javobi.
  final analyses = <({String prompt, String? text})>[];
  String analyzeAnswer = 'Tahlil natijasi';
  Object? analyzeError;
  Completer<void>? analyzeHold;

  @override
  Future<String> analyze(String prompt, {String? text, CancelToken? cancelToken}) async {
    analyses.add((prompt: prompt, text: text));
    final wait = analyzeHold;
    if (wait != null) {
      final aborted = Completer<void>();
      unawaited(cancelToken?.whenCancel.then((_) => aborted.isCompleted ? null : aborted.complete()));
      await Future.any([wait.future, aborted.future]);
      if (aborted.isCompleted) throw ApiError.aborted();
    }
    final e = analyzeError;
    if (e != null) {
      analyzeError = null;
      throw e;
    }
    return analyzeAnswer;
  }
}

/// TH AI holati — tarmoqsiz (tekshiruv so'rovi yo'q).
class FakeLawyerAiAccess extends LawyerAiAccessController {
  FakeLawyerAiAccess([this.initial = const LawyerAiAccess(LawyerAiStatus.available)]);

  final LawyerAiAccess initial;
  int denied = 0;

  @override
  LawyerAiAccess build() => initial;

  @override
  void markDenied() {
    denied++;
    state = LawyerAiAccess.denied;
  }

  @override
  void retry() {}
}

/// Kirgan, tasdiqlangan advokat (yoki [role] — `yurist`).
class FakeLawyerSession extends SessionController {
  FakeLawyerSession([this.role = 'advokat']);

  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-lawyer',
      'role': role,
      'name': 'Dilnoza Rahimova',
      'account_status': 'active',
      'lexgo_id': 'TH-200118',
    }),
  );
}

/// Umumiy override'lar: soxta TH AI ([repo] null — o'zingiz beradi), holat,
/// sessiya, til (`uz`) va soat.
List<Override> lawyerAiOverrides({
  required FakeLawyerAiRepository? repo,
  LawyerAiAccess access = const LawyerAiAccess(LawyerAiStatus.available),
  String role = 'advokat',
  String lang = 'uz',
  DateTime Function()? clock,
}) => [
  if (repo != null) lawyerAiRepositoryProvider.overrideWithValue(repo),
  lawyerAiAccessProvider.overrideWith(() => FakeLawyerAiAccess(access)),
  sessionProvider.overrideWith(() => FakeLawyerSession(role)),
  langCodeProvider.overrideWithValue(lang),
  if (clock != null) lawyerAiClockProvider.overrideWithValue(clock),
];

/// `LawyerAiApi` ning yuborgan so'rovlarini yozib oladigan soxta varianti.
class RecordingLawyerAiApi implements LawyerAiApi {
  RecordingLawyerAiApi(this.reply, {this.other});

  final Map<String, dynamic> Function(Map<String, dynamic> body) reply;

  /// Boshqa so'rovlar javobi: (`"POST /api/ai/actions/execute"` …, tana yoki parametrlar).
  final Object? Function(String call, Map<String, dynamic> data)? other;
  final bodies = <Map<String, dynamic>>[];

  /// Boshqa so'rovlar: chaqiruv va tana (GET da — parametrlar).
  final calls = <({String call, Map<String, dynamic> data})>[];

  Object? _other(String call, Map<String, dynamic> data) {
    calls.add((call: call, data: data));
    return other?.call(call, data);
  }

  @override
  Future<dynamic> ask(Map<String, dynamic> body, {CancelToken? cancelToken}) async {
    bodies.add(body);
    return reply(body);
  }

  @override
  Future<dynamic> execute(Map<String, dynamic> body) async => _other('POST /api/ai/actions/execute', body);

  @override
  Future<dynamic> artifacts(Map<String, dynamic> query, {CancelToken? cancelToken}) async =>
      _other('GET /api/ai/artifacts', query);

  @override
  Future<dynamic> feedback(Map<String, dynamic> body) async => _other('POST /api/ai/feedback', body);

  @override
  Future<dynamic> analyze(Map<String, dynamic> body, {CancelToken? cancelToken}) async =>
      _other('POST /ai/assistant', body);
}

/// TH AI sahifasi va u ochishi mumkin bo'lgan sahifalar (soxta) bilan router.
/// [link] — to'liq havola (masalan, `lawyerAiAboutRoute(...)`), aks holda
/// `/s/ai?q=&t=`.
GoRouter lawyerAiTestRouter({String question = '', String token = '', String link = ''}) => GoRouter(
  initialLocation: '/start',
  routes: [
    GoRoute(
      path: '/start',
      builder: (context, _) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => context.push(
              link.isNotEmpty
                  ? link
                  : Uri(
                      path: '/s/ai',
                      queryParameters: {'q': ?question.isEmpty ? null : question, 't': ?token.isEmpty ? null : token},
                    ).toString(),
            ),
            child: const Text('open-ai'),
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/s/ai',
      builder: (_, s) =>
          LawyerAiScreen(question: s.uri.queryParameters['q'] ?? '', token: s.uri.queryParameters['t'] ?? ''),
    ),
    // Ish bilan TH AI (2026-11-23: `lawyerAiAboutRoute` — sahifa ustida).
    GoRoute(
      path: '/s/assistant',
      builder: (_, s) =>
          LawyerAiScreen(question: s.uri.queryParameters['q'] ?? '', token: s.uri.queryParameters['t'] ?? ''),
    ),
    GoRoute(
      path: Routes.cabinet,
      builder: (_, _) => const Scaffold(body: Text('cabinet-page')),
    ),
    GoRoute(
      path: '/s/requests/orders/:id',
      builder: (_, s) => Scaffold(body: Text('order-page ${s.pathParameters['id']}')),
    ),
    GoRoute(
      path: Routes.sellerUrgentList,
      builder: (_, _) => const Scaffold(body: Text('urgent-page')),
    ),
    GoRoute(
      path: Routes.support,
      builder: (_, _) => const Scaffold(body: Text('support-page')),
    ),
    GoRoute(
      path: Routes.notifications,
      builder: (_, _) => const Scaffold(body: Text('notifications-page')),
    ),
  ],
);

/// Test ilovasi: ilova temasi, tarjimalar, "Harakatni kamaytirish" (standart —
/// yoqiq: nuqtalar va yorug'lik harakatsiz, `pumpAndSettle` tugaydi).
Widget lawyerAiTestApp(
  GoRouter router,
  List<Override> overrides, {
  Locale locale = const Locale('uz'),
  bool dark = false,
  double textScale = 1,
  bool reduceMotion = true,
}) => ProviderScope(
  retry: (_, _) => null,
  overrides: overrides,
  child: MaterialApp.router(
    routerConfig: router,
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
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion, textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
  ),
);

/// Bo'sh suhbat ro'yxatida [finder] gacha suradi va uni ekran o'rtasiga
/// keltiradi (sarlavha va pastdagi savol maydoni ostida qolmasin).
Future<void> revealOnLanding(WidgetTester tester, Finder finder) async {
  await tester.dragUntilVisible(finder, find.byType(ListView).first, const Offset(0, -150));
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(tester.element(finder.first), alignment: 0.5);
  await tester.pumpAndSettle();
}
