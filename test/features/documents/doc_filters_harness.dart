// C2 testlari uchun umumiy qobiq: katalog va "Yuridik hujjatlarim" sahifalari
// ilova temasi (yorug' / qorong'i), tili va matn kattaligida, soxta ombor
// bilan (`test_preview/fakes/doc_filters_fakes.dart`; tarmoq yo'q).
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_pills.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/doc_filters_fakes.dart';
import '../../../test_preview/preview_harness.dart' show previewLocale;

/// Sahifani ochadi: [width] × [height] pt, [lang] tilida, [scale] matn
/// kattaligida. [extra] — qo'shimcha almashtirishlar (filtr ko'rinishi va h.k.).
/// [settle] false — animatsiya tugashi kutilmaydi (skelet doim harakatda).
Future<void> pumpDocFiltersPage(
  WidgetTester tester,
  Widget page, {
  required DocFiltersFakeRepository repo,
  double width = 375,
  double height = 812,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  bool reduceMotion = false,
  String? category,
  List<Override> extra = const [],
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...basePreviewOverrides(),
        prefsProvider.overrideWithValue(prefs),
        ...docFiltersOverrides(repo, category: category),
        ...extra,
      ],
      child: MaterialApp(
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
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion),
          child: child!,
        ),
        home: page,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Daraxt yopiladi: providerlar va taymerlar tozalanadi.
Future<void> closeDocFiltersPage(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Filtr qatoridagi kapsulalar, tartibda.
Finder docPills() => find.descendant(
  of: find.byType(DocFilterPills<String>),
  matching: find.byWidgetPredicate(
    (w) => w is KeyedSubtree && w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('doc-pill-'),
  ),
);

/// [value] qiymatli kapsula.
Finder docPill(String value) => find.byKey(ValueKey('doc-pill-$value'));

/// Filtr qatorining surilish holati.
ScrollPosition docPillsScroll(WidgetTester tester) => tester
    .state<ScrollableState>(find.descendant(of: find.byType(DocFilterPills<String>), matching: find.byType(Scrollable)))
    .position;
