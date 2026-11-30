import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category_counts.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_filter.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_filter_bar.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_labels.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts;

/// Bo'lim filtri (2026-11-18): to'rtta bo'lim doim ekranda, nomlar bir qatorda,
/// bir-biriga tegmaydi — tor ekran, uch til va katta matnda ham (haqiqiy shriftlar).
void main() {
  setUpAll(loadPreviewFonts);

  const counts = NotificationCategoryCounts({
    NotificationCategory.orders: 12,
    NotificationCategory.chat: 120,
    NotificationCategory.documents: 3,
  });

  Future<AppLocalizations> pump(
    WidgetTester tester, {
    required double width,
    required String lang,
    double text = 1,
    NotificationCategory? selected,
    ValueChanged<NotificationCategory?>? onSelected,
  }) async {
    tester.view.physicalSize = Size(width * 3, 900);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: NotificationFilterBar(selected: selected, counts: counts, onSelected: onSelected ?? (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return AppLocalizations.delegate.load(Locale(lang));
  }

  for (final width in [320.0, 393.0, 430.0]) {
    for (final lang in ['uz', 'ru', 'en']) {
      for (final text in [1.0, 1.3]) {
        testWidgets('$lang, $width pt, text ×$text: all sections fit on one line', (tester) async {
          final l = await pump(tester, width: width, lang: lang, text: text, selected: NotificationCategory.orders);
          final labels = [
            for (final c in <NotificationCategory?>[null, ...notificationFilterCategories])
              notificationCategoryLabel(l, c),
          ];
          final rects = [for (final s in labels) tester.getRect(find.text(s))];
          final line = rects.map((r) => r.height).reduce((a, b) => a < b ? a : b);
          for (final (i, r) in rects.indexed) {
            expect(r.left, greaterThanOrEqualTo(16 - 0.5), reason: '${labels[i]} is cut on the left');
            expect(r.right, lessThanOrEqualTo(width - 16 + 0.5), reason: '${labels[i]} is cut on the right');
            expect(r.height, closeTo(line, 0.5), reason: '${labels[i]} wrapped');
            expect(
              tester.renderObject<RenderParagraph>(find.text(labels[i])).didExceedMaxLines,
              isFalse,
              reason: '${labels[i]} is cut with "…"',
            );
            if (i > 0) expect(r.left, greaterThan(rects[i - 1].right), reason: '${labels[i]} touches its neighbour');
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('tap selects a section; screen readers hear the name and the unread count', (tester) async {
    final picked = <NotificationCategory?>[];
    final handle = tester.ensureSemantics();
    final l = await pump(tester, width: 393, lang: 'uz', onSelected: picked.add);
    await tester.tap(find.text(l.notificationsCatChat));
    await tester.tap(find.text(l.notificationsCatAll));
    expect(picked, [NotificationCategory.chat, null]);
    expect(
      tester.getSemantics(find.bySemanticsLabel(l.notificationsCatOrders)),
      matchesSemantics(
        label: l.notificationsCatOrders,
        value: l.notificationsUnreadCount(12),
        isButton: true,
        hasSelectedState: true,
        isSelected: false,
        hasTapAction: true,
      ),
    );
    // 99 dan ko'pi qisqartiriladi: "Xabarlar" (120) va "Hammasi" (136).
    expect(find.text('99+'), findsNWidgets(2));
    expect(find.text('12'), findsOneWidget);
    handle.dispose();
  });
}
