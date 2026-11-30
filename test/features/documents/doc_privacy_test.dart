import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_controller.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/protected_content.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_template_screen.dart';

import '../../helpers/screen_privacy_fake.dart';
import 'doc_test_app.dart';

final l = lookupAppLocalizations(const Locale('uz'));

const _template = {
  'id': 't1',
  'title': 'Ijara shartnomasi',
  'description': 'Turar joy ijarasi',
  'category': 'legal-doc-civil',
  'language': 'uz-latn',
  'template_text': 'Ijarachi: {Ijarachi F.I.Sh.}',
  'fields': [
    {'name': 'tenant', 'label': 'Ijarachi F.I.Sh.', 'required': true, 'type': 'text', 'order': 1},
  ],
};

/// Shablon sahifasi GoRouter ichida: ko'ruvchi ([Routes.docViewer]) haqiqiy,
/// boshqa yo'llar — `route:<yo'l>` matni.
Widget _viewerRouterApp(FakeApi api, FakeScreenPrivacy fake) {
  Widget target(GoRouterState s) => Scaffold(body: Text('route:${s.uri}'));
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(
        path: '/test',
        builder: (_, _) => const DocumentTemplateScreen(templateId: 't1'),
      ),
      GoRoute(
        path: Routes.docViewer,
        builder: (_, s) => DocViewerScreen(args: s.extra is DocViewerArgs ? s.extra! as DocViewerArgs : null),
      ),
      GoRoute(path: '/:a', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b', builder: (_, s) => target(s)),
      GoRoute(path: '/:a/:b/:c', builder: (_, s) => target(s)),
    ],
  );
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      apiClientProvider.overrideWithValue(api),
      userSocketProvider.overrideWithValue(UserSocket(api)),
      fake.override,
    ],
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

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _afterRelease(WidgetTester tester) async {
  await tester.pump(ScreenPrivacyController.releaseDelay);
  await flushPrivacy(tester);
}

void main() {
  testWidgets(
    'template page: the first page is shown only under protection; the viewer keeps it on; leaving turns it off',
    (tester) async {
      final fake = FakeScreenPrivacy(tester)..gate = Completer<void>();
      final api = FakeApi({
        'GET /document-templates/t1': (_) => _template,
        'POST /document-templates/t1/render': (_) => {'rendered_text': 'Ijarachi: _____ himoyalangan namuna.'},
      });
      await tester.pumpWidget(_viewerRouterApp(api, fake));
      await tester.pump();
      await flushPrivacy(tester);
      // Sahifa ochilishi bilan himoya so'raladi.
      expect(fake.calls, [true]);
      await tester.pumpAndSettle();

      // Sahifada namuna matni yo'q — faqat birinchi varaq (chizilgan), u ham
      // native tasdiqlamaguncha chizilmaydi va bosilmaydi.
      expect(find.textContaining('himoyalangan namuna', findRichText: true), findsNothing);
      final page = find.byType(DocPageThumbnail);
      expect(page, findsOneWidget);
      expect(find.ancestor(of: page, matching: find.byType(ProtectedContent)), findsOneWidget);
      expect(page.hitTestable(), findsNothing);

      fake.gate!.complete();
      fake.gate = null;
      await flushPrivacy(tester);
      expect(page.hitTestable(), findsOneWidget);

      // To'liq ekranli ko'ruvchi (himoyalangan): himoya uzilmaydi — yangi chaqiruv yo'q.
      await tester.tap(find.text(l.documentsViewerOpen));
      await tester.pumpAndSettle();
      final viewer = find.byType(DocViewerScreen);
      expect(viewer, findsOneWidget);
      expect(tester.widget<DocViewerScreen>(viewer).args!.protected, isTrue);
      expect(find.descendant(of: viewer, matching: find.byType(ProtectedContent)), findsOneWidget);
      await _afterRelease(tester);
      expect(fake.calls, [true]);

      Navigator.of(tester.element(viewer)).pop();
      await tester.pumpAndSettle();
      await _afterRelease(tester);
      expect(fake.calls, [true]);

      // Boshqa sahifa ustiga ochildi: himoya o'chadi.
      unawaited(GoRouter.of(tester.element(page)).push('/c/document-requests/r2'));
      await tester.pumpAndSettle();
      expect(find.text('route:/c/document-requests/r2'), findsOneWidget);
      await _afterRelease(tester);
      expect(fake.calls, [true, false]);

      // Orqaga qaytildi: yana yoqiladi.
      GoRouter.of(tester.element(find.text('route:/c/document-requests/r2'))).pop();
      await tester.pumpAndSettle();
      await flushPrivacy(tester);
      expect(fake.calls, [true, false, true]);
      expect(page.hitTestable(), findsOneWidget);
      await _close(tester);
      await _afterRelease(tester);
    },
  );
}
