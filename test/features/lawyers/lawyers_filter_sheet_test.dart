import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/regions.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/seller_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/lawyers_filter_sheet.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

MarketSeller _s(String id, Map<String, dynamic> extra) =>
    MarketSeller.fromJson({'user_id': id, 'lawyer_name': 'Sotuvchi $id', 'lexgo_verified': true, ...extra});

final _items = [
  _s('u1', {
    'seller_type': 'advokat',
    'region': 'tashkent',
    'rating': 4.9,
    'reviews_count': 9,
    'experience_years': 12,
    'languages': ['uz', 'ru'],
    'services': [
      {'service_id': 's-1', 'title': 'Aliment undirish', 'category_id': 'c-1'},
    ],
  }),
  _s('u2', {
    'seller_type': 'yurist',
    'region': 'Samarqand viloyati',
    'rating': 4.6,
    'reviews_count': 3,
    'experience_years': 4,
    'languages': ['Ўзбекча'],
    'services': [
      {'service_id': 's-2', 'title': 'Oila nizosi', 'category_id': 'c-2'},
    ],
  }),
];

const _categories = <FilterOption>[(value: 'c-1', label: 'Birinchi'), (value: 'c-2', label: 'Ikkinchi')];

/// Tugma bosilsa filtrlar oynasini ochadi va natijani [result] ga yozadi.
class _Host extends StatefulWidget {
  const _Host({required this.initial, required this.withCategories});

  final LawyersFilter initial;
  final bool withCategories;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  LawyersFilter? result;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async {
          final l = AppLocalizations.of(context);
          final r = await LawyersFilterSheet.show(
            context,
            initial: widget.initial,
            countOf: (f) => filterSellers(items: _items, filter: f, aiHit: null, labels: sellerLabels(l)).length,
            sellerTypes: const ['advokat', 'yurist'],
            languages: languageOptions(_items, null),
            categories: widget.withCategories ? _categories : const [],
          );
          setState(() => result = r);
        },
        child: const Text('open'),
      ),
    ),
  );
}

