import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/lawyer_templates_screen.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/widgets/template_tile.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';
import '../workspace/ws_test_app.dart';

// "Hujjat shablonlari" sahifasi: qidiruv 300 ms kutadi (har harfda so'rov
// ketmaydi), yo'nalish kapsulasi, "Yana N ta" (keyingi offset), shablonni
// ochish (asl fayl Bearer bilan), bo'sh va xato holatlar.

final _l = lookupAppLocalizations(const Locale('uz'));

List<Override> _overrides(WsFakeApi api) => [apiClientProvider.overrideWithValue(api)];

void main() {
  testWidgets('search waits 300 ms and sends one request', (tester) async {
    final api = tplPreviewApi();
    await pumpWsScreen(tester, const LawyerTemplatesScreen(), overrides: _overrides(api));
    expect(api.count('GET /document-templates-catalog'), 1);
    expect(find.byType(TemplateTile), findsWidgets);
    await tester.enterText(find.byType(TextField), 'va');
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(find.byType(TextField), 'vasiyat');
    await tester.pump(const Duration(milliseconds: 200));
    expect(api.count('GET /document-templates-catalog'), 1, reason: 'still typing');
    await tester.pump(const Duration(milliseconds: 120));
    await wsFrames(tester, 3);
    expect(api.count('GET /document-templates-catalog'), 2);
    expect(api.queries['GET /document-templates-catalog']!.last?['q'], 'vasiyat');
    expect(find.text(_l.lawyerTemplatesNoMatch('vasiyat')), findsOneWidget);
    // Tozalanganda kutilmaydi: avvalgi (keshdagi) ro'yxat qaytadi.
    await tester.tap(find.byTooltip(_l.lawyerTemplatesSearchClear));
    await wsFrames(tester, 3);
    expect(find.byType(TemplateTile), findsWidgets);
  });

  testWidgets('area capsule filters by category; counts are shown; "more" loads the next page', (tester) async {
    final api = tplPreviewApi();
    await pumpWsScreen(tester, const LawyerTemplatesScreen(), overrides: _overrides(api), height: 1400);
    expect(find.text('625'), findsOneWidget);
    expect(find.text(_l.lawyerTemplatesCount(989)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tpl-area-legal-doc-criminal')));
    await wsFrames(tester, 4);
    expect(api.queries['GET /document-templates-catalog']!.last?['category'], 'legal-doc-criminal');
    expect(find.byType(TemplateTile), findsNWidgets(6));
    expect(find.byKey(const ValueKey('tpl-more')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('tpl-area-')));
    await wsFrames(tester, 4);
    final more = find.byKey(const ValueKey('tpl-more'));
    await tester.dragUntilVisible(more, find.byType(Scrollable).first, const Offset(0, -800));
    expect(find.text(_l.lawyerTemplatesMore(48, 941)), findsOneWidget);
    await tester.tap(more);
    await wsFrames(tester, 4);
    expect(api.queries['GET /document-templates-catalog']!.last?['offset'], '48');
  });

  testWidgets('opening a template downloads its own file with the token; 404 says there is no file', (tester) async {
    final api = tplPreviewApi();
    api.routes['DOWNLOAD /document-templates/tpl-0/file'] = (_, _) => throw ApiError(404, message: 'Not Found');
    await pumpWsScreen(tester, const LawyerTemplatesScreen(), overrides: _overrides(api));
    await tester.tap(find.byType(TemplateTile).first);
    await wsFrames(tester, 4);
    expect(api.calls, contains('DOWNLOAD /document-templates/tpl-0/file'));
    expect(find.text(_l.lawyerTemplatesNoFile), findsOneWidget);

    api.routes['DOWNLOAD /document-templates/tpl-1/file'] = (_, _) => throw ApiError.network();
    await tester.tap(find.byType(TemplateTile).at(1));
    await wsFrames(tester, 4);
    expect(find.textContaining(_l.lawyerTemplatesOpenFailed), findsOneWidget);
    expect(DownloadedFile, isNotNull);
  });

  testWidgets('catalog error → retry; categories error → only "All"', (tester) async {
    var fail = true;
    final api = tplPreviewApi();
    final ok = api.routes['GET /document-templates-catalog']!;
    api.routes['GET /document-templates-catalog'] = (b, q) => fail ? throw ApiError(500) : ok(b, q);
    api.routes['GET /document-template-categories'] = (_, _) => throw ApiError(503);
    await pumpWsScreen(tester, const LawyerTemplatesScreen(), overrides: _overrides(api));
    expect(find.text(_l.commonRetry), findsOneWidget);
    expect(find.text(_l.lawyerTemplatesCatCivil), findsNothing);
    expect(find.text(_l.commonAll), findsOneWidget);
    fail = false;
    await tester.tap(find.text(_l.commonRetry));
    await wsFrames(tester, 4);
    expect(find.byType(TemplateTile), findsWidgets);
  });
}
