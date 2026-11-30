import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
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
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_pages_view.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/protected_content.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_docs.dart';
import 'package:tezkor_himoya_app/features/legal/ui/consent_gate_screen.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_document_screen.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_documents_screen.dart';
import 'package:tezkor_himoya_app/features/legal/ui/legal_terms_screen.dart';

// Huquqiy hujjatlar (2026-11-20): oynalar yo'q — ro'yxat, "Foydalanish
// shartlari" sahifasi va hujjat ko'ruvchisi ("O'qish" / "Varaq"); rozilik
// oynasi har hujjatni versiyasi bilan qabul qiladi. Tarmoq yo'q (soxta ombor).

class _Repo implements LegalRepository {
  /// slug → hujjat (to'liq matni bilan), [ApiError] yoki [Completer].
  final bySlug = <String, Object>{};
  final calls = <String>[];

  final docs = [
    ConsentDoc.fromJson({
      'id': 'o1',
      'slug': 'user_offer',
      'version': '1.0',
      'title': 'Foydalanuvchi ofertasi',
      'created_at': '2026-09-14T10:00:00Z',
    }),
    ConsentDoc.fromJson({
      'id': 'p1',
      'slug': 'privacy',
      'version': '2.0',
      'title': 'Maxfiylik siyosati',
      'language': 'uz',
      'requested_language': 'en',
      'translation_fallback': true,
      'created_at': '2026-11-01T10:00:00Z',
    }),
  ];

  @override
  Future<List<ConsentDoc>> listDocs(String lang) async => docs;

  @override
  Future<ConsentDoc> getDocBySlug(String slug, String lang) async {
    calls.add(slug);
    final r = bySlug[slug];
    if (r is ApiError) throw r;
    if (r is Completer<ConsentDoc>) return r.future;
    return r! as ConsentDoc;
  }

  @override
  Future<List<MyConsentRow>> myConsents(String lang) async => const [];

  @override
  Future<ConsentAcceptResult> accept(String id, String version) async =>
      const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);

  @override
  Future<ConsentDoc> getDoc(String id, String lang) => throw UnimplementedError();
}

ConsentDoc _full(
  String slug,
  String title,
  String body, {
  String version = '1.0',
  Map<String, Object?> extra = const {},
}) => ConsentDoc.fromJson({'id': slug, 'slug': slug, 'version': version, 'title': title, 'body': body, ...extra});

/// Darvoza: tayyor holat, tarmoqsiz; qabul qilinganlar (ID, versiya).
class _Gate extends ConsentGateController {
  final accepted = <(String, String)>[];

  @override
  ConsentGateStatus build() => ConsentGateStatus.required;

  @override
  Future<void> acceptAll(List<ConsentDoc> docs) async => accepted.addAll(docs.map((d) => (d.id, d.version)));
}

class _GateDocs extends ConsentGateDocsController {
  _GateDocs(this.preset);
  final ConsentGateDocs preset;

  @override
  ConsentGateDocs build() => preset;
}

/// Kirgan foydalanuvchi (tarmoqsiz, secure storage'siz).
class _Session extends SessionController {
  _Session(this.role);
  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u1', 'role': role, 'phone': '+998901234567'}),
  );
}

const _delegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

Widget _host(Widget child, _Repo repo, {List<Override> overrides = const [], String lang = 'uz'}) => ProviderScope(
  key: UniqueKey(),
  // Ilovadagidek: avtomatik qayta urinish o'chiq (main.dart).
  retry: (_, _) => null,
  overrides: [legalRepositoryProvider.overrideWithValue(repo), langCodeProvider.overrideWithValue(lang), ...overrides],
  child: MaterialApp(
    theme: AppTheme.light(),
    locale: Locale(lang),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: _delegates,
    home: child,
  ),
);

/// Ko'ruvchidagi hujjat matni (varaq yoki "O'qish").
String _docText(WidgetTester tester) =>
    tester.renderObjectList<RenderDocText>(find.byType(DocText)).map((r) => r.span.toPlainText()).join('\n');