Future<AppLocalizations> _open(
  WidgetTester tester, {
  double width = 393,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  LawyersFilter initial = const LawyersFilter(),
  bool withCategories = true,
}) async {
  tester.view.physicalSize = Size(width * 3, 1900 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(lang),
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
      home: _Host(initial: initial, withCategories: withCategories),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return AppLocalizations.delegate.load(Locale(lang));
}

LawyersFilter? _result(WidgetTester tester) => tester.state<_HostState>(find.byType(_Host)).result;

void main() {
  setUpAll(loadPreviewFonts);

  for (final (lang, dark) in [('uz', false), ('ru', true)]) {
    testWidgets('every row is filled edge to edge with equal tiles (320 pt, $lang, text ×1.3, dark: $dark)', (
      tester,
    ) async {
      await _open(tester, width: 320, lang: lang, scale: 1.3, dark: dark);
      final expected = {
        'filter-type': [3],
        'filter-rating': [3],
        'filter-experience': [4],
        // "Farqi yo'q" + o'zbek + rus (kod va nom — bitta til).
        'filter-language': [3],
      };
      for (final MapEntry(key: key, value: counts) in expected.entries) {
        final group = find.byKey(ValueKey(key));
        await tester.ensureVisible(group);
        await tester.pumpAndSettle();
        final box = tester.getRect(group);
        final tiles = [
          for (final e in find.descendant(of: group, matching: find.byType(AnimatedContainer)).evaluate())
            tester.getRect(find.byWidget(e.widget)),
        ];
        final rows = <double, List<Rect>>{};
        for (final t in tiles) {
          rows.putIfAbsent(t.top.roundToDouble(), () => []).add(t);
        }
        expect([for (final r in rows.values) r.length], counts, reason: key);
        for (final row in rows.values) {
          row.sort((a, b) => a.left.compareTo(b.left));
          expect(row.first.left, moreOrLessEquals(box.left, epsilon: 0.5), reason: '$key starts at the edge');
          expect(row.last.right, moreOrLessEquals(box.right, epsilon: 0.5), reason: '$key ends at the edge');
          for (final t in row) {
            expect(t.width, moreOrLessEquals(row.first.width, epsilon: 0.5), reason: '$key: equal widths');
            expect(t.height, moreOrLessEquals(row.first.height, epsilon: 0.5), reason: '$key: equal heights');
            expect(t.height, greaterThanOrEqualTo(44), reason: '$key: tap target');
          }
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('one area picker (no area grid), all 14 regions, no price filter, live count and the result', (
    tester,
  ) async {
    final l = await _open(tester, initial: const LawyersFilter(service: 's-1'));
    expect(find.text(l.lawyersFiltersShow(1)), findsOneWidget, reason: 'only u1 offers s-1');

    // Yo'nalish — bitta tanlash qatori (avvalgi 3 × 3 to'r va kategoriya + xizmat qatorlari yo'q).
    expect(find.byKey(const ValueKey('filter-category')), findsOneWidget);
    expect(find.byKey(const ValueKey('filter-service')), findsNothing);
    await tester.tap(find.text(l.lawyersFilterArea));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ikkinchi').last);
    await tester.pumpAndSettle();
    expect(find.text('Ikkinchi'), findsOneWidget, reason: 'the area row shows the pick');

    // Hudud: hammasi 14 ta, belgilangan tartibda.
    await tester.tap(find.text(l.lawyersFilterRegion));
    await tester.pumpAndSettle();
    for (final k in regionKeys) {
      expect(find.text(regionName(l, k), skipOffstage: false), findsOneWidget, reason: k);
    }
    await tester.tap(find.text(l.lawyersRegionSamarkand).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text(l.lawyersRoleYurist));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('filter-price')), findsNothing);
    expect(find.bySemanticsLabel('${l.lawyersFilters}: 3'), findsOneWidget, reason: 'area, region, type');

    // u2: "Samarqand viloyati" (erkin matn) — Samarqand.
    expect(find.text(l.lawyersFiltersShow(1)), findsOneWidget);
    await tester.tap(find.text(l.lawyersFiltersShow(1)));
    await tester.pumpAndSettle();
    expect(
      _result(tester),
      const LawyersFilter(sellerType: 'yurist', region: 'samarkand', category: 'c-2'),
      reason: 'a new area resets the picked service',
    );
  });

  testWidgets('"Clear" clears the sheet only: the query and the picked service stay', (tester) async {
    final l = await _open(
      tester,
      initial: const LawyersFilter(query: 'q', service: 's-1', sellerType: 'advokat', language: 'ru', category: 'c-1'),
    );
    await tester.tap(find.text(l.lawyersSearchClear));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('${l.lawyersFilters}: ')), findsNothing);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, l.lawyersSearchClear)).onPressed, isNull);
    await tester.tap(find.textContaining(RegExp(r'\d')).last);
    await tester.pumpAndSettle();
    expect(_result(tester), const LawyersFilter(query: 'q', service: 's-1'));
  });

  testWidgets('category page: no area picker (already chosen); "Clear" keeps the category', (tester) async {
    final l = await _open(
      tester,
      initial: const LawyersFilter(category: 'c-1', region: 'tashkent'),
      withCategories: false,
    );
    expect(find.byKey(const ValueKey('filter-category')), findsNothing);
    expect(find.text(l.lawyersFilterArea), findsNothing);
    expect(find.bySemanticsLabel('${l.lawyersFilters}: 1'), findsOneWidget, reason: 'the category is not counted');
    await tester.tap(find.text(l.lawyersSearchClear));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(RegExp(r'\d')).last);
    await tester.pumpAndSettle();
    expect(_result(tester), const LawyersFilter(category: 'c-1'));
  });

  testWidgets('closing the sheet without "Show" keeps the old filter (null)', (tester) async {
    final l = await _open(tester);
    await tester.tap(find.text(l.lawyersRoleAdvokat));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(_result(tester), isNull);
  });
}
