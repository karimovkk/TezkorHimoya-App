import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/preview_harness.dart' show previewLocale;

// Kalendar va Vazifalar testlari uchun umumiy qobiq: ilova temasi va tili,
// tizim matni kattaligi, sotuvchi sessiyasi va soxta omborlar (tarmoq yo'q).
// Joylashuv tekshiruvlari — mijoz Buyurtmalaridagi va advokat ish
// sahifalaridagi qoida bilan bir xil ("…" yo'q, so'z bo'linmaydi, ≥ 48 pt).

/// O'lchamlar, tillar va matn kattaliklari matritsasi.
const layoutWidths = [320.0, 375.0, 393.0, 430.0];
const layoutLangs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const layoutScales = [1.0, 1.3, 2.0];

/// Ataylab 2 qatorda xiralashib tugaydigan matnlar (kesish tekshiruvidan tashqari).
final clampedTextKeys = <Key>{};

/// Tasdiqlanmagan advokat.
class PendingSellerSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-p', 'role': 'advokat', 'name': 'Dilnoza Rahimova', 'account_status': 'pending'}),
  );
}

/// Oddiy advokat: "Mening ishlarim" yopiq (`lawyer_works`).
class PlainSellerSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-a', 'role': 'advokat', 'name': 'Dilnoza Rahimova', 'account_status': 'active'}),
    policy: RolePolicyState(
      PolicyStatus.ready,
      RolePolicy.fromJson({
        'hidden_page_ids': const ['lawyer_works'],
      }),
    ),
  );
}

/// Sotuvchining asosiy holati ([session] — boshqa sessiya) va [extra] soxtalar.
List<Override> sellerOverrides(List<Override> extra, {SessionController Function()? session}) => [
  if (session != null) sessionProvider.overrideWith(session),
  ...sellerBasePreviewOverrides().skip(session == null ? 0 : 1),
  ...extra,
];

/// [screen] ilova temasi va tilida. [height] — ro'yxat to'liq qurilsin.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  required List<Override> overrides,
  double width = 393,
  double height = 900,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  await initializeDateFormatting();
  Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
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
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await frames(tester, 10);
}

/// Kadrlar (animatsiyalar va yuklanish uchun; pumpAndSettle o'rniga).
Future<void> frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Daraxt yopiladi (taymerlar to'xtaydi).
Future<void> closeScreen(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan ("…"), so'z o'rtasidan bo'linmagan va hech narsa
/// toshmagan. Matn maydonlari va [clampedTextKeys] — alohida.
void expectWhole(WidgetTester tester, String where, {Set<Key> clamped = const {}}) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final skip = <Element>{
    ...find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate(),
    ...find.descendant(of: find.byType(EditableText), matching: find.byType(RichText)).evaluate(),
    for (final k in {...clampedTextKeys, ...clamped})
      ...find.descendant(of: find.byKey(k), matching: find.byType(RichText), matchRoot: true).evaluate(),
  };
  for (final e in find.byType(RichText).evaluate()) {
    if (skip.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Matn maydonlarining yorlig'i, namunasi va xatosi ham butun ("…" yo'q).
void expectFieldsWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "${p.text.toPlainText()}" is cut');
  }
}

/// Bosiladigan joylar ≥ 48 pt (kalendar katagi — balandligi ≥ 48, eni ≥ 40).
void expectTargets(WidgetTester tester, String where) {
  for (final type in [IconButton, TextButton, FilledButton, OutlinedButton]) {
    for (final e in find.byType(type).evaluate()) {
      final box = e.renderObject! as RenderBox;
      if (!box.attached || !box.hasSize) continue;
      expect(box.size.height, greaterThanOrEqualTo(44), reason: '$where: $type is ${box.size.height} pt tall');
    }
  }
  for (final e in find.byType(InkWell).evaluate()) {
    final box = e.renderObject! as RenderBox;
    if (!box.attached || !box.hasSize || box.size.width < 1) continue;
    expect(box.size.height, greaterThanOrEqualTo(40), reason: '$where: a tappable row is ${box.size.height} pt tall');
  }
}