/// Ko'ruvchi sarlavhasidagi "orqaga".
Future<void> _viewerBack(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(DocViewerScreen), matching: find.byIcon(AppIcons.back)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('list: the terms group shows partnership documents only to their role (lawyer, advocate)', (
    tester,
  ) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    Future<void> show(String role) async {
      final repo = _Repo()
        ..docs.addAll([
          ConsentDoc.fromJson({'id': 'lp', 'slug': 'lawyer_partnership_offer', 'version': '1.0', 'title': 'Hamkorlik'}),
          ConsentDoc.fromJson({'id': 'oa', 'slug': 'organization_agreement', 'version': '1.0', 'title': 'Tuzilma'}),
          ConsentDoc.fromJson({
            'id': 'ct',
            'slug': 'client_advocate_contract_template',
            'version': '1.0',
            'title': 'Shablon',
          }),
        ]);
      await tester.pumpWidget(
        _host(const LegalDocumentsScreen(), repo, overrides: [sessionProvider.overrideWith(() => _Session(role))]),
      );
      await tester.pumpAndSettle();
    }

    // Mijoz: guruhda faqat oferta; guruhdan tashqari hujjatlar o'zgarmaydi.
    await show('client');
    expect(find.text(l.legalTermsCount(1)), findsOneWidget);
    expect(find.text('Shablon'), findsOneWidget);
    // Advokat: oferta, hamkorlik va tuzilma shartnomasi.
    await show('advokat');
    expect(find.text(l.legalTermsCount(3)), findsOneWidget);
    // Yurist: tuzilma shartnomasi unga emas.
    await show('yurist');
    expect(find.text(l.legalTermsCount(2)), findsOneWidget);
  });

  testWidgets('list: plain rows without icons — the "Terms of use" group, titles, version and the Uzbek note; '
      'the group opens a page, a document opens the viewer', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('en'));
    final repo = _Repo()
      ..bySlug['user_offer'] = _full(
        'user_offer',
        'Foydalanuvchi ofertasi',
        'FOYDALANUVCHI OFERTASI\n1.1. Oferta matni.',
      );
    await tester.pumpWidget(
      _host(
        const LegalDocumentsScreen(),
        repo,
        lang: 'en',
        overrides: [sessionProvider.overrideWith(() => _Session('client'))],
      ),
    );
    await tester.pumpAndSettle();
    // Oferta "Foydalanish shartlari" bandida (alohida qator emas).
    expect(find.text(l.legalTitle), findsOneWidget);
    expect(find.text(l.legalDocTerms), findsOneWidget);
    expect(find.text(l.legalTermsCount(1)), findsOneWidget);
    expect(find.text('Foydalanuvchi ofertasi'), findsNothing);
    expect(find.text('Maxfiylik siyosati'), findsOneWidget);
    expect(find.textContaining(l.legalVersion('2.0')), findsOneWidget);
    expect(find.textContaining(l.legalFallbackShort), findsOneWidget);
    // Qatorlar belgisiz (to'rtburchak rasmlar yo'q) — faqat "›".
    expect(find.byType(IconTile), findsNothing);
    expect(find.byIcon(AppIcons.chevronRight), findsNWidgets(2));
    // Hech bir ro'yxat matn yuklamaydi (matn faqat hujjat ochilganda).
    expect(repo.calls, isEmpty);

    // Guruh — alohida sahifa (oyna emas): raqamli qator, nomi va versiyasi.
    await tester.tap(find.text(l.legalDocTerms));
    await tester.pumpAndSettle();
    expect(find.byType(LegalTermsScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('Foydalanuvchi ofertasi'), findsOneWidget);
    expect(find.textContaining(l.legalVersion('1.0')), findsOneWidget);

    // Hujjat — ko'ruvchida, "O'qish" rejimida; matni backenddan, ekran himoyasisiz.
    await tester.tap(find.text('Foydalanuvchi ofertasi'));
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(find.byType(DocReadingView), findsOneWidget);
    expect(find.byType(ProtectedContent), findsNothing);
    expect(
      find.descendant(of: find.byType(DocViewerScreen), matching: find.text('Foydalanuvchi ofertasi')),
      findsOneWidget,
    );
    expect(_docText(tester), contains('1.1. Oferta matni.'));
    expect(repo.calls, ['user_offer']);

    // Orqaga — guruh sahifasi, yana orqaga — ro'yxat.
    await _viewerBack(tester);
    expect(find.byType(LegalTermsScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(LegalTermsScreen), findsNothing);
    expect(find.text('Maxfiylik siyosati'), findsOneWidget);
  });

  testWidgets('a document opens in "Reading" with the fallback note; "Page" shows A4 sheets', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('ru'));
    final repo = _Repo()
      ..bySlug['privacy'] = _full(
        'privacy',
        'Maxfiylik siyosati',
        "MAXFIYLIK SIYOSATI\n\n1. Umumiy qoidalar\n1.1. Ma'lumotlar himoyalanadi.\n\n2. Ma'lumotlar",
        version: '2.0',
        extra: {
          'language': 'uz',
          'requested_language': 'ru',
          'translation_fallback': true,
          'created_at': '2026-11-01T10:00:00Z',
        },
      );
    await tester.pumpWidget(_host(const LegalDocumentScreen(slug: 'privacy'), repo, lang: 'ru'));
    await tester.pumpAndSettle();
    expect(find.text('Maxfiylik siyosati'), findsOneWidget);
    expect(find.text(l.legalFallbackNote(l.legalLangRu)), findsOneWidget);
    expect(find.textContaining(l.legalVersion('2.0')), findsOneWidget);
    expect(find.byType(DocReadingView), findsOneWidget);
    expect(_docText(tester), contains('1. Umumiy qoidalar'));
    expect(_docText(tester), contains("1.1. Ma'lumotlar himoyalanadi."));

    // "Varaq" — asl ko'rinish: oq A4 varaqlar.
    await tester.tap(find.text(l.docViewerModePages));
    await tester.pumpAndSettle();
    expect(find.byType(DocPagesView), findsOneWidget);
    expect(find.byType(DocSheet), findsWidgets);
    expect(find.byType(DocReadingView), findsNothing);
  });

  testWidgets('from a list the title shows before the text arrives; an error offers "Retry" that asks again', (
    tester,
  ) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = _Repo();
    final first = Completer<ConsentDoc>();
    repo.bySlug['user_offer'] = first;
    await tester.pumpWidget(_host(LegalDocumentScreen(slug: 'user_offer', doc: repo.docs.first), repo));
    await tester.pump();
    // Matn hali kelmadi: sarlavha (ro'yxatdagi nom) va varaq skeleti.
    expect(find.text('Foydalanuvchi ofertasi'), findsOneWidget);
    expect(find.textContaining(l.legalVersion('1.0')), findsOneWidget);
    expect(find.byType(DocViewerSkeleton), findsOneWidget);

    first.completeError(ApiError.network());
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);

    repo.bySlug['user_offer'] = _full('user_offer', 'Foydalanuvchi ofertasi', '1.1. Yangi matn.');
    await tester.tap(find.text(l.commonRetry));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsNothing);
    expect(_docText(tester), contains('1.1. Yangi matn.'));
    expect(repo.calls, ['user_offer', 'user_offer']);
  });

  testWidgets('switching the app script redraws the open document in that script without a new request', (
    tester,
  ) async {
    final repo = _Repo()
      ..bySlug['privacy'] = _full('privacy', 'Maxfiylik siyosati', '1. UMUMIY QOIDALAR\nMaxfiylik matni.');
    final locale = ValueNotifier<Locale>(const Locale('uz'));
    addTearDown(locale.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [legalRepositoryProvider.overrideWithValue(repo), langCodeProvider.overrideWithValue('uz')],
        child: ValueListenableBuilder<Locale>(
          valueListenable: locale,
          builder: (_, value, _) => MaterialApp(
            theme: AppTheme.light(),
            locale: value,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: _delegates,
            home: const LegalDocumentScreen(slug: 'privacy'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_docText(tester), contains('Maxfiylik matni.'));

    locale.value = const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
    await tester.pumpAndSettle();
    expect(find.text('Махфийлик сиёсати'), findsOneWidget);
    expect(_docText(tester), contains('Махфийлик матни.'));
    expect(_docText(tester), contains('1. УМУМИЙ ҚОИДАЛАР'));
    expect(repo.calls, ['privacy']);
  });

  testWidgets('a missing document shows "not found" with a way back', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = _Repo()..bySlug['nope'] = ApiError.fromResponse(404, {'detail': 'Not Found'});
    await tester.pumpWidget(_host(const LegalDocumentScreen(slug: 'nope'), repo));
    await tester.pumpAndSettle();
    expect(find.text(l.legalNotFound), findsOneWidget);
    expect(find.byIcon(AppIcons.back), findsOneWidget);
    expect(find.byType(ErrorView), findsNothing);
  });

  testWidgets('the gate: plain rows open the viewer and the terms page; one tick accepts every document with its '
      'version', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = _Repo()
      ..bySlug['privacy'] = _full('privacy', 'Maxfiylik siyosati', '1. Umumiy\nMaxfiylik matni.', version: '2.0');
    final gate = _Gate();
    await tester.pumpWidget(
      _host(
        const ConsentGateScreen(),
        repo,
        overrides: [
          sessionProvider.overrideWith(() => _Session('advokat')),
          consentGateProvider.overrideWith(() => gate),
          consentGateDocsProvider.overrideWith(() => _GateDocs(ConsentGateDocs(docs: repo.docs, updated: true))),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l.legalGateTitleUpdated), findsOneWidget);
    expect(find.text(l.legalGateLogout), findsOneWidget);
    // SOS faqat mijoz uchun.
    expect(find.text(l.legalGateSos), findsNothing);
    FilledButton accept() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, l.legalGateAccept));
    expect(accept().onPressed, isNull);

    // Hamma hujjat ro'yxatda: oferta — "Foydalanish shartlari" bandida; belgisiz qatorlar.
    expect(find.text(l.legalDocTerms), findsOneWidget);
    expect(find.text('Maxfiylik siyosati'), findsOneWidget);
    expect(find.textContaining(l.legalVersion('2.0')), findsOneWidget);
    expect(find.textContaining('18'), findsNothing);
    expect(find.byIcon(AppIcons.document), findsNothing);

    // Hujjat — ko'ruvchida; orqaga — oyna joyida.
    await tester.tap(find.text('Maxfiylik siyosati'));
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(_docText(tester), contains('Maxfiylik matni.'));
    await _viewerBack(tester);
    expect(find.text(l.legalGateTitleUpdated), findsOneWidget);

    // "Foydalanish shartlari" — guruh sahifasi (oyna emas).
    await tester.tap(find.text(l.legalDocTerms));
    await tester.pumpAndSettle();
    expect(find.byType(LegalTermsScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(LegalTermsScreen), findsNothing);

    // Bitta belgi — hamma hujjat; har biri o'z versiyasi bilan yuboriladi.
    await tester.tap(find.text(l.legalGateAgree));
    await tester.pump();
    expect(accept().onPressed, isNotNull);
    await tester.tap(find.widgetWithText(FilledButton, l.legalGateAccept));
    await tester.pump();
    expect(gate.accepted, [('o1', '1.0'), ('p1', '2.0')]);
  });

  testWidgets('a client can open emergency help (SOS) from the gate and come back to it', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = _Repo();
    final router = GoRouter(
      initialLocation: Routes.consents,
      routes: [
        GoRoute(path: Routes.consents, builder: (_, _) => const ConsentGateScreen()),
        GoRoute(
          path: Routes.sos,
          builder: (_, _) => const Scaffold(body: Text('sos-screen')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          legalRepositoryProvider.overrideWithValue(repo),
          langCodeProvider.overrideWithValue('uz'),
          sessionProvider.overrideWith(() => _Session('client')),
          consentGateProvider.overrideWith(_Gate.new),
          consentGateDocsProvider.overrideWith(() => _GateDocs(ConsentGateDocs(docs: repo.docs, updated: false))),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: _delegates,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l.legalGateTitle), findsOneWidget);

    await tester.ensureVisible(find.text(l.legalGateSos));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.legalGateSos));
    await tester.pumpAndSettle();
    expect(find.text('sos-screen'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text(l.legalGateTitle), findsOneWidget);
  });

  testWidgets('inside the app router a document opens over the gate and comes back to it', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('uz'));
    final repo = _Repo()..bySlug['privacy'] = _full('privacy', 'Maxfiylik siyosati', 'Maxfiylik matni.');
    final router = GoRouter(
      initialLocation: Routes.consents,
      routes: [GoRoute(path: Routes.consents, builder: (_, _) => const ConsentGateScreen())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          legalRepositoryProvider.overrideWithValue(repo),
          langCodeProvider.overrideWithValue('uz'),
          sessionProvider.overrideWith(() => _Session('client')),
          consentGateProvider.overrideWith(_Gate.new),
          consentGateDocsProvider.overrideWith(() => _GateDocs(ConsentGateDocs(docs: repo.docs))),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
          locale: const Locale('uz'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: _delegates,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maxfiylik siyosati'));
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsOneWidget);
    expect(_docText(tester), contains('Maxfiylik matni.'));
    // Tizimning "orqaga"si (Android) — hujjat yopiladi, oyna joyida.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(DocViewerScreen), findsNothing);
    expect(find.text(l.legalGateTitle), findsOneWidget);
  });
}
