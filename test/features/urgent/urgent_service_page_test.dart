import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_catalog_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_form_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_service_head.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Tezkor navbatchi advokat — xizmat sahifasi faqat ma'lumot: `/c/urgent/new?kind=`
// → `UrgentFormScreen`. Haqiqiy shriftlar bilan; katalog — production javobi
// (narxsiz qismi); sahifa hech narsa yubormaydi.

/// docs/backend_samples/urgent-advokat_catalog.json (production javobi).
const _catalogJson = '''
{"title":"Tezkor Advokat xizmati online","meeting_default_minutes":30,"services":[{"key":"video_consultation","meeting_minutes":30,"variant":"ordinary"},{"key":"express_video_consultation","meeting_minutes":30,"variant":"express","immediate_call":true},{"key":"traffic_accident_consultation","meeting_minutes":30,"variant":"traffic_accident","immediate_call":true},{"key":"chat_consultation","meeting_minutes":0},{"key":"second_opinion_single","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}]},{"key":"second_opinion_group","variants":[{"channel":"video","meeting_minutes":30},{"channel":"chat","meeting_minutes":0}],"lawyer_count_min":2,"lawyer_count_max":7}],"groups":[{"key":"second_opinion","title":"Ikkinchi fikr","items":["second_opinion_single","second_opinion_group"]}]}
''';

Map<String, dynamic> get _catalog => jsonDecode(_catalogJson) as Map<String, dynamic>;

/// Katalog: [failures] marta xato, keyin [json].
class _Catalog extends UrgentCatalogController {
  _Catalog(this.json, {this.failures = 0});

  final Map<String, dynamic> json;
  int failures;

  @override
  Future<UrgentCatalog> build() async {
    if (failures > 0) {
      failures--;
      throw ApiError(503);
    }
    return UrgentCatalog.fromJson(json);
  }
}

class _NoRequests extends MyUrgentRequestsController {
  @override
  Future<List<UrgentRequest>> build() async => const [];
}

/// Ilova yo'llari: `/c/urgent` › `new?kind=` (sahifada "orqaga").
GoRouter _router(String kind) => GoRouter(
  initialLocation: Routes.urgentNew(kind),
  routes: [
    GoRoute(
      path: Routes.urgent,
      builder: (_, _) => const Scaffold(body: Text('urgent-landing')),
      routes: [
        GoRoute(
          path: 'new',
          builder: (_, s) => UrgentFormScreen(serviceKind: s.uri.queryParameters['kind'] ?? ''),
        ),
      ],
    ),
  ],
);

Future<AppLocalizations> _open(
  WidgetTester tester,
  String kind, {
  _Catalog? catalog,
  double width = 393,
  double height = 1200,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  final router = _router(kind);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        urgentCatalogProvider.overrideWith(() => catalog ?? _Catalog(_catalog)),
        myUrgentRequestsProvider.overrideWith(_NoRequests.new),
      ],
      child: MaterialApp.router(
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
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return lookupAppLocalizations(locale);
}

/// Daraxt yopiladi: jonli belgilar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Kapsulani ochadi (ichki qism birinchi ochilishda quriladi).
Future<void> _openCapsule(WidgetTester tester, String title) async {
  final f = find.text(title);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Hech bir matn kesilmagan ("…"/qatorlardan oshgan), so'z o'rtasidan
/// bo'linmagan va hech narsa toshmagan (matn maydoni ichidagilar faqat kesilmagan).
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    if (field.contains(e)) continue;
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  group('the page of each service', () {
    testWidgets('information only: the name, one sentence and two capsules; no form, no button, no price', (
      tester,
    ) async {
      for (final kind in [
        UrgentKinds.express,
        UrgentKinds.traffic,
        UrgentKinds.video,
        UrgentKinds.chat,
        UrgentKinds.secondSingle,
        UrgentKinds.secondGroup,
      ]) {
        final l = await _open(tester, kind);
        final head = tester.widget<UrgentServiceHead>(find.byType(UrgentServiceHead));
        expect(
          head.title,
          {
            UrgentKinds.express: l.urgentKindExpress,
            UrgentKinds.traffic: l.urgentKindTraffic,
            UrgentKinds.video: l.urgentKindVideo,
            UrgentKinds.chat: l.urgentKindChat,
            UrgentKinds.secondSingle: l.urgentKindSecondSingle,
            UrgentKinds.secondGroup: l.urgentKindSecondGroup,
          }[kind],
          reason: kind,
        );
        expect(
          head.lead,
          {
            UrgentKinds.express: l.urgentServiceLeadExpress,
            UrgentKinds.traffic: l.urgentServiceLeadTraffic,
            UrgentKinds.video: l.urgentServiceLeadVideo,
            UrgentKinds.chat: l.urgentServiceLeadChat,
            UrgentKinds.secondSingle: l.urgentServiceLeadSingle,
            UrgentKinds.secondGroup: l.urgentServiceLeadGroup,
          }[kind],
          reason: kind,
        );
        expect(head.note, isEmpty, reason: kind);
        expect(find.byType(InfoCapsule), findsNWidgets(2), reason: kind);
        expect(find.text(l.urgentServiceTerms), findsOneWidget);
        expect(find.text(l.urgentServiceHow), findsOneWidget);
        expect(find.byType(TextField), findsNothing, reason: kind);
        expect(find.byType(FilledButton), findsNothing, reason: kind);
        expect(find.textContaining("so'm"), findsNothing, reason: kind);
        await _close(tester);
      }
    });

    testWidgets('"Service terms": meeting length, format and — in the group — the advocate range', (tester) async {
      var l = await _open(tester, UrgentKinds.video);
      await _openCapsule(tester, l.urgentServiceTerms);
      expect(find.text(l.urgentMeetingLen), findsOneWidget);
      expect(find.text(l.urgentChannel), findsOneWidget);
      await _close(tester);

      l = await _open(tester, UrgentKinds.chat);
      await _openCapsule(tester, l.urgentServiceTerms);
      expect(find.text(l.urgentMeetingLen), findsNothing);
      expect(find.text(l.urgentChatWritten), findsOneWidget);
      await _close(tester);

      l = await _open(tester, UrgentKinds.secondGroup);
      await _openCapsule(tester, l.urgentServiceTerms);
      expect(find.text(l.urgentLawyerCount), findsOneWidget);
      expect(find.text(l.urgentLawyerRange(2, 7)), findsOneWidget);
      await _close(tester);

      // Darhol qo'ng'iroqli xizmatda aloqa turi qatori yo'q — uni "Qanday bog'lanadi" aytadi.
      l = await _open(tester, UrgentKinds.express);
      await _openCapsule(tester, l.urgentServiceTerms);
      expect(find.text(l.urgentChannel), findsNothing);
      await _openCapsule(tester, l.urgentServiceHow);
      expect(find.text(l.urgentKindAudioNote), findsOneWidget);
      await _close(tester);
    });

    testWidgets('a group key opens its first catalog kind; an unknown kind — "not found" and back to services', (
      tester,
    ) async {
      var l = await _open(tester, UrgentKinds.secondOpinionGroupKey);
      expect(tester.widget<UrgentServiceHead>(find.byType(UrgentServiceHead)).title, l.urgentKindSecondSingle);
      await _close(tester);

      l = await _open(tester, 'nope');
      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text(l.commonNotFound), findsOneWidget);
      await tester.tap(find.text(l.urgentServicesTitle));
      await tester.pumpAndSettle();
      expect(find.text('urgent-landing'), findsOneWidget);
      await _close(tester);
    });

    testWidgets('the catalog fails: "Retry" loads the page', (tester) async {
      final catalog = _Catalog(_catalog, failures: 1);
      final l = await _open(tester, UrgentKinds.video, catalog: catalog);
      expect(find.byType(ErrorView), findsOneWidget);
      await tester.tap(find.text(l.commonRetry));
      await tester.pumpAndSettle();
      expect(find.byType(UrgentServiceHead), findsOneWidget);
      await _close(tester);
    });

    testWidgets('the name moves to the AppBar once the head scrolls away', (tester) async {
      final l = await _open(tester, UrgentKinds.video, height: 320, scale: 2);
      final appBar = find.byType(AppBar);
      expect(find.descendant(of: appBar, matching: find.text(l.urgentKindVideo)), findsNothing);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.descendant(of: appBar, matching: find.text(l.urgentKindVideo)), findsOneWidget);
      await _close(tester);
    });
  });

  group('layout (real fonts)', () {
    for (final width in [320.0, 430.0]) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets('every kind, capsules open: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
            for (final kind in [UrgentKinds.express, UrgentKinds.secondGroup, UrgentKinds.traffic]) {
              final l = await _open(tester, kind, width: width, lang: lang, scale: scale, height: 900 * scale + 600);
              await _openCapsule(tester, l.urgentServiceTerms);
              await _openCapsule(tester, l.urgentServiceHow);
              _expectWhole(tester, '$kind $width $lang ×$scale');
              await _close(tester);
            }
          });
        }
      }
    }

    testWidgets('dark theme: nothing cut (320 pt, ru, text ×2)', (tester) async {
      await _open(tester, UrgentKinds.secondSingle, width: 320, lang: 'ru', scale: 2, height: 2400, dark: true);
      _expectWhole(tester, 'dark');
      await _close(tester);
    });

    testWidgets('tap targets are at least 48 pt', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, UrgentKinds.secondGroup);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await _close(tester);
      handle.dispose();
    });
  });
}
